-- The family's main window: title band, tabs, footer band, resize grip, minimize, saved size and spot.
-- The addon sets ns.kit.window = { name, tabs = { { id, label, build(content) } }, footer(), credit = { text(), tooltip },
-- refresh() } before it first opens.
local _, ns = ...
local Skin = ns.Skin

local MIN_WIDTH, MIN_HEIGHT = 760, 460
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 900, 560
local MINIMIZED_WIDTH, MINIMIZED_HEIGHT = 280, 56
local CONTENT_TOP = 68
local SKINNED_TAB_HEIGHT, SKINNED_CONTENT_TOP, SKINNED_MINIMIZED_HEIGHT = 26, 62, 30
local LIST_MIN_WIDTH, DETAIL_MIN_WIDTH = 240, 420

local mainFrame
local contents, tabButtons, tabs, tabIndex = {}, {}, {}, {}
local mapHooked, clickWatch

local function clickedOn()
	local map = _G.WorldMapFrame
	local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
	for _, frame in ipairs(foci or {}) do
		local f, depth = frame, 0
		while f and depth < 30 do
			if f == mainFrame then
				return "window"
			elseif f == map then
				return "map"
			end
			f, depth = f.GetParent and f:GetParent(), depth + 1
		end
	end
end

local function frontLayer(front)
	if mainFrame and not (InCombatLockdown() and mainFrame:IsProtected()) then
		mainFrame:SetFrameStrata(front and "HIGH" or "LOW")
	end
end

-- while the map is up, whichever of the two you click comes to the front
local function watchClicks(on)
	if not clickWatch then
		clickWatch = CreateFrame("Frame")
		clickWatch:SetScript("OnEvent", function()
			if not mainFrame:IsShown() then
				return
			end
			local hit = clickedOn()
			if hit then
				frontLayer(hit == "window")
			end
		end)
	end
	if on then
		pcall(clickWatch.RegisterEvent, clickWatch, "GLOBAL_MOUSE_DOWN")
	else
		clickWatch:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	end
end

function ns.KeepBehindMap()
	local map = _G.WorldMapFrame
	if mapHooked or not (map and mainFrame) then
		return
	end
	mapHooked = true
	map:HookScript("OnShow", function() frontLayer(false) watchClicks(true) end)
	map:HookScript("OnHide", function() frontLayer(true) watchClicks(false) end)
	if map:IsShown() then
		frontLayer(false)
		watchClicks(true)
	end
end

local function screenSize()
	local scale = mainFrame and mainFrame:GetScale() or ns.GetSettings().uiScale or 1
	return UIParent:GetWidth() / scale, UIParent:GetHeight() / scale
end

local function savePosition()
	local settings = ns.GetSettings()
	local point, _, relativePoint, x, y = mainFrame:GetPoint()
	settings.windowPoint, settings.windowRelativePoint, settings.windowX, settings.windowY = point, relativePoint, x, y
end

local function saveSize()
	local settings = ns.GetSettings()
	settings.windowWidth, settings.windowHeight = mainFrame:GetSize()
end

-- hand-rolled: StartSizing misbehaves under a custom SetScale
local function createResizeGrip()
	local grip = CreateFrame("Button", nil, mainFrame)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -4, 4)
	grip:SetNormalTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Down")
	Skin.ResizeGrip(grip)
	local startX, startY, startW, startH
	local function onResize()
		local scale = mainFrame:GetEffectiveScale()
		local x, y = GetCursorPosition()
		x, y = x / scale, y / scale
		local screenWidth, screenHeight = screenSize()
		local w = math.max(MIN_WIDTH, math.min(screenWidth, startW + (x - startX)))
		local h = math.max(MIN_HEIGHT, math.min(screenHeight, startH - (y - startY)))
		mainFrame:SetSize(w, h)
	end
	grip:SetScript("OnMouseDown", function(self)
		local left, top = mainFrame:GetLeft(), mainFrame:GetTop()
		mainFrame:ClearAllPoints()
		mainFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		local scale = mainFrame:GetEffectiveScale()
		local x, y = GetCursorPosition()
		startX, startY = x / scale, y / scale
		startW, startH = mainFrame:GetSize()
		self:SetScript("OnUpdate", onResize)
	end)
	grip:SetScript("OnMouseUp", function(self)
		self:SetScript("OnUpdate", nil)
		savePosition()
		saveSize()
	end)
	return grip
end

function ns.RefreshFooter()
	if not mainFrame then
		return
	end
	local spec = ns.kit.window
	mainFrame.footer:SetText(spec.footer and spec.footer() or "")
	local credit = spec.credit and spec.credit.text and spec.credit.text()
	mainFrame.footerData.text:SetText(credit and ("\124\124  " .. credit) or "")
	mainFrame.footerData:SetShown(credit ~= nil and not mainFrame.isMinimized)
	mainFrame.footerData:SetSize(mainFrame.footerData.text:GetStringWidth() + 4, 16)
end

-- a list on the left and a detail pane on the right, with a divider you drag
function ns.CreateSplit(content, buildList, buildDetail)
	local listPane = CreateFrame("Frame", nil, content)
	listPane:SetPoint("TOPLEFT", 12, -4)
	listPane:SetPoint("BOTTOMLEFT", 12, 0)
	listPane:SetWidth(300)

	local function layout()
		local total = content:GetWidth() - 24
		if total <= 0 then
			return
		end
		local listWidth = math.floor(total * (ns.GetSettings().listSplit or 0.36))
		listWidth = math.max(LIST_MIN_WIDTH, math.min(listWidth, total - DETAIL_MIN_WIDTH))
		listPane:SetWidth(listWidth)
	end

	local divider = CreateFrame("Button", nil, content)
	divider:SetWidth(8)
	divider:SetPoint("TOPLEFT", listPane, "TOPRIGHT", 0, 0)
	divider:SetPoint("BOTTOMLEFT", listPane, "BOTTOMRIGHT", 0, 0)
	local line = divider:CreateTexture(nil, "ARTWORK")
	line:SetPoint("TOP", 0, -4)
	line:SetPoint("BOTTOM", 0, 4)
	line:SetWidth(1)
	Skin.Line(line, 0.3)
	local lineHover = divider:CreateTexture(nil, "HIGHLIGHT")
	lineHover:SetAllPoints()
	Skin.Accent(lineHover, 0.25)
	divider:SetScript("OnMouseDown", function(self)
		self:SetScript("OnUpdate", function()
			local x = GetCursorPosition() / content:GetEffectiveScale()
			local total = content:GetWidth() - 24
			ns.GetSettings().listSplit = math.max(0.2, math.min(0.6, (x - content:GetLeft() - 12) / total))
			layout()
		end)
	end)
	divider:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
	ns.AttachHookTooltip(divider, "Drag to resize the list.")

	local detailPane = CreateFrame("Frame", nil, content)
	detailPane:SetPoint("TOPLEFT", divider, "TOPRIGHT", 0, 0)
	detailPane:SetPoint("BOTTOMRIGHT", -12, 0)

	buildList(listPane)
	buildDetail(detailPane)
	content:SetScript("OnSizeChanged", layout)
	content:HookScript("OnShow", layout)
	return listPane, detailPane
end

local function selectTab(index)
	for i, content in ipairs(contents) do
		content:SetShown(i == index)
	end
	ns.RefreshAll()
end

local function setTab(index)
	if PanelTemplates_SetTab then
		PanelTemplates_SetTab(mainFrame, index)
	end
	mainFrame.selectedTab = index
	for i, tab in ipairs(tabButtons) do
		Skin.SetTabSelected(tab, i == index)
	end
	selectTab(index)
end

local function createTabs()
	local prevTab
	local skinned = Skin.IsActive()
	for i, spec in ipairs(tabs) do
		local tab = CreateFrame("Button", ns.name .. "FrameTab" .. i, mainFrame, "PanelTabButtonTemplate")
		tab:SetText(spec.label)
		tab:SetID(i)
		if prevTab then
			tab:SetPoint("LEFT", prevTab, "RIGHT", skinned and 1 or -8, 0)
		else
			tab:SetPoint("TOPLEFT", skinned and 12 or 14, skinned and -32 or -36)
		end
		tab:SetScript("OnClick", function(self) setTab(self:GetID()) end)
		if Skin.Tab(tab) then
			tab:SetHeight(SKINNED_TAB_HEIGHT)
		end
		prevTab = tab
		tabButtons[i] = tab
	end
	if PanelTemplates_SetNumTabs then
		PanelTemplates_SetNumTabs(mainFrame, #tabs)
		PanelTemplates_SetTab(mainFrame, 1)
	end
	mainFrame.selectedTab = 1
	for i, tab in ipairs(tabButtons) do
		Skin.SetTabSelected(tab, i == 1)
	end
end

local function createMainFrame()
	local spec = ns.kit.window
	local name = spec.name or (ns.name .. "Frame")
	mainFrame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
	tinsert(UISpecialFrames, name)

	local settings = ns.GetSettings()
	mainFrame:SetScale(settings.uiScale or 1)
	local screenWidth, screenHeight = screenSize()
	local width = math.max(settings.windowWidth or DEFAULT_WIDTH, MIN_WIDTH)
	local height = math.max(settings.windowHeight or DEFAULT_HEIGHT, MIN_HEIGHT)
	mainFrame:SetSize(math.min(width, screenWidth), math.min(height, screenHeight))
	if settings.windowPoint then
		mainFrame:SetPoint(settings.windowPoint, UIParent, settings.windowRelativePoint or settings.windowPoint, settings.windowX, settings.windowY)
	else
		mainFrame:SetPoint("CENTER")
	end
	mainFrame:SetFrameStrata("HIGH")
	mainFrame:SetToplevel(true)
	ns.KeepBehindMap()
	mainFrame:SetResizable(true)
	mainFrame:SetClampedToScreen(true)
	if mainFrame.SetResizeBounds then
		mainFrame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT, screenWidth, screenHeight)
	end
	if mainFrame.SetDontSavePosition then
		mainFrame:SetDontSavePosition(true)
	end
	ns.MakeMovable(mainFrame, savePosition)
	local skinned = Skin.Window(mainFrame)
	if not skinned then
		mainFrame:SetBackdrop({
			edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
			edgeSize = 32,
			insets = { left = 11, right = 12, top = 12, bottom = 11 },
		})
		mainFrame:SetBackdropBorderColor(0.85, 0.68, 0.3, 1)
	end
	mainFrame:SetAlpha(settings.windowAlpha or 1)
	mainFrame:Hide()

	local footerBand
	if skinned then
		footerBand = Skin.CreateArtHost(mainFrame):CreateTexture(nil, "BACKGROUND", nil, -4)
		footerBand:SetPoint("BOTTOMLEFT", 0, 0)
		footerBand:SetPoint("BOTTOMRIGHT", 0, 0)
		footerBand:SetHeight(34)
		Skin.Band(footerBand)
	else
		local fill = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -8)
		fill:SetPoint("TOPLEFT", 11, -9)
		fill:SetPoint("BOTTOMRIGHT", -9, 8)
		fill:SetColorTexture(0.1, 0.08, 0.06, 1)

		local headerBand = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -4)
		headerBand:SetPoint("TOPLEFT", 14, -12)
		headerBand:SetPoint("TOPRIGHT", -14, -12)
		headerBand:SetHeight(22)
		headerBand:SetColorTexture(0.42, 0.3, 0.14, 1)

		footerBand = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -4)
		footerBand:SetPoint("BOTTOMLEFT", 14, 12)
		footerBand:SetPoint("BOTTOMRIGHT", -14, 12)
		footerBand:SetHeight(22)
		footerBand:SetColorTexture(0.42, 0.3, 0.14, 1)

		for _, band in ipairs({ headerBand, footerBand }) do
			local grain = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -3)
			grain:SetAllPoints(band)
			grain:SetTexture("Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal")
			grain:SetVertexColor(0.75, 0.6, 0.35, 0.75)
			band.grain = grain
		end
	end

	local title = Skin.Text(mainFrame, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -14)
	title:SetText(ns.kit.title)
	Skin.Title(title, mainFrame)

	local close = ns.CreateButton(mainFrame, "X", 20, 20, function() mainFrame:Hide() end, nil, "CloseButton")
	close:SetPoint("TOPRIGHT", -18, -13)
	Skin.CloseButton(close, mainFrame)

	local minimizeButton = ns.CreateButton(mainFrame, "_", 20, skinned and 18 or 20)
	minimizeButton:SetPoint("RIGHT", close, "LEFT", -4, 0)
	ns.SetSign(minimizeButton, "_")

	mainFrame.footer = Skin.Text(mainFrame, "ARTWORK", "GameFontNormalSmall")
	mainFrame.footer:SetPoint("LEFT", footerBand, "LEFT", skinned and 14 or 6, 0)
	if skinned then
		Skin.SetFont(mainFrame.footer, "GameFontHighlight")
		mainFrame.footer:SetTextColor(1, 1, 1, 0.7)
	else
		local footerFont, _, footerFlags = mainFrame.footer:GetFont()
		mainFrame.footer:SetFont(footerFont, 12, footerFlags)
		mainFrame.footer:SetTextColor(0.06, 0.04, 0.02, 1)
		mainFrame.footer:SetShadowOffset(0, 0)
	end

	-- its own frame so the credit shows on hovering just this part
	local footerData = CreateFrame("Frame", nil, mainFrame)
	footerData:SetPoint("LEFT", mainFrame.footer, "RIGHT", 8, 0)
	footerData:SetSize(10, 16)
	footerData.text = Skin.Text(footerData, "ARTWORK", "GameFontNormalSmall")
	footerData.text:SetPoint("LEFT")
	footerData.text:SetFont(mainFrame.footer:GetFont())
	footerData.text:SetTextColor(mainFrame.footer:GetTextColor())
	footerData.text:SetShadowOffset(mainFrame.footer:GetShadowOffset())
	if spec.credit and spec.credit.tooltip then
		ns.AttachTooltip(footerData, spec.credit.tooltip)
	end
	mainFrame.footerData = footerData

	tabs = spec.tabs
	for i, tab in ipairs(tabs) do
		tabIndex[tab.id] = i
	end
	createTabs()

	for i = 1, #tabs do
		local content = CreateFrame("Frame", nil, mainFrame)
		content:SetPoint("TOPLEFT", 0, skinned and -SKINNED_CONTENT_TOP or -CONTENT_TOP)
		content:SetPoint("BOTTOMRIGHT", 0, 44)
		content:Hide()
		contents[i] = content
	end
	for i, tab in ipairs(tabs) do
		local ok, err = pcall(tab.build, contents[i])
		if not ok then
			ns.Debug.Log("window", tab.id .. ": " .. tostring(err))
			local note = ns.CreateLabel(contents[i], "This tab hit an error. /reload to try again, and please send the debug report.", "GameFontHighlight")
			note:SetPoint("TOPLEFT", 20, -20)
		end
	end

	local resizeGrip = createResizeGrip()
	Skin.OnChanged(function() ns.RefreshAll() end)

	local minimized = false
	local expandedWidth, expandedHeight
	local function setMinimized(min)
		local right, top = mainFrame:GetRight(), mainFrame:GetTop()
		if right and top then
			mainFrame:ClearAllPoints()
			mainFrame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
			savePosition()
		end
		minimized = min
		mainFrame.isMinimized = min
		mainFrame:SetResizable(not min)
		resizeGrip:SetShown(not min)
		for _, tab in ipairs(tabButtons) do
			tab:SetShown(not min)
		end
		footerBand:SetShown(not min)
		if footerBand.grain then
			footerBand.grain:SetShown(not min)
		end
		mainFrame.footer:SetShown(not min)
		if min then
			mainFrame.footerData:Hide()
			expandedWidth, expandedHeight = mainFrame:GetSize()
			for _, content in ipairs(contents) do
				content:Hide()
			end
			mainFrame:SetSize(MINIMIZED_WIDTH, skinned and SKINNED_MINIMIZED_HEIGHT or MINIMIZED_HEIGHT)
			ns.SetSign(minimizeButton, "+")
		else
			mainFrame:SetSize(expandedWidth or MIN_WIDTH, expandedHeight or MIN_HEIGHT)
			selectTab(mainFrame.selectedTab or 1)
			ns.SetSign(minimizeButton, "_")
		end
	end
	minimizeButton:SetScript("OnClick", function() setMinimized(not minimized) end)
	ns.AttachHookTooltip(minimizeButton, "Tuck it away: just the title bar stays. Click again to bring it back.")
	mainFrame.SetMinimized = setMinimized

	mainFrame:SetScript("OnShow", function()
		if not minimized then
			selectTab(mainFrame.selectedTab or 1)
		end
	end)
end

function ns.SetMainWindowScale(scale)
	ns.GetSettings().uiScale = scale
	if mainFrame and ns.SetScaleKeepingTopLeft(mainFrame, scale) then
		savePosition()
	end
end

function ns.EnsureMainFrame()
	if not mainFrame then
		createMainFrame()
	end
	return mainFrame
end

function ns.IsMainWindowShown()
	return mainFrame ~= nil and mainFrame:IsShown() and not mainFrame.isMinimized
end

function ns.ToggleMainWindow()
	local f = ns.EnsureMainFrame()
	f:SetShown(not f:IsShown())
end

function ns.ShowMainWindow()
	ns.EnsureMainFrame():Show()
end

function ns.SelectMainTab(id)
	ns.EnsureMainFrame()
	local index = tabIndex[id]
	if not index then
		return false
	end
	mainFrame:Show()
	if mainFrame.isMinimized then
		mainFrame.SetMinimized(false)
	end
	if mainFrame.selectedTab ~= index then
		setTab(index)
	end
	return true
end

local refreshPending, alwaysPending = false, false

local function refreshAllNow()
	refreshPending = false
	local always = alwaysPending
	alwaysPending = false
	if always and ns.kit.window and ns.kit.window.refreshAlways then
		ns.kit.window.refreshAlways()
	end
	if not ns.IsMainWindowShown() then
		return
	end
	local tab = tabs[mainFrame.selectedTab or 1]
	if tab and tab.refresh then
		local ok, err = pcall(tab.refresh)
		if not ok then
			ns.Debug.Log("window", tab.id .. " refresh: " .. tostring(err))
		end
	end
	ns.RefreshFooter()
end

-- coalesced: game events fire in bursts
function ns.RefreshAll()
	alwaysPending = true
	ns.RefreshMainWindow()
end

-- the main window only, for what refreshAlways itself redraws
function ns.RefreshMainWindow()
	if refreshPending then
		return
	end
	refreshPending = true
	C_Timer.After(0.1, refreshAllNow)
end

function ns.ResetUISettings()
	local settings = ns.GetSettings()
	settings.windowPoint, settings.windowRelativePoint, settings.windowX, settings.windowY = nil, nil, nil, nil
	settings.windowWidth, settings.windowHeight = nil, nil
	settings.uiScale, settings.windowAlpha = 1.0, 1.0
	settings.guideScale, settings.guideAlpha = 1.0, 1.0
	settings.guideWindowSize = nil
	settings.windowPositions = {}
	settings.listSplit = 0.36
	settings.minimapIcon = { hide = false, angle = 210 }
end

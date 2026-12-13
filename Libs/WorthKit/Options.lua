-- The family's settings pieces: section boxes, checkboxes, sliders, and the General and Danger Zone sections.
local _, ns = ...
local Skin = ns.Skin

local RELOAD_POPUP = ns.name:upper() .. "_SKIN_RELOAD"
local RESET_POPUP = ns.name:upper() .. "_CONFIRM_RESET_UI"

StaticPopupDialogs[RELOAD_POPUP] = {
	text = "%s needs to reload your UI to change its look.",
	button1 = "Reload Now",
	button2 = "Later",
	OnAccept = function() ReloadUI() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs[RESET_POPUP] = {
	text = "Reset %s's windows (position, size, scale, opacity) and minimap button? Your UI will reload.",
	button1 = "Reset UI",
	button2 = "Cancel",
	OnAccept = function()
		ns.ResetUISettings()
		ReloadUI()
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

function ns.CreateOptionCheckbox(parent, x, y, text, checked, onClick, tooltip)
	local check = ns.CreateSmallCheckbox(parent, 24, checked, onClick)
	check:SetPoint("TOPLEFT", x, y)
	local label = Skin.Text(parent, "ARTWORK", "GameFontHighlightSmall")
	label:SetPoint("LEFT", check, "RIGHT", 4, 0)
	label:SetText(text)
	check.label = label
	if tooltip then
		ns.AttachHookTooltip(check, tooltip)
	end
	return check
end

function ns.CreateOptionSlider(parent, opts)
	local label = Skin.Text(parent, "ARTWORK", "GameFontNormalSmall")
	label:SetPoint("TOPLEFT", opts.x, opts.y)
	label:SetText(opts.label)

	local function formatValue(v)
		return tostring(math.floor(v * 100 + 0.5))
	end

	local slider = ns.CreateSmallSlider(parent, opts.width or 150, opts.min, opts.max, opts.step, opts.getValue, function() end)
	slider:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 2, -12)

	local lowText = Skin.Text(parent, "ARTWORK", "GameFontDisableSmall")
	lowText:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -2)
	lowText:SetText(formatValue(opts.min) .. "%")
	local highText = Skin.Text(parent, "ARTWORK", "GameFontDisableSmall")
	highText:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -2)
	highText:SetText(formatValue(opts.max) .. "%")

	local valueBox = ns.CreateSmallEditBox(parent, 36, 14)
	valueBox:SetPoint("TOP", slider, "BOTTOM", 0, -2)
	valueBox:SetText(formatValue(opts.getValue()))

	slider:SetScript("OnValueChanged", function(_, value)
		valueBox:SetText(formatValue(value))
		if not opts.commitOnRelease then
			opts.setValue(value)
		end
	end)
	if opts.commitOnRelease then
		slider:SetScript("OnMouseUp", function(self) opts.setValue(self:GetValue()) end)
	end

	local function applyBox()
		local num = tonumber(valueBox:GetText())
		if num then
			num = math.max(opts.min, math.min(opts.max, num / 100))
			slider:SetValue(num)
			opts.setValue(num)
		end
		valueBox:SetText(formatValue(opts.getValue()))
		valueBox:ClearFocus()
	end
	valueBox:SetScript("OnEnterPressed", applyBox)
	valueBox:SetScript("OnEditFocusLost", applyBox)
	valueBox:SetScript("OnEscapePressed", function(self)
		self:SetText(formatValue(opts.getValue()))
		self:ClearFocus()
	end)
	return slider
end

function ns.CreateSectionBox(parent, y, height, title)
	local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	box:SetPoint("TOPLEFT", 12, y)
	box:SetPoint("TOPRIGHT", -12, y)
	box:SetHeight(height)
	ns.ApplyPanelBackdrop(box, 0.4)
	local titleText = Skin.Text(box, "ARTWORK", "GameFontNormal")
	titleText:SetPoint("TOPLEFT", 8, -6)
	titleText:SetText(title)
	Skin.Section(titleText)
	box.titleText = titleText
	return box
end

-- a scrolling page; its child is what the sections go on
function ns.CreateOptionsPage(parent, top)
	local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
	ns.SetGentleScroll(scroll)
	Skin.ScrollBar(scroll)
	scroll:SetPoint("TOPLEFT", 0, top or -2)
	scroll:SetPoint("BOTTOMRIGHT", -34, 0)
	local child = CreateFrame("Frame", nil, scroll)
	scroll:SetScrollChild(child)
	scroll:SetScript("OnSizeChanged", function(_, width) child:SetWidth(width) end)
	child:SetWidth(math.max(600, parent:GetWidth() - 34))
	return scroll, child
end

local function themeOptions()
	local options = {
		{ value = "default", text = "Default" },
		{ value = "dark", text = "Dark" },
	}
	if Skin.IsAvailable() then
		options[3] = { value = "ellesmere", text = "EllesmereUI" }
	elseif ns.GetSettings().theme == "ellesmere" then
		options[3] = { value = "ellesmere", text = "EllesmereUI (not loaded)" }
	end
	return options
end

local function themeTooltip()
	local title = ns.kit.title
	local text = "How " .. title .. "'s windows look. Changes after a reload.\n\n"
		.. "Default: gold and parchment.\n"
		.. "Dark: flat and dark, with gold accents.\n"
		.. "EllesmereUI: your EllesmereUI look, font and accent color. Needs its Blizzard Skins+ module, "
		.. "with " .. title .. " left on under Window Skins > Third-Party Addons. Without them it uses Dark."
	if Skin.RequestedTheme() == "ellesmere" and Skin.Theme() == "dark" then
		text = text .. "\n\n|cffff6060Using Dark right now: EllesmereUI's skinning is off, or was turned on after " .. title .. " opened.|r"
	end
	return text
end

local function fontOptions()
	local saved = ns.GetSettings().font
	local options = { { value = "", text = "Theme default" } }
	local found = saved == ""
	for _, font in ipairs(Skin.ListFonts()) do
		options[#options + 1] = { value = font.name, text = font.name, font = font.path }
		found = found or font.name == saved
	end
	if not found then
		options[#options + 1] = { value = saved, text = saved .. " (missing)" }
	end
	return options
end

local function fontTooltip()
	local text = "The font for " .. ns.kit.title .. "'s text. Changes after a reload.\n\n"
		.. "Lists the game's own fonts and any your other addons share (through LibSharedMedia).\n\n"
		.. "Theme default: the game's font, or your EllesmereUI font with that theme."
	if Skin.FontMissing() then
		text = text .. "\n\n|cffff6060Your font wasn't found, so the theme's own is in use. Was its addon turned off?|r"
	end
	return text
end

local function offerReload()
	local settings = ns.GetSettings()
	if settings.theme ~= Skin.RequestedTheme() or settings.font ~= Skin.RequestedFont() then
		StaticPopup_Show(RELOAD_POPUP, ns.kit.title)
	else
		StaticPopup_Hide(RELOAD_POPUP)
	end
end

-- Theme, Font, Opacity, Scale, minimap icon, chat messages; extra = { { text, get, set, tooltip } } fills the free slots
function ns.BuildGeneralBox(parent, y, extra)
	local height = 182
	local box = ns.CreateSectionBox(parent, y, height, "General")
	local settings = ns.GetSettings()

	local themeLabel = ns.CreateLabel(box, "Theme", "GameFontHighlightSmall")
	themeLabel:SetPoint("TOPLEFT", 12, -34)
	local themeDropdown = ns.CreateDropdown(box, themeOptions, function(value) return settings.theme == value end, function(value)
		settings.theme = value
		offerReload()
	end, 150, 20)
	themeDropdown:SetPoint("LEFT", themeLabel, "RIGHT", 8, 0)
	ns.AttachHookTooltip(themeDropdown, themeTooltip)

	local fontLabel = ns.CreateLabel(box, "Font", "GameFontHighlightSmall")
	fontLabel:SetPoint("LEFT", themeDropdown, "RIGHT", 24, 0)
	local fontDropdown = ns.CreateDropdown(box, fontOptions, function(value) return settings.font == value end, function(value)
		settings.font = value
		offerReload()
	end, 180, 20, 320)
	fontDropdown:SetPoint("LEFT", fontLabel, "RIGHT", 8, 0)
	ns.AttachHookTooltip(fontDropdown, fontTooltip)

	ns.CreateOptionSlider(box, {
		x = 10, y = -62, label = "Opacity", min = 0.3, max = 1.0, step = 0.05, width = 150,
		getValue = function() return settings.windowAlpha end,
		setValue = function(value)
			settings.windowAlpha = value
			ns.EnsureMainFrame():SetAlpha(value)
		end,
	})
	ns.CreateOptionSlider(box, {
		x = 200, y = -62, label = "Scale", min = 0.6, max = 1.6, step = 0.05, width = 150, commitOnRelease = true,
		getValue = function() return settings.uiScale end,
		setValue = function(value)
			ns.EnsureMainFrame()
			ns.SetMainWindowScale(value)
		end,
	})

	local slots = { { 10, -124 }, { 200, -124 }, { 10, -148 }, { 200, -148 } }
	local items = {
		{ "Show minimap icon", function() return not settings.minimapIcon.hide end, function(checked) ns.SetMinimapIconShown(checked) end },
		{ "Show messages in chat", function() return settings.chatMessages ~= false end, function(checked) settings.chatMessages = checked end,
			"Every line " .. ns.kit.title .. " puts in your chat window.\n\nOff, it stays quiet." },
	}
	for _, e in ipairs(extra or {}) do
		items[#items + 1] = e
	end
	for i, e in ipairs(items) do
		local slot = slots[i]
		if slot then
			ns.CreateOptionCheckbox(box, slot[1], slot[2], e[1], e[2](), e[3], e[4])
		end
	end
	return y - height - 6
end

function ns.WaypointOptions()
	local options = {}
	for _, option in ipairs(ns.Waypoints.BACKENDS) do
		local text = option.text
		if not ns.Waypoints.Available(option.value) then
			text = text .. " (not loaded)"
		end
		options[#options + 1] = { value = option.value, text = text }
	end
	return options
end

function ns.BuildDangerBox(parent, y)
	local height = 64
	local box = ns.CreateSectionBox(parent, y, height, "Danger Zone")
	box.titleText:SetTextColor(1, 0.4, 0.4)
	local resetUI = ns.CreateButton(box, "Reset UI", 100, 22, function() StaticPopup_Show(RESET_POPUP, ns.kit.title) end,
		"Position, size, scale and opacity of the windows, and the minimap button. Reloads your UI.")
	resetUI:SetPoint("TOPLEFT", 10, -30)
	return y - height - 6
end

-- the page's last line: version, a sentence about the data, and the debug report
function ns.BuildOptionsFooter(parent, y, text)
	local debug = ns.CreateButton(parent, "Debug report", 110, 22, function() ns.ShowDebug() end,
		"A plain-text report of versions, settings and what " .. ns.kit.title .. " sees right now, ready to copy into a bug report.")
	debug:SetPoint("TOPRIGHT", -12, y - 4)
	local about = ns.CreateLabel(parent, ns.kit.title .. " " .. ns.GetAddonVersion() .. ". " .. (text or ""), "GameFontDisableSmall")
	about:SetPoint("TOPLEFT", 14, y - 8)
	about:SetPoint("RIGHT", debug, "LEFT", -10, 0)
	return y - 34
end

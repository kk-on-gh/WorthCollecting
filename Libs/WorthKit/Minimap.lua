local _, ns = ...

local button

local function updatePosition()
	local radius = (Minimap:GetWidth() / 2) + 5
	local angle = math.rad(ns.GetSettings().minimapIcon.angle or 210)
	local x, y = math.cos(angle), math.sin(angle)
	if GetMinimapShape and GetMinimapShape() ~= "ROUND" then
		local scale = math.max(math.abs(x), math.abs(y))
		x, y = x / scale, y / scale
	end
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x * radius, y * radius)
end

local function onDragUpdate()
	local mx, my = Minimap:GetCenter()
	local px, py = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	px, py = px / scale, py / scale
	ns.GetSettings().minimapIcon.angle = math.deg(math.atan2(py - my, px - mx))
	updatePosition()
end

local function showTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText(ns.kit.title)
	if ns.kit.tooltip then
		ns.kit.tooltip(GameTooltip)
	end
	GameTooltip:AddLine("Left-click to open", 0.8, 0.8, 0.8)
	GameTooltip:AddLine("Right-click for more options", 0.8, 0.8, 0.8)
	GameTooltip:AddLine("Drag to move", 0.8, 0.8, 0.8)
	GameTooltip:Show()
end

-- owned by UIParent: button bags can hide the button before a menu click lands
function ns.ShowKitMenu()
	ns.Skin.ContextMenu(UIParent, function(_, root)
		root:CreateTitle(ns.kit.title)
		if ns.kit.menu then
			ns.kit.menu(root)
		end
		root:CreateDivider()
		root:CreateButton("Debug Report", function() ns.ShowDebug() end)
		if button and button:IsShown() then
			root:CreateButton("Hide Minimap Icon", function() ns.SetMinimapIconShown(false) end)
		else
			root:CreateButton("Show Minimap Icon", function() ns.SetMinimapIconShown(true) end)
		end
	end)
end

local function createButton()
	button = CreateFrame("Button", ns.name .. "MinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")

	local overlay = button:CreateTexture(nil, "OVERLAY")
	overlay:SetSize(53, 53)
	overlay:SetPoint("TOPLEFT")
	overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	local icon = button:CreateTexture(nil, "BACKGROUND")
	icon:SetSize(20, 20)
	icon:SetPoint("CENTER", 0, 1)
	icon:SetTexture(ns.kit.icon)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	button:SetScript("OnEnter", showTooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "RightButton" then
			ns.ShowKitMenu()
		elseif ns.kit.onClick then
			ns.kit.onClick()
		end
	end)
	button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", onDragUpdate) end)
	button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

	updatePosition()
end

function ns.SetMinimapIconShown(shown)
	ns.GetSettings().minimapIcon.hide = not shown
	if not button then
		if shown then
			createButton()
		end
		return
	end
	button:SetShown(shown)
end

function ns.EnsureMinimapButton()
	if not button and not ns.GetSettings().minimapIcon.hide then
		createButton()
	end
	return button
end

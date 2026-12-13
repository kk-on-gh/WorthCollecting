-- Worth family kit: a private copy per addon. The addon fills ns.kit before PLAYER_LOGIN:
-- { title, savedVariable, icon, slash = { "/x", ... }, onClick, menu(root), tooltip(tt), debug = { { title, fn(line) } } }
local ADDON_NAME, ns = ...
ns.name = ADDON_NAME
ns.kit = ns.kit or {}
ns.Defaults = ns.Defaults or { settings = {} }

local KIT_DEFAULTS = {
	theme = "default",
	font = "",
	minimapIcon = { hide = false, angle = 210 },
	waypoints = "auto",
	chatMessages = true,
	windowPositions = {},
	uiScale = 1.0,
	windowAlpha = 1.0,
	guideScale = 1.0,
	guideAlpha = 1.0,
	listSplit = 0.36,
}

local function fillDefaults(target, defaults)
	for key, value in pairs(defaults) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then
				target[key] = {}
			end
			fillDefaults(target[key], value)
		elseif target[key] == nil then
			target[key] = value
		end
	end
end

function ns.InitDatabase()
	local name = ns.kit.savedVariable
	if type(_G[name]) ~= "table" then
		_G[name] = {}
	end
	fillDefaults(ns.Defaults.settings, KIT_DEFAULTS)
	fillDefaults(_G[name], ns.Defaults)
	ns.db = _G[name]
	return ns.db
end

function ns.GetSettings()
	return ns.db and ns.db.settings or ns.Defaults.settings
end

function ns.GetAddonVersion()
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	return get and get(ns.name, "Version") or "?"
end

function ns.Print(msg)
	if ns.GetSettings().chatMessages == false then
		return
	end
	print("|cffd9a54a" .. (ns.kit.title or ns.name) .. "|r: " .. tostring(msg))
end

function ns.ApplyPanelBackdrop(frame, alpha)
	if ns.Skin.Panel(frame, (alpha or 0.7) > 0.8 and "field" or "section") then
		return
	end
	frame:SetBackdrop({
		bgFile = "Interface/Tooltips/UI-Tooltip-Background",
		edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
		edgeSize = 10,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	frame:SetBackdropColor(0.16, 0.11, 0.05, alpha or 0.7)
	frame:SetBackdropBorderColor(1, 0.82, 0, 0.4)
end

local function compartment()
	local kit = ns.kit
	if not (AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon) then
		return
	end
	pcall(AddonCompartmentFrame.RegisterAddon, AddonCompartmentFrame, {
		text = kit.title,
		icon = kit.icon,
		notCheckable = true,
		func = function(_, _, _, _, mouseButton)
			if mouseButton == "RightButton" and ns.ShowKitMenu then
				ns.ShowKitMenu()
			elseif kit.onClick then
				kit.onClick()
			end
		end,
	})
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" and name == ADDON_NAME then
		ns.InitDatabase()
		ns.Skin.Request(ns.GetSettings().theme, ns.GetSettings().font)
		for i, cmd in ipairs(ns.kit.slash or {}) do
			_G["SLASH_" .. ADDON_NAME:upper() .. i] = cmd
		end
		if ns.kit.slash then
			SlashCmdList[ADDON_NAME:upper()] = function(msg)
				if ns.kit.onSlash then
					ns.kit.onSlash(strtrim and strtrim(msg or "") or msg)
				end
			end
		end
		if ns.kit.onLoad then
			ns.kit.onLoad()
		end
	elseif event == "PLAYER_LOGIN" then
		self:UnregisterAllEvents()
		compartment()
		if ns.EnsureMinimapButton then
			ns.EnsureMinimapButton()
		end
		if ns.kit.onLogin then
			ns.kit.onLogin()
		end
	end
end)

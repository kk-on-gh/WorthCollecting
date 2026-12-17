local _, ns = ...
local L, D = ns.L, ns.Data

BINDING_HEADER_WORTHCOLLECTING = L.TITLE
BINDING_NAME_WORTHCOLLECTING_TOGGLE = "Open or close the window"
_G["BINDING_NAME_CLICK WorthCollectingFindButton:LeftButton"] = "Find (guide window)"
_G["BINDING_NAME_CLICK WorthCollectingActionButton:LeftButton"] = "Action (guide window)"

ns.Defaults.settings.listKind = "all"
ns.Defaults.settings.listHave = "missing"
ns.Defaults.settings.listSourcesHidden = {}
ns.Defaults.settings.findMarker = 1
ns.Defaults.settings.findPing = true

local function refresh()
	ns.ForgetEntries()
	ns.RefreshAll()
end

local queued
local function soon()
	if queued then
		return
	end
	queued = true
	C_Timer.After(1, function()
		queued = false
		ns.Ownership.RecordBags()
		refresh()
	end)
end

local function debugCounts(line)
	line("Data: ForeverDB ", D.Version() or "?")
	local byKind, have, unknown = {}, 0, 0
	for _, id in ipairs(D.Collectibles()) do
		local k = D.Item(id).k
		byKind[k] = (byKind[k] or 0) + 1
		local state = ns.Ownership.State(id)
		if state.have then
			have = have + 1
		elseif state.have == nil then
			unknown = unknown + 1
		end
	end
	line("Collectibles: ", byKind.mount or 0, " mounts, ", byKind.pet or 0, " pets, ", byKind.toy or 0, " toys, ",
		byKind.fun or 0, " fun items. Have ", have, ", unknown ", unknown)
	for _, id in ipairs(D.Collectibles()) do
		local item = D.Item(id)
		local state = ns.Ownership.State(id)
		if state.have == nil then
			line("  unknown ", id, " ", item.n or "?", " (", item.k, item.sp and (", species " .. item.sp) or "",
				item.teach and (", spell " .. item.teach) or "", state.mount and (", mount " .. state.mount) or "", ")")
		end
	end
	local notes = 0
	for _ in pairs(ns.Notes or {}) do
		notes = notes + 1
	end
	line("Curated notes: ", notes)
	local chars = 0
	for _ in pairs(ns.db and ns.db.characters or {}) do
		chars = chars + 1
	end
	line("Characters seen: ", chars)
end

-- map = <id>, at = { x, y }, for pasting into Data/Notes.lua
function ns.HereLine()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
	if not (pos and pos.x and pos.y) or (pos.x == 0 and pos.y == 0) then
		return nil
	end
	return string.format("map = %d, at = { %.1f, %.1f },", map, pos.x * 100, pos.y * 100)
end

-- copy box: text_arg1 is the prompt, data the text to copy
StaticPopupDialogs[ns.name .. "_COPY"] = {
	text = "%s",
	button1 = OKAY,
	hasEditBox = true,
	editBoxWidth = 260,
	OnShow = function(self, data)
		local box = self.editBox or self.EditBox
		box:SetText(data or "")
		box:HighlightText()
		box:SetFocus()
	end,
	EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
}

function ns.ShowCopy(prompt, text)
	StaticPopup_Show(ns.name .. "_COPY", prompt, nil, text)
end

function ns.WowheadURL(id)
	return string.format("https://www.wowhead.com/forever/item=%d", id)
end

local function debugGuide(line)
	local find = _G[ns.name .. "FindButton"]
	local action = _G[ns.name .. "ActionButton"]
	line("Find macro: ", find and (tostring(find:GetAttribute("macrotext1")):gsub("\n", " / ")) or "not built")
	line("Action macro: ", action and (tostring(action:GetAttribute("macrotext1")):gsub("\n", " / ")) or "not built")
	local spot, backend = ns.Waypoints.Current()
	line("Waypoint: ", spot and string.format("map %s %.3f,%.3f via %s", spot.mapID, spot.x, spot.y, tostring(backend)) or "none")
	line("Here: ", ns.HereLine() or "no coordinates")
end

ns.kit.title = L.TITLE
ns.kit.savedVariable = "WorthCollectingDB"
ns.kit.icon = "Interface\\AddOns\\WorthCollecting\\Media\\MinimapIcon.png"
ns.kit.slash = { "/wcollect", "/wcol" }
ns.kit.onClick = function() ns.ToggleMainWindow() end
ns.kit.menu = function(root)
	root:CreateButton(L.MENU_OPEN, function() ns.ShowMainWindow() end)
end
ns.kit.tooltip = function(tt)
	local missing, total = ns.MissingCounts()
	tt:AddLine(L.MINIMAP_COUNTS:format(missing, total), 1, 1, 1)
	tt:AddLine(" ")
end
ns.kit.window = {
	name = ns.name .. "MainWindow",
	tabs = {
		{ id = "collection", label = "Collection", refresh = ns.RefreshCollection, build = function(content)
			ns.CreateSplit(content, ns.BuildCollectionList, ns.BuildCollectionDetail)
		end },
		{ id = "options", label = "Options", build = function(content) ns.BuildOptionsPanel(content) end },
		{ id = "about", label = "About", build = function(content) ns.BuildAboutPanel(content) end },
	},
	footer = function() return ns.CollectionFooter() end,
	credit = {
		text = function() return "Data: ForeverDB " .. tostring(D.Version() or "?") end,
		tooltip = "Item, quest, NPC and map data from ForeverDB, built into " .. L.TITLE .. ". Credits are in About.",
	},
	refreshAlways = function() ns.RefreshGuide() end,
}
ns.kit.debug = { { "Collection", debugCounts }, { "Guide", debugGuide } }
ns.kit.onSlash = function(msg)
	local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	if cmd == "debug" then
		ns.ShowDebug()
	elseif cmd == "here" then
		local here = ns.HereLine()
		if here then
			ns.ShowCopy(L.HERE, here)
		else
			ns.Print(L.HERE_NONE)
		end
	elseif cmd == "guide" and tonumber(rest) then
		ns.ShowGuide(tonumber(rest))
	else
		ns.ToggleMainWindow()
	end
end

ns.kit.onLogin = function()
	local f = CreateFrame("Frame")
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED",
		"TOYS_UPDATED", "COMPANION_LEARNED", "PLAYER_ENTERING_WORLD" }) do
		pcall(f.RegisterEvent, f, event)
	end
	f:SetScript("OnEvent", function(_, event)
		if event == "NEW_MOUNT_ADDED" then
			ns.Ownership.Forget()
		end
		soon()
	end)
	soon()
end

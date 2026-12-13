-- Options tab: the family's General and Danger Zone sections, and a Guide section of our own.
local _, ns = ...

local MARKERS = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }

local function markerOptions()
	local options = { { value = 0, text = "Don't mark" } }
	for i, name in ipairs(MARKERS) do
		options[#options + 1] = { value = i, text = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i .. ":14|t "
			.. (_G["RAID_TARGET_" .. i] or name) }
	end
	return options
end

local function buildGuideBox(parent, y)
	local height = 152
	local box = ns.CreateSectionBox(parent, y, height, "Guide")
	local settings = ns.GetSettings()

	local label = ns.CreateLabel(box, "Waypoints through", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", 12, -34)
	local dropdown = ns.CreateDropdown(box, ns.WaypointOptions, function(value) return settings.waypoints == value end, function(value)
		settings.waypoints = value
		ns.Waypoints.Clear()
		ns.RefreshGuide()
	end, 190, 20)
	dropdown:SetPoint("LEFT", label, "RIGHT", 8, 0)
	ns.AttachHookTooltip(dropdown, "Where Guide Me and Go send each step.\n\n"
		.. "Automatic: Shortest Path Forever (routes with flights, boats and portals), else TomTom's arrow, "
		.. "else the game's own map pin (which WaypointUI and similar addons follow).\n\n"
		.. "A pick that isn't loaded falls back to the game's pin.")

	local markLabel = ns.CreateLabel(box, "Find marks it with", "GameFontHighlightSmall")
	markLabel:SetPoint("TOPLEFT", 12, -64)
	local mark = ns.CreateDropdown(box, markerOptions, function(value) return (settings.findMarker or 0) == value end, function(value)
		settings.findMarker = value
		ns.RefreshGuide()
	end, 130, 20)
	mark:SetPoint("LEFT", markLabel, "RIGHT", 8, 0)
	ns.AttachHookTooltip(mark, "The raid marker Find puts on who it targets.\n\nIn a raid you need lead or assist to mark.")
	local ping = ns.CreateOptionCheckbox(box, 10, -60, "Find pings it", settings.findPing, function(checked)
		settings.findPing = checked
		ns.RefreshGuide()
	end, "Find also sends the plain ping (the ping key's) on who it targets, so your group sees it too.")
	ping:ClearAllPoints()
	ping:SetPoint("LEFT", mark, "RIGHT", 20, 0)

	ns.CreateOptionSlider(box, {
		x = 10, y = -92, label = "Guide window opacity", min = 0.3, max = 1.0, step = 0.05, width = 150,
		getValue = function() return settings.guideAlpha end,
		setValue = function(value) ns.SetGuideWindowAlpha(value) end,
	})
	ns.CreateOptionSlider(box, {
		x = 200, y = -92, label = "Guide window scale", min = 0.6, max = 2.0, step = 0.05, width = 150, commitOnRelease = true,
		getValue = function() return settings.guideScale end,
		setValue = function(value) ns.SetGuideWindowScale(value) end,
	})
	return y - height - 6
end

function ns.BuildOptionsPanel(parent)
	local _, child = ns.CreateOptionsPage(parent, -4)
	local y = -8
	y = ns.BuildGeneralBox(child, y)
	y = buildGuideBox(child, y)
	y = ns.BuildDangerBox(child, y)
	y = ns.BuildOptionsFooter(child, y, (ns.L.ORIGIN:format(tostring(ns.Data.Version()))))
	child:SetHeight(-y + 10)
end

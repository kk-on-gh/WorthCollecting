-- Options tab: the family's General and Danger Zone sections, and a Guide section of our own.
local _, ns = ...

local function buildGuideBox(parent, y)
	local height = 116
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

	ns.CreateOptionSlider(box, {
		x = 10, y = -62, label = "Guide window opacity", min = 0.3, max = 1.0, step = 0.05, width = 150,
		getValue = function() return settings.guideAlpha end,
		setValue = function(value) ns.SetGuideWindowAlpha(value) end,
	})
	ns.CreateOptionSlider(box, {
		x = 200, y = -62, label = "Guide window scale", min = 0.6, max = 2.0, step = 0.05, width = 150, commitOnRelease = true,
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

-- A plain-text report for working out what went wrong, plus a short log. Nothing is sent anywhere.
-- Addons add sections through ns.kit.debug = { { title, fn(line) } }.
local _, ns = ...
local Skin = ns.Skin
local D = {}
ns.Debug = D

local LOG_SIZE = 80
local log = {}

function D.Log(category, message)
	log[#log + 1] = { clock = date and date("%H:%M:%S") or "", category = category, message = tostring(message) }
	if #log > LOG_SIZE then
		table.remove(log, 1)
	end
end

local function header(line)
	line(ns.kit.title, " debug report, ", date and date("%Y-%m-%d %H:%M:%S") or "")
	local version, build = "?", "?"
	if GetBuildInfo then
		version, build = GetBuildInfo()
	end
	line(ns.kit.title, " ", ns.GetAddonVersion(), "  |  client ", version, " (", build, ")  |  ", GetLocale and GetLocale() or "?")
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	line(UnitName and UnitName("player") or "?", ", level ", UnitLevel and UnitLevel("player") or "?", ", ",
		UnitFactionGroup and UnitFactionGroup("player") or "?", ", map ", tostring(map))
	line("Theme ", ns.Skin.Theme and ns.Skin.Theme() or "?", ", waypoints ", tostring(ns.GetSettings().waypoints))
end

function D.Report()
	local out = {}
	local function line(...)
		local parts = {}
		for i = 1, select("#", ...) do
			parts[#parts + 1] = tostring((select(i, ...)))
		end
		out[#out + 1] = table.concat(parts, "")
	end
	local parts = { { nil, header } }
	for _, s in ipairs(ns.kit.debug or {}) do
		parts[#parts + 1] = s
	end
	parts[#parts + 1] = { "Recent events", function()
		for _, entry in ipairs(log) do
			line("  ", entry.clock, " [", entry.category, "] ", entry.message)
		end
	end }
	for _, part in ipairs(parts) do
		if part[1] then
			out[#out + 1] = ""
			out[#out + 1] = "== " .. part[1] .. " =="
		end
		local ok, err = pcall(part[2], line)
		if not ok then
			line("(this part failed: ", err, ")")
		end
	end
	return table.concat(out, "\n")
end

local frame, edit, scroll

local function fill()
	local text = D.Report()
	edit.report = text
	edit:SetText(text)
	edit:SetCursorPosition(0)
	scroll:SetVerticalScroll(0)
end

local function build()
	frame = ns.CreatePopupFrame(ns.name .. "DebugFrame", 760, 540, ns.kit.title .. ": debug report", "debug")

	local hint = ns.CreateLabel(frame, "Click Select all, press Ctrl+C, then paste it wherever you're reporting the problem.", "GameFontHighlightSmall")
	hint:SetPoint("TOPLEFT", 20, -48)
	hint:SetPoint("RIGHT", -20, 0)

	local box = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	box:SetPoint("TOPLEFT", 16, -70)
	box:SetPoint("BOTTOMRIGHT", -16, 48)
	ns.ApplyPanelBackdrop(box, 0.9)

	scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 8, -8)
	scroll:SetPoint("BOTTOMRIGHT", -28, 8)
	ns.SetGentleScroll(scroll)
	Skin.ScrollBar(scroll)

	edit = CreateFrame("EditBox", nil, scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(0)
	Skin.SetFont(edit, "GameFontHighlightSmall")
	edit:SetWidth(680)
	scroll:SetScrollChild(edit)
	scroll:SetScript("OnSizeChanged", function(_, width) edit:SetWidth(width) end)
	-- read-only: typing puts the report back
	edit:SetScript("OnTextChanged", function(self, userInput)
		if userInput and self.report then
			self:SetText(self.report)
		end
	end)
	edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	edit:SetScript("OnCursorChanged", function(self, _, y, _, height)
		local top, bottom = scroll:GetVerticalScroll(), scroll:GetVerticalScroll() + scroll:GetHeight()
		y = -y
		if y < top then
			scroll:SetVerticalScroll(y)
		elseif y + height > bottom then
			scroll:SetVerticalScroll(math.max(0, y + height - scroll:GetHeight()))
		end
	end)

	local selectAll = ns.CreateButton(frame, "Select all", 110, 22, function()
		edit:SetFocus()
		edit:HighlightText()
	end, "Selects the whole report, ready for Ctrl+C.")
	selectAll:SetPoint("BOTTOMRIGHT", -16, 16)

	local refresh = ns.CreateButton(frame, "Refresh", 90, 22, fill, "Builds the report again with what's true right now.")
	refresh:SetPoint("RIGHT", selectAll, "LEFT", -8, 0)

	frame:SetScript("OnShow", fill)
end

function ns.ShowDebug()
	if not frame then
		build()
	end
	if frame:IsShown() then
		fill()
	else
		frame:Show()
	end
end

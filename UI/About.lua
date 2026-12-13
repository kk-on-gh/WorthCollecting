-- About tab, laid out like Worth Preparing's: who, what, credits, patch notes.
local _, ns = ...
local Skin = ns.Skin

local CREDITS = {
	"Item, quest, NPC and map data: ForeverDB (GNU GPL v3), merged from QuestieDB, VMaNGOS, cMaNGOS, AllTheThings, "
		.. "pfQuest, LegacyForever, Shortest Path Forever and Drop Tables. Their licences ship in Data\\Licenses.",
	"Drop chances in part from Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables (CC BY-SA 4.0).",
}

local expanded = {}
local scroll, scrollChild
local pool, used = {}, 0
local headerPool, headersUsed = {}, 0

local function getString(template)
	used = used + 1
	local fs = pool[used]
	if not fs then
		fs = Skin.Text(scrollChild, "ARTWORK", template)
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(true)
		pool[used] = fs
	end
	Skin.SetFont(fs, template)
	fs:SetTextColor(1, 1, 1)
	fs:ClearAllPoints()
	fs:Show()
	return fs
end

local function getHeader()
	headersUsed = headersUsed + 1
	local header = headerPool[headersUsed]
	if not header then
		header = CreateFrame("Button", nil, scrollChild)
		header:SetHeight(20)
		header.text = Skin.Text(header, "ARTWORK", "GameFontNormal")
		header.text:SetPoint("LEFT", 4, 0)
		Skin.Heading(header.text)
		local hl = header:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		Skin.Hover(hl, 0.08)
		headerPool[headersUsed] = header
	end
	header:ClearAllPoints()
	header:Show()
	return header
end

local function layout()
	used, headersUsed = 0, 0
	local width = math.max(200, scroll:GetWidth())
	scrollChild:SetWidth(width)
	local y = -4
	for i, entry in ipairs(ns.CHANGELOG) do
		local key = entry.version
		if expanded[key] == nil then
			expanded[key] = i == 1
		end
		local header = getHeader()
		header:SetPoint("TOPLEFT", 0, y)
		header:SetPoint("RIGHT", scrollChild, "RIGHT", -4, 0)
		local tag = entry.shipped and "" or "  |cffff6060(unreleased)|r"
		header.text:SetText((expanded[key] and "[-] " or "[+] ") .. "v" .. entry.version
			.. ((entry.date or "") ~= "" and (", " .. entry.date) or "") .. tag)
		header:SetScript("OnClick", function()
			expanded[key] = not expanded[key]
			layout()
		end)
		y = y - 22
		if expanded[key] then
			for _, section in ipairs(entry.sections) do
				local label = getString("GameFontNormalSmall")
				label:SetPoint("TOPLEFT", 16, y)
				label:SetWidth(width - 32)
				label:SetTextColor(Skin.AccentColor())
				label:SetText(section.heading)
				y = y - 16
				for _, item in ipairs(section.items) do
					local fs = getString("GameFontHighlightSmall")
					fs:SetPoint("TOPLEFT", 26, y)
					fs:SetWidth(width - 42)
					fs:SetText("- " .. item)
					y = y - fs:GetStringHeight() - 6
				end
				y = y - 6
			end
		end
		y = y - 6
	end
	for i = used + 1, #pool do
		pool[i]:Hide()
	end
	for i = headersUsed + 1, #headerPool do
		headerPool[i]:Hide()
	end
	scrollChild:SetHeight(-y + 10)
end

local function sectionLabel(parent, text, size)
	local label = Skin.Text(parent, "ARTWORK", "GameFontNormalSmall")
	label:SetText(text)
	local font, _, flags = label:GetFont()
	label:SetFont(font, size, flags)
	Skin.Heading(label)
	return label
end

function ns.BuildAboutPanel(parent)
	local PAD = 20
	local header = CreateFrame("Frame", nil, parent)
	header:SetPoint("TOPLEFT", PAD, -PAD)
	header:SetPoint("TOPRIGHT", -PAD, -PAD)
	header:SetHeight(94)

	local logo = header:CreateTexture(nil, "ARTWORK")
	logo:SetSize(56, 56)
	logo:SetPoint("TOPLEFT", 0, 0)
	logo:SetTexture(ns.kit.icon)

	local title = Skin.Text(header, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 14, -2)
	title:SetText(ns.kit.title)
	Skin.Heading(title)
	local titleFont, titleSize, titleFlags = title:GetFont()
	titleSize = titleSize + 2
	title:SetFont(titleFont, titleSize, titleFlags)

	local version = Skin.Text(header, "ARTWORK", "GameFontHighlightSmall")
	version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
	version:SetText("Version " .. tostring(ns.GetAddonVersion()) .. "  \124\124  Data: ForeverDB " .. tostring(ns.Data.Version()))

	local welcome = Skin.Text(header, "ARTWORK", "GameFontHighlight")
	welcome:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -12)
	welcome:SetPoint("RIGHT", header, "RIGHT", 0, 0)
	welcome:SetJustifyH("LEFT")
	welcome:SetWordWrap(true)
	welcome:SetSpacing(3)
	welcome:SetText("Thank you for trying Worth Collecting!\n"
		.. "Pick a mount, pet, toy or fun item to see how to get it, and Guide Me walks you there one step at a time.\n"
		.. "Tips marked \"Not yet confirmed\" haven't been checked in game yet. If one is wrong, I'd love to hear.")

	local creditsLabel = sectionLabel(header, "Credits", titleSize - 2)
	creditsLabel:SetPoint("TOPLEFT", welcome, "BOTTOMLEFT", 0, -14)
	local prev = creditsLabel
	for _, line in ipairs(CREDITS) do
		local fs = Skin.Text(header, "ARTWORK", "GameFontHighlightSmall")
		fs:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == creditsLabel and -6 or -4)
		fs:SetPoint("RIGHT", header, "RIGHT", 0, 0)
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(true)
		fs:SetText(line)
		prev = fs
	end

	local notesLabel = sectionLabel(header, "Patch Notes", titleSize - 2)
	notesLabel:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -14)

	scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
	ns.SetGentleScroll(scroll)
	Skin.ScrollBar(scroll)
	scroll:SetPoint("TOPLEFT", notesLabel, "BOTTOMLEFT", 0, -6)
	scroll:SetPoint("BOTTOMRIGHT", -(PAD + 22), PAD)
	scrollChild = CreateFrame("Frame", nil, scroll)
	scrollChild:SetSize(600, 1)
	scroll:SetScrollChild(scrollChild)

	local lastWidth
	scroll:SetScript("OnSizeChanged", function(_, width)
		width = math.floor(width)
		if width > 100 and width ~= lastWidth then
			lastWidth = width
			layout()
		end
	end)
	parent:HookScript("OnShow", function()
		if scroll:GetWidth() > 100 then
			layout()
		end
	end)
end

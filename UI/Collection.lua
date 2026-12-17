-- Collection tab: the list on the left, the selected item's guide on the right.
local _, ns = ...
local Skin, L, D = ns.Skin, ns.L, ns.Data

local ROW_HEIGHT = 38
local CIRCLE = "Interface\\AddOns\\" .. ns.name .. "\\Media\\Circle.png"
local COLORS = {
	have = { 0.35, 0.9, 0.45 },
	missing = { 1, 0.55, 0.15 },
	locked = { 0.6, 0.6, 0.6 },
	current = { 0.35, 0.8, 1 },
	done = { 0.55, 0.55, 0.55 },
	tip = { 0.9, 0.85, 0.6 },
}
ns.COLORS = COLORS

local KIND_FILTERS = {
	{ value = "all", text = L.KIND_ALL },
	{ value = "mount", text = L.KINDS.mount },
	{ value = "pet", text = L.KINDS.pet },
	{ value = "toy", text = L.KINDS.toy },
	{ value = "fun", text = L.KINDS.fun },
}
-- the ways a source can be had, as the Sources filter splits them
local SOURCE_GROUPS = { "vendor", "quest", "loot", "craft", "none", "promo" }
local WAY_GROUP = { vendor = "vendor", quest = "quest", drop = "loot", object = "loot", container = "loot", craft = "craft", combine = "craft" }

local HAVE_FILTERS = {
	{ value = "missing", text = L.STATE_MISSING },
	{ value = "have", text = L.STATE_HAVE },
	{ value = "all", text = L.STATE_ALL },
}

local listScroll, listChild, listEmpty, kindDropdown, haveDropdown, sourceDropdown, search
local rows = {}
local searchText = ""
local entries, entriesFaction
local shownCount, totalCount, haveCount = 0, 0, 0

local header, detailScroll, detailChild, detailEmpty
local stepRows, headings = {}, {}

function ns.ColorText(text, color)
	return string.format("|cff%02x%02x%02x%s|r", color[1] * 255, color[2] * 255, color[3] * 255, text)
end

-- the list ------------------------------------------------------------------------------------------------

-- a note's source = "promo" or "shop": not had in game, kept out of Missing and the counts until you have it
function ns.IsPromo(id)
	local note = ns.Notes and ns.Notes[id]
	return note ~= nil and (note.source == "promo" or note.source == "shop")
end

local function promoWords(id)
	if ns.Notes[id].source == "shop" then
		return L.SHOP, L.SHOP_LONG
	end
	return L.PROMO, L.PROMO_LONG
end

local function counts(id, state)
	return state.have or not ns.IsPromo(id)
end

local function summarize(id)
	local item = D.Item(id)
	local guide = ns.Steps.Build(id)
	local way = guide and guide.way
	local source = way and (L.WAYS[way.kind] or way.kind) or (ns.IsPromo(id) and (promoWords(id))) or L.NO_SOURCE
	local first = way and way.steps[1]
	local zone = first and first.who and first.who.map and ns.MapName(first.who.map)
	return {
		id = id,
		group = way and WAY_GROUP[way.kind] or (ns.IsPromo(id) and "promo") or "none",
		name = item.n,
		icon = item.icon,
		kind = item.k,
		source = source,
		zone = zone,
		onlyFor = guide and guide.onlyFor,
	}
end

local function buildEntries()
	local faction = ns.PlayerFaction()
	if entries and entriesFaction == faction then
		return entries
	end
	entries, entriesFaction = {}, faction
	for _, id in ipairs(D.Collectibles()) do
		local ok, e = pcall(summarize, id)
		if ok then
			e.search = table.concat({ e.name, L.KIND_ONE[e.kind] or "", e.source, e.zone or "" }, " "):lower()
			entries[#entries + 1] = e
		else
			ns.Debug.Log("list", tostring(id) .. ": " .. tostring(e))
		end
	end
	return entries
end

-- short and long words for where you stand, and their color
function ns.Verdict(id, onlyFor)
	local state = ns.Ownership.State(id)
	if ns.IsPromo(id) and not state.have then
		local short, long = promoWords(id)
		if not ns.Notes[id].verified then
			long = long .. "  " .. ns.ColorText("(" .. L.UNCONFIRMED .. ")", COLORS.missing)
		end
		return short, long, COLORS.locked, state
	end
	if onlyFor and not state.have then
		local side = ns.FACTION_NAMES[onlyFor] or onlyFor
		return L.ONLY:format(side), L.ONLY_LONG:format(side), COLORS.locked, state
	end
	if state.have == nil then
		return L.UNKNOWN_SHORT, L.UNKNOWN, COLORS.locked, state
	end
	if state.have then
		if state.usable == false then
			return L.CANT_RIDE_SHORT, L.CANT_RIDE, COLORS.missing, state
		end
		return L.HAVE, L.HAVE_LONG, COLORS.have, state
	end
	return L.MISSING, L.MISSING_LONG, COLORS.missing, state
end

local function createRow(index)
	local row = CreateFrame("Button", nil, listChild)
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
	row:SetPoint("RIGHT", listChild, "RIGHT", 0, 0)

	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	Skin.Hover(hover, 0.08)

	row.selected = row:CreateTexture(nil, "BACKGROUND")
	row.selected:SetAllPoints()
	Skin.Accent(row.selected, 0.16)
	row.selected:Hide()

	row.edge = row:CreateTexture(nil, "ARTWORK")
	row.edge:SetPoint("TOPLEFT")
	row.edge:SetPoint("BOTTOMLEFT")
	row.edge:SetWidth(2)
	Skin.Accent(row.edge, 0.9)
	row.edge:Hide()

	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", 8, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	row.name = Skin.Text(row, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 2)
	row.name:SetPoint("RIGHT", -96, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)

	row.meta = Skin.Text(row, "ARTWORK", "GameFontDisableSmall")
	row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
	row.meta:SetPoint("RIGHT", -96, 0)
	row.meta:SetJustifyH("LEFT")
	row.meta:SetWordWrap(false)

	row.verdict = Skin.Text(row, "ARTWORK", "GameFontHighlightSmall")
	row.verdict:SetPoint("RIGHT", -8, 0)
	row.verdict:SetJustifyH("RIGHT")

	row.dot = row:CreateTexture(nil, "ARTWORK")
	row.dot:SetSize(8, 8)
	row.dot:SetTexture(CIRCLE)
	row.dot:SetPoint("RIGHT", row.verdict, "LEFT", -5, 0)

	local line = row:CreateTexture(nil, "BORDER")
	line:SetPoint("BOTTOMLEFT", 6, 0)
	line:SetPoint("BOTTOMRIGHT", -6, 0)
	line:SetHeight(1)
	Skin.Line(line, 0.12)

	row:SetScript("OnClick", function(self)
		if self.entry then
			ns.SelectItem(self.entry.id)
		end
	end)
	rows[index] = row
	return row
end

local function matches(e, state, words)
	local settings = ns.GetSettings()
	if settings.listKind ~= "all" and e.kind ~= settings.listKind then
		return false
	end
	if settings.listSourcesHidden[e.group] then
		return false
	end
	-- a search looks past the have/missing filter, like WP's
	if #words == 0 then
		if settings.listHave == "missing" and (state.have or not counts(e.id, state)) then
			return false
		end
		if settings.listHave == "have" and not state.have then
			return false
		end
	end
	for _, w in ipairs(words) do
		if not e.search:find(w, 1, true) then
			return false
		end
	end
	return true
end

local function refreshList()
	local words = {}
	for w in searchText:lower():gmatch("%S+") do
		words[#words + 1] = w
	end
	local all = buildEntries()
	local shown, have, total, firstId, selectedShown = 0, 0, 0, nil, false
	for _, e in ipairs(all) do
		local short, _, color, state = ns.Verdict(e.id, e.onlyFor)
		if state.have then
			have = have + 1
		end
		if counts(e.id, state) then
			total = total + 1
		end
		if matches(e, state, words) then
			shown = shown + 1
			local row = rows[shown] or createRow(shown)
			row.entry = e
			row.icon:SetTexture(e.icon or 134400)
			row.name:SetText(e.name)
			row.meta:SetText(L.KIND_ONE[e.kind] .. "  \124\124  " .. e.source .. (e.zone and ("  \124\124  " .. e.zone) or ""))
			row.verdict:SetText(short)
			row.verdict:SetTextColor(color[1], color[2], color[3])
			row.dot:SetVertexColor(color[1], color[2], color[3])
			local selected = ns.selectedItem == e.id
			selectedShown = selectedShown or selected
			row.selected:SetShown(selected)
			row.edge:SetShown(selected)
			row:Show()
			firstId = firstId or e.id
		end
	end
	for i = shown + 1, #rows do
		rows[i]:Hide()
		rows[i].entry = nil
	end
	listChild:SetHeight(math.max(1, shown * ROW_HEIGHT))
	listEmpty:SetShown(shown == 0)
	shownCount, totalCount, haveCount = shown, total, have
	-- nothing picked yet: the first one in the list
	if not ns.selectedItem and firstId then
		ns.selectedItem = firstId
		return refreshList()
	end
	kindDropdown:Refresh()
	haveDropdown:Refresh()
	sourceDropdown:Refresh()
end

function ns.BuildCollectionList(parent)
	local settings = ns.GetSettings()
	kindDropdown = ns.CreateDropdown(parent, KIND_FILTERS, function(value) return settings.listKind == value end, function(value)
		settings.listKind = value
		ns.RefreshAll()
	end, 140, 22)
	kindDropdown:SetPoint("TOPLEFT", 0, -2)
	kindDropdown:SetPoint("RIGHT", parent, "CENTER", -2, 0)
	ns.AttachHookTooltip(kindDropdown, L.KIND_TIP)

	haveDropdown = ns.CreateDropdown(parent, HAVE_FILTERS, function(value) return settings.listHave == value end, function(value)
		settings.listHave = value
		ns.RefreshAll()
	end, 140, 22)
	haveDropdown:SetPoint("TOPLEFT", parent, "TOP", 2, -2)
	haveDropdown:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
	ns.AttachHookTooltip(haveDropdown, L.HAVE_TIP)

	search = ns.CreateSearchBox(parent, L.SEARCH, function(text)
		searchText = text
		ns.RefreshAll()
	end)
	local function sourcesSummary()
		local hidden, shownOne, hiddenOne = 0, nil, nil
		for _, g in ipairs(SOURCE_GROUPS) do
			if settings.listSourcesHidden[g] then
				hidden, hiddenOne = hidden + 1, g
			else
				shownOne = g
			end
		end
		if hidden == 0 then
			return L.SOURCES_ALL
		elseif hidden == #SOURCE_GROUPS - 1 then
			return L.SOURCES[shownOne]
		elseif hidden == 1 then
			return L.SOURCES_WITHOUT[hiddenOne]
		end
		return L.SOURCES_SOME:format(#SOURCE_GROUPS - hidden, #SOURCE_GROUPS)
	end
	sourceDropdown = ns.CreateMultiDropdown(parent, function(root, changed)
		root:CreateTitle(L.SOURCES_TITLE)
		for _, g in ipairs(SOURCE_GROUPS) do
			root:CreateCheckbox(L.SOURCES[g], function() return not settings.listSourcesHidden[g] end, function()
				settings.listSourcesHidden[g] = not settings.listSourcesHidden[g] or nil
				changed()
				ns.RefreshAll()
			end)
		end
		root:CreateButton(L.SOURCES_SHOW_ALL, function()
			wipe(settings.listSourcesHidden)
			changed()
			ns.RefreshAll()
		end)
	end, sourcesSummary, 126, 22)
	sourceDropdown:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -30)
	ns.AttachHookTooltip(sourceDropdown, L.SOURCES_TIP)

	search:SetPoint("TOPLEFT", 0, -30)
	search:SetPoint("RIGHT", sourceDropdown, "LEFT", -4, 0)
	search:SetScript("OnEnterPressed", function(self)
		local first = rows[1] and rows[1]:IsShown() and rows[1].entry
		if first then
			ns.SelectItem(first.id)
		end
		self:ClearFocus()
	end)
	ns.AttachHookTooltip(search, L.SEARCH_TIP)

	local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	box:SetPoint("TOPLEFT", 0, -56)
	box:SetPoint("BOTTOMRIGHT", 0, 0)
	ns.ApplyPanelBackdrop(box, 0.4)

	listScroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
	listScroll:SetPoint("TOPLEFT", 4, -4)
	listScroll:SetPoint("BOTTOMRIGHT", -26, 4)
	ns.SetGentleScroll(listScroll)
	Skin.ScrollBar(listScroll)
	listChild = CreateFrame("Frame", nil, listScroll)
	listChild:SetSize(1, 1)
	listScroll:SetScrollChild(listChild)
	listScroll:SetScript("OnSizeChanged", function(_, width) listChild:SetWidth(width) end)

	listEmpty = CreateFrame("Button", nil, box)
	listEmpty:SetPoint("TOPLEFT", 12, -20)
	listEmpty:SetPoint("RIGHT", -12, 0)
	listEmpty:SetHeight(40)
	listEmpty.text = ns.CreateLabel(listEmpty, L.EMPTY_FILTERED, "GameFontDisableSmall")
	listEmpty.text:SetAllPoints()
	listEmpty.text:SetJustifyH("CENTER")
	listEmpty.text:SetWordWrap(true)
	listEmpty:SetScript("OnClick", function()
		settings.listKind, settings.listHave = "all", "all"
		wipe(settings.listSourcesHidden)
		search:SetText("")
		ns.RefreshAll()
	end)
	listEmpty:Hide()
end

-- the detail pane -----------------------------------------------------------------------------------------

-- tooltip style: green Use: line, gold quoted flavor
function ns.DescribeItem(item)
	local lines = {}
	if item.use then
		lines[#lines + 1] = "|cff1eff00" .. (ITEM_SPELL_TRIGGER_ONUSE or "Use:") .. " " .. item.use .. "|r"
	end
	if item.desc then
		lines[#lines + 1] = "|cffffd100\"" .. item.desc .. "\"|r"
	end
	return #lines > 0 and table.concat(lines, "\n") or nil
end

local function getHeading(index)
	local fs = headings[index]
	if not fs then
		fs = Skin.Text(detailChild, "ARTWORK", "GameFontNormal")
		fs:SetJustifyH("LEFT")
		headings[index] = fs
	end
	return fs
end

local function stepRow(index)
	local row = stepRows[index]
	if row then
		return row
	end
	row = CreateFrame("Button", nil, detailChild)
	row:SetPoint("RIGHT", detailChild, "RIGHT", 0, 0)

	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	Skin.Hover(hover, 0.06)

	row.dot = row:CreateTexture(nil, "ARTWORK")
	row.dot:SetSize(10, 10)
	row.dot:SetTexture(CIRCLE)
	row.dot:SetPoint("TOPLEFT", 8, -8)

	row.num = Skin.Text(row, "ARTWORK", "GameFontNormal")
	row.num:SetPoint("TOPRIGHT", row, "TOPLEFT", 22, -6)
	row.num:SetJustifyH("RIGHT")

	row.name = Skin.Text(row, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("TOPLEFT", 26, -6)
	row.name:SetPoint("RIGHT", row, "RIGHT", -58, 0)
	row.name:SetJustifyH("LEFT")

	row.go = ns.CreateButton(row, L.GO, 44, 20, function(self)
		local target = self:GetParent().target
		local spot = target and ns.NearestSpot(target)
		if spot and not ns.Waypoints.Set(spot, target.name) then
			ns.Waypoints.OpenMap(spot)
		end
	end, L.GO_TIP)
	row.go:SetPoint("TOPRIGHT", -6, -4)

	row.text = Skin.Text(row, "ARTWORK", "GameFontHighlightSmall")
	row.text:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
	row.text:SetPoint("RIGHT", row, "RIGHT", -58, 0)
	row.text:SetJustifyH("LEFT")
	row.text:SetJustifyV("TOP")

	row.tip = Skin.Text(row, "ARTWORK", "GameFontHighlightSmall")
	row.tip:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -3)
	row.tip:SetPoint("RIGHT", row, "RIGHT", -58, 0)
	row.tip:SetJustifyH("LEFT")
	row.tip:SetJustifyV("TOP")

	row:SetScript("OnClick", function(self)
		if self.stepIndex then
			ns.ShowGuide(ns.selectedItem, self.stepIndex)
		end
	end)
	stepRows[index] = row
	return row
end

-- steps are numbered; other rows (after, other ways) get a dot
local function drawRow(row, y, name, text, tip, color, target, faded, number)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", 0, y)
	row:SetPoint("RIGHT", detailChild, "RIGHT", 0, 0)
	row.dot:SetVertexColor(color[1], color[2], color[3])
	row.dot:SetShown(number == nil)
	row.num:SetText(number and (number .. ".") or "")
	row.num:SetTextColor(color[1], color[2], color[3])
	row.num:SetShown(number ~= nil)
	row.name:SetText(name)
	row.name:SetAlpha(faded and 0.55 or 1)
	row.text:SetText(text or "")
	row.text:SetTextColor(color[1], color[2], color[3], faded and 0.7 or 1)
	row.tip:SetText(tip or "")
	row.tip:SetTextColor(COLORS.tip[1], COLORS.tip[2], COLORS.tip[3])
	row.target = target
	row.go:SetShown(target ~= nil and not faded and ns.NearestSpot(target) ~= nil)
	local height = 6 + row.name:GetStringHeight() + 3 + row.text:GetStringHeight()
	if tip and tip ~= "" then
		height = height + 3 + row.tip:GetStringHeight()
	end
	height = height + 8
	row:SetHeight(height)
	row:Show()
	return height
end

local function stepLines(step)
	local main, extra = ns.StepText(step)
	local bits = {}
	if extra then
		bits[#bits + 1] = extra
	end
	local where = ns.WhereText(step.who)
	if where then
		bits[#bits + 1] = where
	end
	if step.where then
		bits[#bits + 1] = step.where
	elseif step.who and not where then
		bits[#bits + 1] = L.NO_LOCATION
	end
	local tip
	if step.tip then
		tip = step.tip .. (ns.Steps.Unconfirmed(step) and ("  " .. ns.ColorText("(" .. L.UNCONFIRMED .. ")", COLORS.missing)) or "")
	end
	return main, table.concat(bits, "  \124\124  "), tip
end

local function refreshHeader(guide, item)
	header.icon:SetTexture(item.icon or 134400)
	header.name:SetText(guide.name or ns.ItemName(guide.item))
	local way = guide.way
	local meta = { L.KIND_ONE[item.k] or "" }
	if guide.note and guide.note.kind and L.FUN_KINDS[guide.note.kind] then
		meta[#meta + 1] = L.FUN_KINDS[guide.note.kind]
	end
	meta[#meta + 1] = way and (L.WAYS[way.kind] or way.kind) or (ns.IsPromo(guide.item) and (promoWords(guide.item))) or L.NO_SOURCE
	header.meta:SetText(table.concat(meta, "  \124\124  "))

	local _, long, color, state = ns.Verdict(guide.item, guide.onlyFor)
	header.verdict:SetText(long)
	header.verdict:SetTextColor(color[1], color[2], color[3])
	header.dot:SetVertexColor(color[1], color[2], color[3])

	local lines = {}
	if state.limit and state.count then
		lines[#lines + 1] = L.PET_COUNT:format(state.count, state.limit)
	end
	if state.where and next(state.where) then
		local held = {}
		for who, n in pairs(state.where) do
			held[#held + 1] = who .. (n > 1 and (" (" .. n .. ")") or "")
		end
		table.sort(held)
		lines[#lines + 1] = L.HELD_BY:format(table.concat(held, ", "))
	end
	header.counts:SetText(table.concat(lines, "   "))

	local guiding, step = ns.GuideState()
	header.status:SetText(guiding == guide.item and L.GUIDING:format(step, #guide.steps) or "")
	header.guide:SetEnabled(#guide.steps > 0)

	-- the description wraps under the verdict and counts; the header grows to fit
	local about = ns.DescribeItem(item)
	local top = 82
	header.desc:ClearAllPoints()
	if #lines > 0 then
		header.desc:SetPoint("TOPLEFT", header.counts, "BOTTOMLEFT", 0, -6)
		top = top + header.counts:GetStringHeight() + 6
	else
		header.desc:SetPoint("TOPLEFT", header.dot, "BOTTOMLEFT", 0, -8)
	end
	header.desc:SetPoint("RIGHT", -12, 0)
	header.desc:SetText(about or "")
	header.desc:SetShown(about ~= nil)
	local height = 118
	if about then
		height = math.max(height, top + header.desc:GetStringHeight() + (header.status:GetText() ~= "" and 26 or 10))
	end
	header:SetHeight(height)
end

function ns.RefreshCollection()
	refreshList()
	ns.RefreshFooter()
	local id = ns.selectedItem
	local item = id and D.Item(id)
	local guide = item and ns.Steps.Build(id)
	header:SetShown(guide ~= nil)
	detailScroll:GetParent():SetShown(guide ~= nil)
	detailEmpty:SetShown(guide == nil)
	for _, r in ipairs(stepRows) do
		r:Hide()
		r.stepIndex = nil
	end
	for _, h in ipairs(headings) do
		h:Hide()
	end
	if not guide then
		return
	end
	refreshHeader(guide, item)

	local width = detailChild:GetWidth()
	local y, used, headingsUsed = -6, 0, 0
	local function heading(text)
		headingsUsed = headingsUsed + 1
		local fs = getHeading(headingsUsed)
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", 8, y)
		fs:SetText(text)
		fs:Show()
		y = y - 22
	end
	local function addRow(...)
		used = used + 1
		local row = stepRow(used)
		row.name:SetWidth(math.max(60, width - 84))
		row.text:SetWidth(math.max(60, width - 84))
		row.tip:SetWidth(math.max(60, width - 84))
		y = y - drawRow(row, y, ...)
		return row
	end

	local guiding, current = ns.GuideState()
	heading(L.HOW_TO:format(#guide.steps))
	if #guide.steps == 0 then
		addRow(guide.how or L.NO_STEPS, nil, nil, COLORS.locked)
	end
	local doneList = ns.Progress.Done(guide)
	for i, step in ipairs(guide.steps) do
		local main, text, tip = stepLines(step)
		local done = doneList[i]
		local color = done and COLORS.done or ((guiding == guide.item and current == i) and COLORS.current or COLORS.missing)
		if done then
			main = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " .. main
		end
		local row = addRow(main, text, tip, color, not done and step.who or nil, done, i)
		row.stepIndex = i
	end
	if guide.after then
		y = y - 6
		heading(L.AFTER)
		addRow(guide.after, nil, nil, COLORS.have)
	end
	local others = {}
	for _, way in ipairs(guide.ways or {}) do
		if way ~= guide.way and way.steps[1] then
			others[#others + 1] = way
		end
	end
	if #others > 0 then
		y = y - 6
		heading(L.OTHER_WAYS:format(#others))
		for _, way in ipairs(others) do
			local step = way.steps[#way.steps]
			local main, text = stepLines(step)
			local label = (L.WAYS[way.kind] or way.kind) .. (way.ok and "" or ("  " .. L.ONLY:format(ns.FACTION_NAMES[way.fac] or "?")))
			addRow(main, label .. (text ~= "" and ("  \124\124  " .. text) or ""), nil, way.ok and COLORS.current or COLORS.locked, step.who)
		end
	end
	detailChild:SetHeight(-y + 10)
end

function ns.BuildCollectionDetail(parent)
	header = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	header:SetPoint("TOPLEFT", 4, -2)
	header:SetPoint("TOPRIGHT", 0, -2)
	header:SetHeight(118)
	ns.ApplyPanelBackdrop(header, 0.4)

	-- its own frame: the skins strip textures sitting on a panel
	local front = CreateFrame("Frame", nil, header)
	front:SetAllPoints(header)
	front:SetFrameLevel(header:GetFrameLevel() + 2)

	header.icon = front:CreateTexture(nil, "ARTWORK")
	header.icon:SetSize(40, 40)
	header.icon:SetPoint("TOPLEFT", 12, -10)
	header.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	header.guide = ns.CreateButton(header, L.GUIDE_ME, 100, 22, function()
		if ns.selectedItem then
			ns.ShowGuide(ns.selectedItem)
		end
	end, L.GUIDE_ME_TIP)
	header.guide:SetPoint("TOPRIGHT", -10, -10)

	header.wowhead = ns.CreateButton(header, L.WOWHEAD, 100, 20, function()
		if ns.selectedItem then
			ns.ShowCopy(L.WOWHEAD_COPY, ns.WowheadURL(ns.selectedItem))
		end
	end, L.WOWHEAD_TIP)
	header.wowhead:SetPoint("TOP", header.guide, "BOTTOM", 0, -2)

	header.name = Skin.Text(header, "ARTWORK", "GameFontNormalLarge")
	header.name:SetPoint("TOPLEFT", header.icon, "TOPRIGHT", 10, -2)
	header.name:SetPoint("RIGHT", header.guide, "LEFT", -8, 0)
	header.name:SetJustifyH("LEFT")
	header.name:SetWordWrap(false)
	Skin.Heading(header.name)

	header.meta = Skin.Text(header, "ARTWORK", "GameFontDisableSmall")
	header.meta:SetPoint("TOPLEFT", header.name, "BOTTOMLEFT", 0, -4)
	header.meta:SetPoint("RIGHT", header.wowhead, "LEFT", -8, 0)
	header.meta:SetJustifyH("LEFT")
	header.meta:SetWordWrap(false)

	header.dot = front:CreateTexture(nil, "OVERLAY")
	header.dot:SetSize(14, 14)
	header.dot:SetTexture(CIRCLE)
	header.dot:SetPoint("TOPLEFT", header.icon, "BOTTOMLEFT", 0, -10)

	header.verdict = Skin.Text(header, "ARTWORK", "GameFontNormalLarge")
	header.verdict:SetPoint("LEFT", header.dot, "RIGHT", 8, 0)
	header.verdict:SetPoint("RIGHT", -12, 0)
	header.verdict:SetJustifyH("LEFT")
	header.verdict:SetWordWrap(false)

	header.counts = Skin.Text(header, "ARTWORK", "GameFontHighlightSmall")
	header.counts:SetPoint("TOPLEFT", header.dot, "BOTTOMLEFT", 0, -8)
	header.counts:SetPoint("RIGHT", -12, 0)
	header.counts:SetJustifyH("LEFT")
	header.counts:SetTextColor(0.8, 0.8, 0.8)

	header.desc = Skin.Text(header, "ARTWORK", "GameFontHighlightSmall")
	header.desc:SetJustifyH("LEFT")
	header.desc:SetWordWrap(true)

	header.status = Skin.Text(header, "ARTWORK", "GameFontHighlightSmall")
	header.status:SetPoint("BOTTOMRIGHT", -12, 8)
	header.status:SetJustifyH("RIGHT")
	header.status:SetTextColor(COLORS.current[1], COLORS.current[2], COLORS.current[3])

	local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	box:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
	box:SetPoint("BOTTOMRIGHT", 0, 0)
	ns.ApplyPanelBackdrop(box, 0.4)

	detailScroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
	detailScroll:SetPoint("TOPLEFT", 4, -4)
	detailScroll:SetPoint("BOTTOMRIGHT", -26, 4)
	ns.SetGentleScroll(detailScroll)
	Skin.ScrollBar(detailScroll)
	detailChild = CreateFrame("Frame", nil, detailScroll)
	detailChild:SetSize(1, 1)
	detailScroll:SetScrollChild(detailChild)
	detailScroll:SetScript("OnSizeChanged", function(_, width)
		detailChild:SetWidth(width)
		ns.RefreshAll()
	end)

	detailEmpty = ns.CreateLabel(parent, L.PICK_ONE, "GameFontDisable")
	detailEmpty:SetPoint("CENTER")
	detailEmpty:Hide()
end

function ns.SelectItem(id)
	ns.selectedItem = id
	ns.RefreshAll()
end

function ns.CollectionFooter()
	if totalCount == 0 then
		return ""
	end
	return L.FOOTER:format(haveCount, totalCount, shownCount)
end

function ns.MissingCounts()
	local missing, total = 0, 0
	for _, id in ipairs(D.Collectibles()) do
		local state = ns.Ownership.State(id)
		if counts(id, state) then
			total = total + 1
			if state.have == false then
				missing = missing + 1
			end
		end
	end
	return missing, total
end

function ns.ForgetEntries()
	entries = nil
end

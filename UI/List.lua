-- Main window: every collectible, with search and one-click filters.
local _, ns = ...
local Skin, L, D = ns.Skin, ns.L, ns.Data

local ROW_HEIGHT = 34
local WIDTH, HEIGHT = 440, 560
local KIND_ORDER = { "all", "mount", "pet", "toy", "fun" }
local HAVE_ORDER = { "missing", "have", "all" }
local GREEN, ORANGE, GREY = { 0.35, 0.9, 0.45 }, { 1, 0.6, 0.2 }, { 0.6, 0.6, 0.6 }

local frame, scroll, child, countText, clearButton, emptyText, search
local rows, kindTabs, haveTabs = {}, {}, {}
local filter = { text = "", kind = "all", have = "missing" }
local entries, entriesFaction

local function summarize(id)
	local item = D.Item(id)
	local guide = ns.Steps.Build(id)
	local way = guide and guide.way
	local line
	if way then
		line = L.WAYS[way.kind] or way.kind
		local first = way.steps[1]
		local where = first and first.who and first.who.map
		if where then
			line = L.IN_ZONE:format(line, ns.MapName(where))
		end
	else
		line = L.NO_SOURCE
	end
	return {
		id = id,
		name = item.n,
		icon = item.icon,
		kind = item.k,
		line = (L.KIND_ONE[item.k] or "") .. "  |  " .. line,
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
			e.search = (e.name .. " " .. e.line):lower()
			entries[#entries + 1] = e
		else
			ns.Debug.Log("list", tostring(id) .. ": " .. tostring(e))
		end
	end
	return entries
end

local function stateText(e, state)
	if e.onlyFor and not state.have then
		return L.ONLY:format(ns.FACTION_NAMES[e.onlyFor] or e.onlyFor), GREY
	end
	if state.have == nil then
		return L.UNKNOWN, GREY
	end
	if state.have then
		if state.usable == false then
			return L.CANT_RIDE, ORANGE
		end
		if e.kind == "fun" and state.count and state.count > 1 then
			return L.HAVE_COUNT:format(state.count), GREEN
		end
		return L.HAVE, GREEN
	end
	return L.MISSING, ORANGE
end

local function createRow(i)
	local row = CreateFrame("Button", nil, child)
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
	row:SetPoint("RIGHT", child, "RIGHT", 0, 0)

	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	Skin.Hover(hover, 0.08)

	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(26, 26)
	row.icon:SetPoint("LEFT", 6, 0)

	row.state = Skin.Text(row, "ARTWORK", "GameFontHighlightSmall")
	row.state:SetPoint("RIGHT", -8, 0)
	row.state:SetJustifyH("RIGHT")

	row.check = row:CreateTexture(nil, "ARTWORK")
	row.check:SetSize(14, 14)
	row.check:SetPoint("RIGHT", row.state, "LEFT", -3, 0)
	row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")

	row.name = Skin.Text(row, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 0)
	row.name:SetPoint("RIGHT", row.check, "LEFT", -6, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)

	row.line = Skin.Text(row, "ARTWORK", "GameFontDisableSmall")
	row.line:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, 0)
	row.line:SetPoint("RIGHT", row.check, "LEFT", -6, 0)
	row.line:SetJustifyH("LEFT")
	row.line:SetWordWrap(false)

	row:SetScript("OnClick", function(self)
		if self.entry then
			ns.ShowGuide(self.entry.id)
		end
	end)
	rows[i] = row
	return row
end

local function matches(e, state, words)
	if filter.kind ~= "all" and e.kind ~= filter.kind then
		return false
	end
	if filter.have == "missing" and state.have then
		return false
	end
	if filter.have == "have" and not state.have then
		return false
	end
	for _, w in ipairs(words) do
		if not e.search:find(w, 1, true) then
			return false
		end
	end
	return true
end

local function selectTabs(tabs, order, value)
	for i, key in ipairs(order) do
		local tab = tabs[i]
		Skin.SetTabSelected(tab, key == value)
		if not Skin.IsActive() then
			if key == value then
				tab:LockHighlight()
			else
				tab:UnlockHighlight()
			end
		end
	end
end

function ns.RefreshList()
	if not (frame and frame:IsShown()) then
		return
	end
	local words = {}
	for w in filter.text:lower():gmatch("%S+") do
		words[#words + 1] = w
	end
	local all = buildEntries()
	local shown = 0
	for _, e in ipairs(all) do
		local state = ns.Ownership.State(e.id)
		if matches(e, state, words) then
			shown = shown + 1
			local row = rows[shown] or createRow(shown)
			row.entry = e
			row.icon:SetTexture(e.icon or 134400)
			row.name:SetText(e.name)
			row.line:SetText(e.line)
			local text, color = stateText(e, state)
			row.state:SetText(text)
			row.state:SetTextColor(color[1], color[2], color[3])
			row.check:SetShown(state.have == true and state.usable ~= false)
			row:Show()
		end
	end
	for i = shown + 1, #rows do
		rows[i]:Hide()
		rows[i].entry = nil
	end
	child:SetHeight(math.max(1, shown * ROW_HEIGHT))
	local filtered = filter.text ~= "" or filter.kind ~= "all" or filter.have ~= "all"
	countText:SetText(L.COUNT:format(shown, #all))
	clearButton:SetShown(filtered)
	emptyText:SetShown(shown == 0)
	emptyText:SetText(filter.text == "" and filter.have == "missing" and filter.kind == "all" and L.EMPTY_ALL_HAVE or L.EMPTY_FILTERED)
	selectTabs(kindTabs, KIND_ORDER, filter.kind)
	selectTabs(haveTabs, HAVE_ORDER, filter.have)
end

local function tabRow(parent, order, labels, anchor, y, onPick)
	local tabs, prev = {}, nil
	for i, key in ipairs(order) do
		local tab = ns.CreateButton(parent, labels[key], 60, 22, function() onPick(key) end, nil, "ButtonTab")
		local fs = tab:GetFontString()
		tab:SetWidth(math.max(54, (fs and tonumber(fs:GetStringWidth()) or 50) + 20))
		if prev then
			tab:SetPoint("LEFT", prev, "RIGHT", 1, 0)
		else
			tab:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
		end
		prev = tab
		tabs[i] = tab
	end
	return tabs
end

local function build()
	frame = ns.CreatePopupFrame(ns.name .. "MainWindow", WIDTH, HEIGHT, L.TITLE, "main")

	search = ns.CreateSearchBox(frame, L.SEARCH, function(text)
		filter.text = text
		ns.RefreshList()
	end)
	search:SetPoint("TOPLEFT", 18, -48)
	search:SetPoint("RIGHT", -18, 0)
	search:SetHeight(22)

	local kindLabels = { all = L.KIND_ALL }
	for k, v in pairs(L.KINDS) do
		kindLabels[k] = v
	end
	kindTabs = tabRow(frame, KIND_ORDER, kindLabels, search, -8, function(key)
		filter.kind = key
		ns.RefreshList()
	end)
	haveTabs = tabRow(frame, HAVE_ORDER, { missing = L.STATE_MISSING, have = L.STATE_HAVE, all = L.STATE_ALL }, kindTabs[1], -4, function(key)
		filter.have = key
		ns.RefreshList()
	end)

	countText = ns.CreateLabel(frame, "", "GameFontHighlightSmall")
	countText:SetPoint("LEFT", haveTabs[#haveTabs], "RIGHT", 12, 0)

	clearButton = CreateFrame("Button", nil, frame)
	clearButton:SetSize(90, 18)
	clearButton:SetPoint("LEFT", countText, "RIGHT", 10, 0)
	local clearText = ns.CreateLabel(clearButton, "|cff66bbff" .. L.CLEAR .. "|r", "GameFontHighlightSmall")
	clearText:SetPoint("LEFT")
	clearButton:SetWidth(clearText:GetStringWidth() + 4)
	clearButton:SetScript("OnClick", function()
		filter.kind, filter.have = "all", "all"
		search:SetText("")
		ns.RefreshList()
	end)

	local box = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	box:SetPoint("TOPLEFT", haveTabs[1], "BOTTOMLEFT", 0, -8)
	box:SetPoint("BOTTOMRIGHT", -16, 30)
	ns.ApplyPanelBackdrop(box, 0.9)

	scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)
	ns.SetGentleScroll(scroll)
	Skin.ScrollBar(scroll)
	child = CreateFrame("Frame", nil, scroll)
	child:SetSize(WIDTH - 60, 1)
	scroll:SetScrollChild(child)
	scroll:SetScript("OnSizeChanged", function(_, width) child:SetWidth(width) end)

	emptyText = ns.CreateLabel(box, "", "GameFontDisable")
	emptyText:SetPoint("TOPLEFT", 16, -16)
	emptyText:SetPoint("RIGHT", -16, 0)
	emptyText:SetJustifyH("CENTER")

	local origin = ns.CreateLabel(frame, L.ORIGIN:format(D.Version() or "?"), "GameFontDisableSmall")
	origin:SetPoint("BOTTOMLEFT", 20, 12)

	frame:SetScript("OnShow", ns.RefreshList)
end

function ns.ToggleMainWindow()
	if not frame then
		build()
	end
	frame:SetShown(not frame:IsShown())
end

function ns.ShowMainWindow()
	if not frame then
		build()
	end
	frame:Show()
end

function ns.MissingCounts()
	local missing, total = 0, 0
	for _, id in ipairs(D.Collectibles()) do
		total = total + 1
		if ns.Ownership.State(id).have == false then
			missing = missing + 1
		end
	end
	return missing, total
end

-- Headless checks for the data and step builder. Lua 5.1.
-- usage (from the addon folder): lua5.1 Tools/harness.lua
local ROOT = (arg[0]:match("^(.*)/Tools/") or ".") .. "/"
local FILES = { "Core/Namespace.lua", "Data/Sources.lua", "Data/Notes.lua", "Source/Data.lua", "Core/Text.lua", "Guide/Steps.lua" }

local faction = "Horde"
function UnitFactionGroup()
	return faction
end

local ns = {}
for _, f in ipairs(FILES) do
	local chunk, err = loadfile(ROOT .. f)
	if not chunk then
		print("FAIL: " .. f .. " can't be read. Look near the line number for a missing comma, quote or bracket:")
		print("  " .. tostring(err):gsub("^.-([%w_]+/[%w_]+%.lua:)", "%1"))
		os.exit(1)
	end
	chunk("WorthCollecting", ns)
end

local failures, checks = 0, 0
local function check(cond, what)
	checks = checks + 1
	if not cond then
		failures = failures + 1
		print("FAIL: " .. what)
	end
end

local function find(steps, pred)
	for i, s in ipairs(steps) do
		if pred(s) then
			return s, i
		end
	end
end

local function show(guide)
	print(("%s (%s)%s"):format(guide.name, guide.kind or "?", guide.onlyFor and (" only " .. guide.onlyFor) or ""))
	for i, s in ipairs(guide.steps) do
		local who = s.who and s.who.name or ""
		local where = s.who and s.who.map and (" @" .. s.who.map .. " x" .. #(s.who.spots or {}) / 2) or ""
		print(("  %d. %s %s%s%s%s%s"):format(i, s.type, s.quest or s.item or s.action or "", who ~= "" and (" " .. who) or "", where,
			s.find and " [Find]" or "", s.tip and (ns.Steps.Unconfirmed(s) and " (tip, unconfirmed)" or " (tip)") or ""))
	end
end

local VERBOSE = os.getenv("VERBOSE")
local function build(id, fac)
	faction = fac
	local g = ns.Steps.Build(id)
	if VERBOSE then
		show(g)
	end
	return g
end

-- Excitable Slime, Horde
local g = build(275682, "Horde")
check(g and not g.onlyFor, "slime: Horde can get it")
local buy, iBuy = find(g.steps, function(s) return s.type == "buy" and s.item == 278265 end)
check(buy and buy.who and buy.who.id == 4612 and buy.who.map == 1458, "slime: buy sludge from Boyle in Undercity")
check(buy and buy.find == "Boyle", "slime: Boyle has a Find button")
local seek, iFind = find(g.steps, function(s) return s.type == "find" end)
check(seek and seek.who.id == 269452 and seek.who.map == 1458, "slime: find the canal slime 269452 in Undercity")
check(seek and seek.who.spots and #seek.who.spots == 12, "slime: 6 canal spots")
check(seek and not seek.who.pet, "slime: not the companion creature")
local dance, iDance = find(g.steps, function(s) return s.type == "action" end)
check(dance and dance.action == "dance" and dance.who.name == "Excitable Slime" and dance.find == "Excitable Slime", "slime: dance action has a Find")
local q, iQuest = find(g.steps, function(s) return s.type == "quest" end)
check(q and q.quest == 97583 and q.hidden and q.repeatable, "slime: WRIGGLE. 97583, hidden and repeatable")
check(iBuy and iFind and iDance and iQuest and iBuy < iFind and iFind < iDance and iDance < iQuest, "slime: buy, find, dance, quest in order")
check(#g.steps == 4, "slime: exactly 4 steps, got " .. #g.steps)
check(ns.Steps.Unconfirmed(g.steps[1]), "slime: tips show as not yet confirmed")
for _, s in ipairs(g.steps) do
	check(not (s.who and s.who.map == 1411), "slime: no Durotar spots")
end

-- Excitable Slime, Alliance
g = build(275682, "Alliance")
check(g.onlyFor == "H", "slime: Alliance sees Horde only")

-- Night Watchman's Torch
g = build(280612, "Alliance")
seek = find(g.steps, function(s) return s.type == "find" end)
check(seek and seek.who.id == 271866 and seek.who.map == 1431, "torch: find the dead guard in Duskwood")
check(seek and seek.who.spots and #seek.who.spots == 18, "torch: 9 guard spots")
q, iQuest = find(g.steps, function(s) return s.type == "quest" end)
check(q and q.quest == 99267 and iQuest == 2, "torch: Alliance quest 99267 after the find step")
check(g.kind == "key", "torch: kind key")
g = build(280612, "Horde")
q = find(g.steps, function(s) return s.type == "quest" end)
check(q and q.quest == 98372, "torch: Horde gets 98372")

-- Cozy Sleeping Bag
local CHAIN = { Horde = { 79007, 79192, 79980, 79974, 79975, 79976 }, Alliance = { 79008, 79192, 79980, 79974, 79975, 79976 } }
local START_MAP = { Horde = 1413, Alliance = 1436 }
for fac, chain in pairs(CHAIN) do
	g = build(211527, fac)
	local got = {}
	for _, s in ipairs(g.steps) do
		if s.type == "quest" then
			got[#got + 1] = s.quest
		end
	end
	check(table.concat(got, ",") == table.concat(chain, ","), "bag: " .. fac .. " chain " .. table.concat(got, ","))
	check(g.steps[1].who and g.steps[1].who.map == START_MAP[fac], "bag: " .. fac .. " starts on map " .. START_MAP[fac])
	check(g.steps[#g.steps].tip ~= nil, "bag: curated tip on the last quest")
	local vendor = find(g.ways, function(w) return w.kind == "vendor" end)
	check(vendor and vendor.steps[1].who.id == 214954 and vendor.steps[1].who.map == 1434, "bag: Rix Xizzix sells it in STV")
end

-- vendors with spots beat spotless ones
g = build(2411, "Horde")
check(g.onlyFor == "A", "Black Stallion: Horde sees Alliance only")
check(g.steps[1].who and g.steps[1].who.map ~= nil, "Black Stallion: a vendor with spots")
g = build(2411, "Alliance")
check(not g.onlyFor and g.steps[1].who.map ~= nil, "Black Stallion: Alliance buys it from a placed vendor")

-- every collectible builds without error
local built = 0
for _, id in ipairs(ns.Data.Collectibles()) do
	for _, fac in ipairs({ "Alliance", "Horde" }) do
		faction = fac
		local ok, err = pcall(ns.Steps.Build, id)
		check(ok, "build " .. id .. " " .. fac .. ": " .. tostring(err))
		built = built + 1
	end
end

-- Jubling: the bartender is inside Blackrock Depths, the note says where in it
for _, fac in ipairs({ "H", "A" }) do
	local j = ns.Steps.Build(19450, fac)
	local w = j and j.steps[1].who
	check(j and #j.steps == 2 and j.steps[1].type == "buy" and w and w.name == "Plugger Spazzring" and w.inst == 230
		and (w.map == 1427 or w.map == 1428) and w.entrances and w.entrances[1427] and w.entrances[1428] and j.steps[1].where,
		"jubling " .. fac .. ": buy from Plugger inside Blackrock Depths, both entrances, curated where")
	check(j.steps[2].type == "quest" and j.steps[2].quest == 7946 and j.steps[2].who.name == "Morja", "jubling " .. fac .. ": quest from Morja")
end
-- made by a spell: crafted with a recipe, or combined from another item
local sq = ns.Steps.Build(4401, "H")
local last, learn = sq.steps[#sq.steps], sq.steps[#sq.steps - 1]
check(sq.way.kind == "craft" and last.type == "craft" and last.skill == 202 and last.rank == 75 and #last.reag == 4,
	"squirrel: crafted with Engineering 75, 4 reagents")
check(learn.type == "use" and learn.item == 4408 and learn.learn == 3928, "squirrel: learn from the schematic first")
local main, extra = ns.StepText(last)
check(main == "Make Mechanical Squirrel Box with Engineering (skill 75)" and extra and extra:find("^Needs 2 "), "squirrel: craft step text: " .. tostring(main))
local al = ns.Steps.Build(279471, "H")
local use = al.steps[#al.steps]
check(al.way.kind == "combine" and use.type == "use" and use.item == 279450 and use.count == 6 and use.makes == 279471,
	"alcaz: use 6 of item 279450 to make it")
check(ns.StepText(use):find("once you have 6", 1, true), "alcaz: says how many")
-- at and go: a note's own coordinates
ns.Notes[900001] = { steps = {
	{ find = "Excitable Slime", map = 1431, at = { 41.2, 65.8 } },
	{ go = "Ruins of Ban'aethal", map = 1431, at = { 62.1, 30.4, 63, 31 } },
	{ use = 280612 },
} }
ns.Sources.items[900001] = { n = "Test", k = "fun" }
local tg = ns.Steps.Build(900001)
check(tg.steps[1].who.map == 1431 and tg.steps[1].who.spots[1] == 412 and tg.steps[1].who.spots[2] == 658, "at: a find step uses the note's coordinates, 0-1000")
check(tg.steps[2].type == "go" and tg.steps[2].who.kind == "place" and #tg.steps[2].who.spots == 4, "go: a labelled place with its spots")
check(ns.StepText(tg.steps[2]) == "Go to Ruins of Ban'aethal", "go: step text: " .. tostring(ns.StepText(tg.steps[2])))
check(ns.WhereText(tg.steps[1].who):find("41.2", 1, true), "at: where text shows the coordinates: " .. tostring(ns.WhereText(tg.steps[1].who)))
local slime = ns.Steps.Build(275682)
check(slime.steps[2].who.map ~= 1431 or slime.steps[2].who.spots[1] ~= 412, "at doesn't leak into another guide's NPC")
ns.Notes[900001], ns.Sources.items[900001] = nil, nil
-- curated notes use only fields the addon reads
local STEP_FIELDS = { buy = 1, quest = 1, find = 1, map = 1, action = 1, target = 1, use = 1, wait = 1, go = 1, at = 1, tip = 1, verified = 1, done = 1, where = 1 }
local DONE_FIELDS = { quest = 1, item = 1, count = 1, aura = 1, known = 1, target = 1, heard = 1, from = 1, manual = 1 }
local NOTE_FIELDS = { steps = 1, after = 1, sources = 1, kind = 1, source = 1, verified = 1, how = 1 }
for itemId, note in pairs(ns.Notes) do
	for k in pairs(note) do
		check(NOTE_FIELDS[k], ("note %d: unknown field %s"):format(itemId, tostring(k)))
	end
	check(ns.Sources.items[itemId] and ns.Sources.items[itemId].k, ("note %d: not a collectible Worth Collecting knows yet. Say so in the pull request and it gets added"):format(itemId))
	check(note.source == nil or note.source == "promo" or note.source == "shop", ("note %d: source is \"promo\", \"shop\" or nothing"):format(itemId))
	for i, c in ipairs(note.steps or {}) do
		for k in pairs(c) do
			check(STEP_FIELDS[k], ("note %d step %d: unknown field %s"):format(itemId, i, tostring(k)))
		end
		local where = ("note %d step %d: "):format(itemId, i)
		if c.at ~= nil then
			local ok = type(c.at) == "table" and #c.at >= 2 and #c.at % 2 == 0
			for _, v in ipairs(type(c.at) == "table" and c.at or {}) do
				ok = ok and type(v) == "number" and v >= 0 and v <= 100
			end
			check(ok, where .. "at needs pairs of numbers from 0 to 100, like at = { 41.2, 65.8 }")
			check(type(c.map) == "number", where .. "at needs a map = number too")
			check(not (c.use or c.wait), where .. "use and wait steps can't have at: put a go step before it")
		end
		if c.go then
			check(c.at and c.map, where .. "a go step needs map and at")
		end
		for k in pairs(c.done or {}) do
			check(DONE_FIELDS[k], ("note %d step %d: unknown done field %s"):format(itemId, i, tostring(k)))
		end
	end
end
print(("%d checks, %d failed (%d guides built)"):format(checks, failures, built))
os.exit(failures == 0 and 0 or 1)

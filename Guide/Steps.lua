-- Builds a guide for an item: steps from the data, curated notes merged on top.
local _, ns = ...
local D = ns.Data
local G = {}
ns.Steps = G

local MAX_DEPTH = 4
local MAX_OTHERS = 4

local function placeOf(entry, preferMap)
	if not entry or not entry.at then
		return nil
	end
	if preferMap and entry.at[preferMap] then
		return preferMap, entry.at[preferMap]
	end
	local best, bestN
	for map, xy in pairs(entry.at) do
		if not bestN or #xy > bestN or (#xy == bestN and map < best) then
			best, bestN = map, #xy
		end
	end
	return best, best and entry.at[best]
end

local function target(kind, id, preferMap)
	local e
	if kind == "npc" then
		e = D.Npc(id)
	else
		e = D.Object(id)
	end
	local t = { kind = kind, id = id, name = e and e.n or ("#" .. id) }
	if e then
		t.map, t.spots = placeOf(e, preferMap)
		t.fac, t.pet = e.fac, e.pet
		-- inside a dungeon: its entrances stand in for spots
		local inst = not t.map and e.inst and D.Instance(e.inst)
		if inst then
			t.inst, t.entrances = e.inst, inst.at
			t.map, t.spots = placeOf(inst, preferMap)
		end
	end
	return t
end

local function refTarget(ref)
	local kind, id = D.Ref(ref)
	return target(kind, id)
end

local function firstFitting(refs, faction, nearMap)
	if nearMap then
		for _, ref in ipairs(refs) do
			local _, _, e = D.Ref(ref)
			if e and e.at and e.at[nearMap] then
				return ref
			end
		end
	end
	for _, ref in ipairs(refs) do
		local kind, _, e = D.Ref(ref)
		if kind == "object" or (e and D.FitsFaction(e.fac, faction)) then
			return ref
		end
	end
	return refs[1]
end

local waysFor

-- somewhere to go: a step with a place, or one that needs none (crafting, using an item)
local function reachable(way)
	for _, s in ipairs(way.steps) do
		if s.who and not s.who.map then
			return false
		end
	end
	return true
end

-- the first way you can do and get to, else the first you can do, else the first
local function bestWay(ways)
	local fallback
	for _, way in ipairs(ways) do
		if way.ok and reachable(way) then
			return way
		end
		fallback = fallback or (way.ok and way)
	end
	return fallback
end

local function primarySteps(itemId, faction, depth, seen)
	local ways = waysFor(itemId, faction, depth, seen)
	local way = bestWay(ways) or ways[1]
	return way and way.steps or {}
end

local function addQuest(qid, faction, steps, seen, depth)
	if seen[qid] then
		return
	end
	seen[qid] = true
	local q = D.Quest(qid)
	if not q then
		return
	end
	if q.preAll then
		for _, p in ipairs(q.preAll) do
			addQuest(p, faction, steps, seen, depth)
		end
	end
	if q.pre then
		local done
		for _, p in ipairs(q.pre) do
			if seen[p] then
				done = true
			end
		end
		if not done then
			local pick
			for _, p in ipairs(q.pre) do
				local pq = D.Quest(p)
				if pq and D.FitsFaction(pq.fac, faction) then
					pick = p
					break
				end
			end
			addQuest(pick or q.pre[1], faction, steps, seen, depth)
		end
	end
	if q.needs and depth < MAX_DEPTH then
		for _, itemId in ipairs(q.needs) do
			for _, s in ipairs(primarySteps(itemId, faction, depth + 1, seen)) do
				steps[#steps + 1] = s
			end
		end
	end
	local step = { type = "quest", quest = qid, name = q.n, fac = q.fac, hidden = q.hidden, repeatable = q.repeatable }
	local last = steps[#steps]
	local from = q.from and firstFitting(q.from, faction, last and last.who and last.who.map)
	if from then
		step.who = refTarget(from)
	end
	local to = q.to and firstFitting(q.to, faction, step.who and step.who.map)
	if to and to ~= from then
		step.to = refTarget(to)
	end
	steps[#steps + 1] = step
end

local function byChance(list)
	local copy = {}
	for i, pair in ipairs(list) do
		copy[i] = pair
	end
	table.sort(copy, function(a, b)
		return a[2] > b[2]
	end)
	return copy
end

local function sourceStep(type_, kind, list, itemId)
	list = byChance(list)
	local step = { type = type_, item = itemId, others = {} }
	for _, pair in ipairs(list) do
		local t = target(kind, pair[1])
		if not t.pet then
			if not step.who then
				step.who, step.chance = t, pair[2]
			elseif #step.others < MAX_OTHERS then
				t.chance = pair[2]
				step.others[#step.others + 1] = t
			end
		end
	end
	return step.who and step
end

function waysFor(itemId, faction, depth, seen)
	depth = depth or 0
	seen = seen or {}
	local item = D.Item(itemId)
	local ways = {}
	if not item then
		return ways
	end
	for _, qid in ipairs(item.rew or {}) do
		local q = D.Quest(qid)
		if q then
			local steps, own = {}, {}
			for k in pairs(seen) do
				own[k] = true
			end
			addQuest(qid, faction, steps, own, depth)
			ways[#ways + 1] = { kind = "quest", quest = qid, ok = D.FitsFaction(q.fac, faction), fac = q.fac, steps = steps }
		end
	end
	if item.vend then
		-- outside beats inside a dungeon, a place on the map beats fitting the faction with none
		local who, whoRank
		for _, npcId in ipairs(item.vend) do
			local t = target("npc", npcId)
			local fits = D.FitsFaction(t.fac, faction)
			local rank = (t.map and not t.inst and fits and 1) or (t.map and fits and 2) or (t.map and not t.inst and 3)
				or (t.map and 4) or (fits and 5) or 6
			if not whoRank or rank < whoRank then
				who, whoRank = t, rank
			end
		end
		local fitting = D.FitsFaction(who.fac, faction) and who or nil
		ways[#ways + 1] = {
			kind = "vendor",
			ok = fitting ~= nil,
			fac = who.fac,
			steps = { { type = "buy", item = itemId, who = who, cost = item.cost } },
		}
	end
	if item.drop then
		local step = sourceStep("kill", "npc", item.drop, itemId)
		if step then
			ways[#ways + 1] = { kind = "drop", ok = true, steps = { step } }
		end
	end
	if item.odrop then
		local step = sourceStep("loot", "object", item.odrop, itemId)
		if step then
			ways[#ways + 1] = { kind = "object", ok = true, steps = { step } }
		end
	end
	local m = item.made
	if m and depth < MAX_DEPTH then
		local steps = {}
		if m.from then
			for _, s in ipairs(primarySteps(m.from, faction, depth + 1, seen)) do
				steps[#steps + 1] = s
			end
			steps[#steps + 1] = { type = "use", item = m.from, count = m.count, makes = itemId }
			ways[#ways + 1] = { kind = "combine", ok = true, steps = steps }
		else
			if m.recipe then
				for _, s in ipairs(primarySteps(m.recipe[1], faction, depth + 1, seen)) do
					steps[#steps + 1] = s
				end
				steps[#steps + 1] = { type = "use", item = m.recipe[1], learn = m.spell }
			elseif m.trainers then
				local who
				for _, npcId in ipairs(m.trainers) do
					local t = target("npc", npcId)
					if not who or (t.map and D.FitsFaction(t.fac, faction) and not (who.map and D.FitsFaction(who.fac, faction))) then
						who = t
					end
				end
				steps[#steps + 1] = { type = "learn", spell = m.spell, name = item.n, who = who }
			end
			steps[#steps + 1] = { type = "craft", item = itemId, skill = m.skill, rank = m.rank, reag = m.reag }
			ways[#ways + 1] = { kind = "craft", ok = true, steps = steps }
		end
	end
	if item.idrop and depth < MAX_DEPTH then
		local best = byChance(item.idrop)[1]
		local container = best[1]
		local steps = {}
		for _, s in ipairs(primarySteps(container, faction, depth + 1, seen)) do
			steps[#steps + 1] = s
		end
		steps[#steps + 1] = { type = "open", item = container, chance = best[2] }
		ways[#ways + 1] = { kind = "container", ok = true, steps = steps }
	end
	return ways
end

G.Ways = waysFor

local function relatedNpcs(steps)
	local ids = {}
	for _, s in ipairs(steps) do
		for _, t in ipairs({ s.who, s.to }) do
			if t and t.kind == "npc" then
				ids[#ids + 1] = t.id
			end
		end
		for _, t in ipairs(s.others or {}) do
			if t.kind == "npc" then
				ids[#ids + 1] = t.id
			end
		end
	end
	return ids
end

local function curatedStep(c, data, faction)
	local step, match
	if c.buy then
		for i, s in ipairs(data) do
			if s.type == "buy" and s.item == c.buy then
				step, match = s, i
				break
			end
		end
		step = step or (primarySteps(c.buy, faction, MAX_DEPTH, {})[1]) or { type = "buy", item = c.buy }
	elseif c.quest then
		for i, s in ipairs(data) do
			if s.type == "quest" and s.quest == c.quest then
				step, match = s, i
				break
			end
		end
		if not step then
			local steps = {}
			addQuest(c.quest, faction, steps, {}, MAX_DEPTH)
			step = steps[#steps] or { type = "quest", quest = c.quest }
		end
	elseif c.find then
		local id = D.NpcByName(c.find, relatedNpcs(data))
		step = { type = "find", who = id and target("npc", id, c.map) or { kind = "npc", name = c.find } }
		if c.map and step.who.map ~= c.map then
			step.who.map, step.who.spots = c.map, nil
		end
	elseif c.action then
		local id = D.NpcByName(c.target, relatedNpcs(data))
		step = { type = "action", action = c.action, who = id and target("npc", id, c.map) or { kind = "npc", name = c.target } }
	elseif c.use then
		step = { type = "use", item = c.use }
	elseif c.go then
		step = { type = "go", who = { kind = "place", name = c.go } }
	else
		step = { type = "wait", text = c.wait }
	end
	local copy = {}
	for k, v in pairs(step) do
		copy[k] = v
	end
	copy.tip, copy.verified, copy.curated, copy.done, copy.where = c.tip, c.verified, true, c.done, c.where
	-- a note's at = { x, y, ... } (0-100, on c.map) replaces the data's spots
	if c.at and c.map and copy.who then
		local who = {}
		for k, v in pairs(copy.who) do
			who[k] = v
		end
		who.map, who.spots, who.inst, who.entrances = c.map, {}, nil, nil
		for i, v in ipairs(c.at) do
			who.spots[i] = math.floor(v * 10 + 0.5)
		end
		copy.who = who
	end
	return copy, match
end

-- unmatched data steps go before the next matched one, or at the end
local function merge(data, curated, faction)
	local out, placeAt = {}, {}
	for _, c in ipairs(curated) do
		local step, match = curatedStep(c, data, faction)
		out[#out + 1] = step
		if match then
			placeAt[match] = #out
		end
	end
	local before, group = {}, {}
	for i, s in ipairs(data) do
		if placeAt[i] then
			before[placeAt[i]] = group
			group = {}
		else
			group[#group + 1] = s
		end
	end
	local final = {}
	for i, s in ipairs(out) do
		for _, g in ipairs(before[i] or {}) do
			final[#final + 1] = g
		end
		final[#final + 1] = s
	end
	for _, g in ipairs(group) do
		final[#final + 1] = g
	end
	return final
end

local function finish(steps)
	for _, s in ipairs(steps) do
		local who = s.who
		if who and who.kind == "npc" and who.name and not who.pet then
			s.find = who.name
		end
	end
	return steps
end

function G.Build(itemId, faction)
	faction = faction or ns.PlayerFaction()
	local item = D.Item(itemId)
	if not item then
		return nil
	end
	local note = ns.Notes and ns.Notes[itemId]
	local guide = { item = itemId, name = item.n, kind = note and note.kind or item.k, note = note }
	local ways = waysFor(itemId, faction)
	guide.ways = ways
	-- a promotion's data ways (CE "Welcome!" quests) stay listed but aren't the guide
	local promo = note and (note.source == "promo" or note.source == "shop") and not note.steps
	local way = not promo and bestWay(ways) or nil
	if not way and ways[1] and not promo then
		way = ways[1]
		guide.onlyFor = way.fac
	end
	guide.way = way
	local data = way and way.steps or {}
	guide.steps = finish(note and note.steps and merge(data, note.steps, faction) or data)
	guide.after = note and note.after
	guide.how = note and note.how
	return guide
end

function G.Unconfirmed(step)
	return step.tip ~= nil and not step.verified
end

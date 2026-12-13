-- The only reader of Data/Sources.lua.
local _, ns = ...
local S = ns.Sources
local D = {}
ns.Data = D

function D.Item(id)
	return S.items[id]
end

function D.Quest(id)
	return S.quests[id]
end

function D.Npc(id)
	return S.npcs[id]
end

function D.Object(id)
	return S.objects[id]
end

function D.MapName(id)
	return S.maps[id]
end

function D.Instance(id)
	return S.instances and S.instances[id]
end

function D.Version()
	return S.version
end

-- "c123" or "o45"
function D.Ref(ref)
	local id = tonumber(ref:sub(2))
	if ref:sub(1, 1) == "c" then
		return "npc", id, S.npcs[id]
	end
	return "object", id, S.objects[id]
end

function D.FitsFaction(fac, faction)
	return not fac or fac == "AH" or not faction or fac == faction
end

function D.NpcByName(name, among)
	if among then
		for _, id in ipairs(among) do
			local npc = S.npcs[id]
			if npc and npc.n == name and not npc.pet then
				return id, npc
			end
		end
	end
	local bestId, best
	for id, npc in pairs(S.npcs) do
		if npc.n == name and not npc.pet and (not bestId or id < bestId) then
			bestId, best = id, npc
		end
	end
	return bestId, best
end

local list
function D.Collectibles()
	if not list then
		list = {}
		for id, item in pairs(S.items) do
			if item.k and item.n then
				list[#list + 1] = id
			end
		end
		table.sort(list, function(a, b)
			return S.items[a].n < S.items[b].n
		end)
	end
	return list
end

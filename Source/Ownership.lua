-- Do I have it: journals for mounts, pets and toys (account-wide); bags and bank for fun items, per character.
local _, ns = ...
local D = ns.Data
local O = {}
ns.Ownership = O

local function plain(v)
	if issecretvalue and issecretvalue(v) then
		return nil
	end
	return v
end

local mountBySpell

local function mountFor(item, itemId)
	if C_MountJournal and C_MountJournal.GetMountFromItem then
		local ok, id = pcall(C_MountJournal.GetMountFromItem, itemId)
		id = ok and plain(id)
		if id then
			return id
		end
	end
	if not mountBySpell then
		mountBySpell = {}
		if C_MountJournal and C_MountJournal.GetMountIDs then
			for _, id in ipairs(C_MountJournal.GetMountIDs() or {}) do
				local _, spell = C_MountJournal.GetMountInfoByID(id)
				spell = plain(spell)
				if spell then
					mountBySpell[spell] = id
				end
			end
		end
	end
	return item.teach and mountBySpell[item.teach]
end

-- { have = true|false|nil (unknown), usable = false when owned but not rideable here, count, where = { [name] = count } }
local function mountState(item, itemId)
	local id = mountFor(item, itemId)
	if not id then
		return { have = nil }
	end
	local _, _, _, _, usable, _, _, _, _, hidden, collected = C_MountJournal.GetMountInfoByID(id)
	collected, usable, hidden = plain(collected), plain(usable), plain(hidden)
	if collected == nil then
		return { have = nil }
	end
	local state = { have = collected, mount = id }
	if collected then
		state.usable = not hidden and usable ~= false
	end
	return state
end

local function petState(item, itemId)
	if not (C_PetJournal and C_PetJournal.GetNumCollectedInfo) then
		return { have = nil }
	end
	local species = item.sp
	if not species and C_PetJournal.GetPetInfoByItemID then
		local ok, _, _, _, _, _, _, _, _, _, _, _, s = pcall(C_PetJournal.GetPetInfoByItemID, itemId)
		species = ok and plain(s)
	end
	if not species then
		return { have = nil }
	end
	local count, limit = C_PetJournal.GetNumCollectedInfo(species)
	count = plain(count)
	if count == nil then
		return { have = nil }
	end
	return { have = count > 0, count = count, limit = plain(limit) }
end

local function toyState(_, itemId)
	if not PlayerHasToy then
		return { have = nil }
	end
	local have = plain(PlayerHasToy(itemId))
	return { have = have }
end

-- fun items: counts saved per character GUID, current character counted live
local function characters()
	ns.db.characters = ns.db.characters or {}
	return ns.db.characters
end

local function countHere(id)
	local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id, true) or (GetItemCount and GetItemCount(id, true)) or 0
	return plain(count) or 0
end

function O.RecordBags()
	local guid = UnitGUID and plain(UnitGUID("player"))
	if not guid or not ns.db then
		return
	end
	local me = characters()[guid] or {}
	characters()[guid] = me
	me.name = UnitName("player")
	me.realm = GetRealmName and GetRealmName()
	me.faction = ns.PlayerFaction()
	local _, class = UnitClass("player")
	me.class = class
	me.items = {}
	for _, id in ipairs(D.Collectibles()) do
		local item = D.Item(id)
		if item.k == "fun" then
			local n = countHere(id)
			if n > 0 then
				me.items[id] = n
			end
		end
	end
end

local function funState(_, itemId)
	local where, total = {}, 0
	local myGuid = UnitGUID and plain(UnitGUID("player"))
	for guid, char in pairs(ns.db and characters() or {}) do
		local n = guid == myGuid and countHere(itemId) or (char.items and char.items[itemId]) or 0
		if n > 0 then
			where[char.name or guid] = n
			total = total + n
		end
	end
	return { have = total > 0, count = total, where = where }
end

local STATE = { mount = mountState, pet = petState, toy = toyState, fun = funState }

function O.State(id)
	local item = D.Item(id)
	if not item or not item.k then
		return { have = nil }
	end
	local ok, state = pcall(STATE[item.k], item, id)
	if not ok then
		ns.Debug.Log("ownership", tostring(id) .. ": " .. tostring(state))
		return { have = nil }
	end
	return state
end

function O.Forget()
	mountBySpell = nil
end

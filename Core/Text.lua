-- All UI text in one place.
local _, ns = ...
local D = ns.Data

local L = {
	TITLE = "Worth Collecting",
	SEARCH = "Search names, sources, zones",
	SEARCH_TIP = "Matches names, sources and zones. A search looks through everything, had or not.",
	KIND_ALL = "All collectibles",
	KIND_TIP = "Which kind of collectible to list.",
	SOURCES_TITLE = "Show what you get by",
	SOURCES = { vendor = "Buying it", quest = "Quests", loot = "Drops and finds", craft = "Crafting or making it",
		none = "Source not known yet", promo = "Promotions and the Shop" },
	SOURCES_WITHOUT = { vendor = "Not bought", quest = "No quests", loot = "No drops or finds", craft = "Not crafted",
		none = "Source known", promo = "No promotions or Shop" },
	SOURCES_ALL = "All sources",
	SOURCES_SOME = "%d of %d sources",
	SOURCES_SHOW_ALL = "Show all",
	SOURCES_TIP = "How each one is had, by its main way: bought, quests, drops and finds, crafted or made, not known yet, or a promotion or the Shop.\n\nUntick Buying it to see only what you can't just buy.",
	HAVE_TIP = "Missing: what this character doesn't have yet.\nHave: what it does.\nAll: both.",
	KINDS = { mount = "Mounts", pet = "Pets", toy = "Toys", fun = "Fun items" },
	KIND_ONE = { mount = "Mount", pet = "Pet", toy = "Toy", fun = "Fun item" },
	STATE_MISSING = "Missing",
	STATE_HAVE = "Have",
	STATE_ALL = "All",
	COUNT = "%d of %d",
	CLEAR = "Clear filters",
	EMPTY_FILTERED = "Nothing matches. Click here to clear the search and filters.",
	EMPTY_ALL_HAVE = "You have everything in this list.",
	HAVE = "Have",
	HAVE_LONG = "You have this",
	HAVE_COUNT = "Have %d",
	MISSING = "Missing",
	MISSING_LONG = "You don't have this yet",
	UNKNOWN = "Not found in your journal",
	UNKNOWN_SHORT = "Unknown",
	CANT_RIDE = "Owned, can't ride on this character",
	CANT_RIDE_SHORT = "Can't ride",
	ONLY = "%s only",
	ONLY_LONG = "%s only: this character can't get it",
	PET_COUNT = "%d of %d collected",
	HELD_BY = "Held by %s",
	GUIDING = "Guide is on step %d of %d",
	HOW_TO = "How to get it (%d)",
	OTHER_WAYS = "Other ways (%d)",
	GUIDE_ME = "Guide Me",
	GUIDE_ME_TIP = "Opens a small window that walks you through it one step at a time, with waypoints.",
	PICK_ONE = "Pick something on the left.",
	FOOTER = "Have %d of %d. Showing %d.",
	MAP = "Map",
	MAP_TIP = "Opens the map at this step's nearest spot.",
	FOLD_TIP = "Fold the window down to its title bar.",
	SPOT_COUNT = "%d spots",
	WAYS = { quest = "Quest", vendor = "Vendor", drop = "Drop", object = "Found in the world", container = "Inside another item",
		craft = "Crafted", combine = "Made from another item" },
	SKILLS = {
		[129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [185] = "Cooking",
		[186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [356] = "Fishing",
	},
	NEEDS = "Needs %s",
	NO_SOURCE = "Source not known yet",
	PROMO = "Promotion",
	PROMO_LONG = "From a promotion, not something to get in game",
	SHOP = "Shop",
	SHOP_LONG = "Comes with a Forever edition or pack, not something to get in game",
	NO_LOCATION = "Location not known yet",
	INSIDE = "Inside %s",
	ENTRANCE = "entrance in %s",
	OR = " or ",
	IN_ZONE = "%s in %s",
	FUN_KINDS = { keep = "Keep one", stock = "Used up", key = "Opens something else" },

	STEP_OF = "Step %d of %d",
	PREV = "Back",
	NEXT = "Next",
	GO = "Go",
	GO_TIP = "Sets a waypoint to the nearest spot.",
	FIND = "Find",
	FIND_TIP = "Targets %s. It has to be close enough to see.",
	FIND_TIP_MARK = "Targets %s and marks it. It has to be close enough to see.",
	FIND_TIP_PING = "Targets %s and pings it. It has to be close enough to see.",
	FIND_TIP_BOTH = "Targets %s, marks it and pings it. It has to be close enough to see.",
	UNCONFIRMED = "Not yet confirmed",
	AFTER = "Once you have it",
	NO_STEPS = "No steps for this one yet.",
	DONE = "Done",
	REPEATABLE = "Repeatable.",
	SPOTS = "%s, %d spots",
	SPOT = "%s %.1f, %.1f",
	COMBAT_WAIT = "Opens when combat ends.",
	GUIDE_FINISHED = "%s: you have it now. Guide finished.",
	ORIGIN = "Item data from ForeverDB %s.",

	STEPS = {
		buy = "Buy %s from %s",
		buyNobody = "Buy %s",
		kill = "Kill %s",
		loot = "Loot %s",
		open = "Open %s",
		quest = "Quest: %s",
		questFrom = "Quest: %s, from %s",
		handIn = "Hand in to %s",
		find = "Find %s",
		go = "Go to %s",
		use = "Use %s",
		useCount = "Use %s once you have %d",
		learnRecipe = "Use %s to learn the recipe",
		learnFrom = "Learn %s from %s",
		craft = "Make %s with %s",
		craftRank = "Make %s with %s (skill %d)",
		action = "%s at %s",
	},
	CHANCE = "%s%% drop chance",
	CHANCE_UNKNOWN = "drop chance not known",
	ALSO_FROM = "Also from %s",
	ACTIONS = {
		dance = "Dance", wave = "Wave", hug = "Hug", kiss = "Kiss", cheer = "Cheer", bow = "Bow",
		salute = "Salute", roar = "Roar", flex = "Flex", pet = "Pet", sit = "Sit", sleep = "Sleep",
	},

	MENU_OPEN = "Open Window",
	HERE = "Where you're standing, ready to paste into a note. Press Ctrl+C to copy it.",
	WOWHEAD = "Wowhead",
	WOWHEAD_TIP = "A link to this item on Wowhead's Forever pages, with its sources and players' comments.",
	WOWHEAD_COPY = "This item on Wowhead. Press Ctrl+C to copy the link, then paste it into your browser.",
	HERE_NONE = "Can't read your position here. Dungeons and raids have no map coordinates.",
	MINIMAP_COUNTS = "Missing %d of %d",
}
ns.L = L

function ns.ItemName(id)
	local item = D.Item(id)
	if item and item.n then
		return item.n
	end
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	return name or ("item " .. id)
end

function ns.MapName(map)
	if not map then
		return nil
	end
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or D.MapName(map) or ("map " .. map)
end

local function chanceText(chance)
	if not chance or chance <= 0 then
		return L.CHANCE_UNKNOWN
	end
	-- the data is in hundredths of a percent: show all of it
	local pct = string.format("%.2f", chance / 100):gsub("%.?0+$", "")
	return L.CHANCE:format(pct)
end

-- main line of a step, plus an optional second line
function ns.StepText(step)
	local S = L.STEPS
	local who = step.who and step.who.name
	local t = step.type
	if t == "buy" then
		return who and S.buy:format(ns.ItemName(step.item), who) or S.buyNobody:format(ns.ItemName(step.item))
	elseif t == "kill" or t == "loot" then
		local extra = chanceText(step.chance)
		local others = {}
		for _, o in ipairs(step.others or {}) do
			others[#others + 1] = o.name
		end
		if #others > 0 then
			extra = extra .. ". " .. L.ALSO_FROM:format(table.concat(others, ", "))
		end
		return S[t]:format(who or "?"), extra
	elseif t == "open" then
		return S.open:format(ns.ItemName(step.item))
	elseif t == "quest" then
		local q = D.Quest(step.quest)
		local name = (q and q.n) or ("#" .. tostring(step.quest))
		local main = who and S.questFrom:format(name, who) or S.quest:format(name)
		local extra = {}
		if step.to then
			extra[#extra + 1] = S.handIn:format(step.to.name)
		end
		if step.repeatable then
			extra[#extra + 1] = L.REPEATABLE
		end
		return main, #extra > 0 and table.concat(extra, " ") or nil
	elseif t == "find" then
		return S.find:format(who or "?")
	elseif t == "go" then
		return S.go:format(who or "?")
	elseif t == "use" then
		if step.learn then
			return S.learnRecipe:format(ns.ItemName(step.item))
		elseif (step.count or 1) > 1 then
			return S.useCount:format(ns.ItemName(step.item), step.count)
		end
		return S.use:format(ns.ItemName(step.item))
	elseif t == "learn" then
		return S.learnFrom:format(step.name or "?", who or "?")
	elseif t == "craft" then
		local skill = L.SKILLS[step.skill] or ("skill " .. tostring(step.skill))
		local main = (step.rank or 0) > 1 and S.craftRank:format(ns.ItemName(step.item), skill, step.rank)
			or S.craft:format(ns.ItemName(step.item), skill)
		local reag = {}
		for _, r in ipairs(step.reag or {}) do
			reag[#reag + 1] = r[2] .. " " .. ns.ItemName(r[1])
		end
		return main, #reag > 0 and L.NEEDS:format(table.concat(reag, ", ")) or nil
	elseif t == "action" then
		return S.action:format(L.ACTIONS[step.action] or step.action, who or "?")
	end
	return step.text or ""
end

function ns.InstanceName(id)
	local inst = D.Instance(id)
	return inst and inst.n or ("instance " .. id)
end

function ns.WhereText(target)
	if not (target and target.map) then
		return nil
	end
	if target.inst then
		local ways = {}
		for map in pairs(target.entrances or { [target.map] = true }) do
			ways[#ways + 1] = ns.MapName(map)
		end
		table.sort(ways)
		return L.INSIDE:format(ns.InstanceName(target.inst)) .. ", " .. L.ENTRANCE:format(table.concat(ways, L.OR))
	end
	local zone = ns.MapName(target.map)
	local spots = target.spots
	if not spots or #spots < 2 then
		return zone
	end
	if #spots == 2 then
		return L.SPOT:format(zone, spots[1] / 10, spots[2] / 10)
	end
	return L.SPOTS:format(zone, #spots / 2)
end

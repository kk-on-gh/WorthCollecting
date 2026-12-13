-- Which guide steps are done. A curated step's done = { ... } replaces its own checks; any one met is enough:
-- quest = id (handed in), item = id with count = n (in bags or bank), aura = spell id (on you), known = spell id (learned),
-- target = true | npc id | name (targeted), heard = true | "words" with from = npc id | name (said in chat),
-- manual = true (only Next moves on). Targeting and chat count only on the step the guide is on.
local _, ns = ...
local P = {}
ns.Progress = P

local CHAT = {
	"CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_WHISPER", "CHAT_MSG_MONSTER_YELL",
	"CHAT_MSG_RAID_BOSS_EMOTE", "CHAT_MSG_RAID_BOSS_WHISPER", "CHAT_MSG_TEXT_EMOTE",
}

local seen = {} -- this session, "<item>:<step>"
local watching -- { guide, index }
local onChange

local function plain(v)
	if issecretvalue and issecretvalue(v) then
		return nil
	end
	return v
end

local function npcIdOf(guid)
	guid = plain(guid)
	if type(guid) ~= "string" then
		return nil
	end
	local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
	if kind == "Creature" or kind == "Vehicle" or kind == "Pet" then
		return tonumber(id)
	end
end

-- who: a step's target, or a curated npc id or name
local function whoOf(spec, step)
	if spec == true or spec == nil then
		return step.who
	elseif type(spec) == "number" then
		return { id = spec }
	end
	return { name = spec }
end

local function matches(who, npcId, name)
	if not who then
		return false
	end
	if who.id and npcId then
		return who.id == npcId
	end
	return name ~= nil and who.name ~= nil and who.name == name
end

function P.Checks(step)
	if step.done then
		return step.done
	end
	local t = step.type
	if t == "quest" then
		return { quest = step.quest }
	elseif (t == "buy" or t == "kill" or t == "loot") and step.item then
		return { item = step.item }
	elseif t == "find" then
		return { target = true }
	elseif t == "use" and step.learn then
		return { known = step.learn }
	elseif t == "use" and step.makes then
		return { item = step.makes }
	elseif t == "learn" then
		return { known = step.spell }
	elseif t == "craft" then
		return { item = step.item }
	elseif t == "action" then
		return { heard = true }
	end
	return {}
end

local function questDone(id)
	return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and plain(C_QuestLog.IsQuestFlaggedCompleted(id)) == true
end

local function itemCount(id)
	local n = C_Item and C_Item.GetItemCount and plain(C_Item.GetItemCount(id, true))
	return tonumber(n) or 0
end

local function hasAura(spell)
	local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
	return get ~= nil and plain(get(spell)) ~= nil
end

local function knows(spell)
	local fn = IsPlayerSpell or IsSpellKnown
	return fn ~= nil and plain(fn(spell)) == true
end

local function key(g, i)
	return g.item .. ":" .. i
end

local function met(g, i)
	local c = P.Checks(g.steps[i])
	if c.manual then
		return false
	end
	return (c.quest and questDone(c.quest))
		or (c.item and itemCount(c.item) >= (c.count or 1))
		or (c.aura and hasAura(c.aura))
		or (c.known and knows(c.known))
		or seen[key(g, i)] == true
		or false
end

-- a step is also done once a later one is: used-up items and unseen emotes still count
function P.Done(g)
	local done, later = {}, false
	for i = #g.steps, 1, -1 do
		later = later or met(g, i)
		done[i] = later
	end
	return done
end

local pending
local function changed()
	if pending or not onChange then
		return
	end
	pending = true
	C_Timer.After(0, function()
		pending = false
		if watching and onChange then
			onChange()
		end
	end)
end

local function mark()
	seen[key(watching.guide, watching.index)] = true
	changed()
end

local function current()
	local step = watching and watching.guide.steps[watching.index]
	return step, step and P.Checks(step)
end

local function checkTarget()
	local step, c = current()
	if not (c and c.target) or seen[key(watching.guide, watching.index)] then
		return
	end
	local npcId = npcIdOf(UnitGUID and UnitGUID("target"))
	local name = plain(UnitName and UnitName("target"))
	if (npcId or name) and matches(whoOf(c.target, step), npcId, name) then
		mark()
	end
end

-- every guide NPC's lines go in the debug log, so a curator can copy the words
local function onChat(event, text, sender, guid)
	text, sender = plain(text), plain(sender)
	if type(text) ~= "string" then
		return
	end
	local npcId = npcIdOf(guid)
	for _, step in ipairs(watching.guide.steps) do
		if matches(step.who, npcId, sender) then
			ns.Debug.Log("heard", (npcId or sender or "?") .. " " .. event:gsub("^CHAT_MSG_", ""):lower() .. ": " .. text)
			break
		end
	end
	local step, c = current()
	if not (c and c.heard) or seen[key(watching.guide, watching.index)] then
		return
	end
	if not matches(whoOf(c.from, step), npcId, sender) then
		return
	end
	if c.heard == true or text:lower():find(tostring(c.heard):lower(), 1, true) then
		mark()
	end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
	if not watching then
		return
	end
	if event == "PLAYER_TARGET_CHANGED" then
		checkTarget()
	elseif event == "UNIT_AURA" then
		changed()
	else
		local text, sender = ...
		onChat(event, text, sender, (select(12, ...)))
	end
end)

-- what the guide window is on; nil when it closes. changed() runs when a step may have finished
function P.Watch(g, index, changed)
	onChange = changed
	events:UnregisterAllEvents()
	watching = g and g.steps[index] and { guide = g, index = index } or nil
	if not watching then
		return
	end
	local _, c = current()
	if c.target then
		events:RegisterEvent("PLAYER_TARGET_CHANGED")
	end
	for _, e in ipairs(CHAT) do
		pcall(events.RegisterEvent, events, e)
	end
	for _, step in ipairs(g.steps) do
		if P.Checks(step).aura then
			pcall(events.RegisterUnitEvent or events.RegisterEvent, events, "UNIT_AURA", "player")
			break
		end
	end
	checkTarget()
end

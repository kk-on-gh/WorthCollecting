-- Guide window: one step at a time, with Go, Find and action buttons.
-- Find and action are secure (targeting is protected), so this window can't open, close or change them mid-fight.
local _, ns = ...
local Skin, L, D = ns.Skin, ns.L, ns.Data

local WIDTH, HEIGHT = 340, 270
local ORANGE = "|cffff9933"
local MARKER = 1

local frame, icon, title, stateLine, stepOf, prevButton, nextButton
local mainText, extraText, whereText, tipText, tagText, afterText
local goButton, findButton, actionButton
local guide, index
local pendingShow, secureWaiting

local function progress()
	local guid = UnitGUID and UnitGUID("player")
	if not (guid and ns.db) then
		return {}
	end
	ns.db.characters = ns.db.characters or {}
	local me = ns.db.characters[guid] or {}
	ns.db.characters[guid] = me
	me.steps = me.steps or {}
	return me.steps
end

local function questDone(step)
	return step.type == "quest" and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
		and C_QuestLog.IsQuestFlaggedCompleted(step.quest) or false
end

-- the step after the last finished quest
local function firstOpenStep()
	local last = 0
	for i, step in ipairs(guide.steps) do
		if questDone(step) then
			last = i
		end
	end
	return math.min(last + 1, math.max(#guide.steps, 1))
end

local function canPing()
	return _G.SLASH_PING1 ~= nil or C_Ping ~= nil
end

local function findMacro(name)
	local lines = { "/cleartarget", "/targetexact " .. name, "/tm [@target,exists] " .. MARKER }
	if canPing() then
		lines[#lines + 1] = "/ping [@target,exists] attack"
	end
	return table.concat(lines, "\n")
end

local function actionMacro(step)
	if not (L.ACTIONS[step.action] and step.who and step.who.name) then
		return nil
	end
	return "/targetexact " .. step.who.name .. "\n/" .. step.action
end

local function setMacro(button, macro)
	if button.macro == macro then
		return
	end
	button:SetAttribute("type", macro and "macro" or nil)
	button:SetAttribute("macrotext", macro)
	button:SetAttribute("type1", macro and "macro" or nil)
	button:SetAttribute("macrotext1", macro)
	button.macro = macro
end

local function updateSecure()
	if InCombatLockdown() then
		secureWaiting = true
		return
	end
	secureWaiting = false
	local step = guide and guide.steps[index]
	local find = step and step.find
	setMacro(findButton, find and findMacro(find) or nil)
	findButton.target = find
	findButton:SetShown(find ~= nil)
	local action = step and step.type == "action" and actionMacro(step)
	setMacro(actionButton, action or nil)
	actionButton:SetShown(action ~= nil and action ~= false)
	if action then
		actionButton:SetText(L.ACTIONS[step.action])
	end
end

local function nearestSpot(target)
	local spots = target and target.spots
	if not (target and target.map and spots and #spots >= 2) then
		return nil
	end
	local best, bestDist
	for i = 1, #spots - 1, 2 do
		local spot = { mapID = target.map, x = spots[i] / 1000, y = spots[i + 1] / 1000 }
		local dist = ns.Waypoints.Distance(spot)
		if not best or (dist and (not bestDist or dist < bestDist)) then
			best, bestDist = spot, dist
		end
	end
	return best
end

local function stepTarget(step)
	if not step then
		return nil
	end
	if step.type == "quest" and questDone(step) then
		return nil
	end
	return step.who
end

local function show()
	local steps = guide.steps
	local step = steps[index]
	local item = D.Item(guide.item)
	icon:SetTexture(item and item.icon or 134400)
	title:SetText(guide.name or ns.ItemName(guide.item))

	local state = ns.Ownership.State(guide.item)
	local parts = { L.KIND_ONE[item and item.k] or "" }
	if guide.note and guide.note.kind and L.FUN_KINDS[guide.note.kind] then
		parts[#parts + 1] = L.FUN_KINDS[guide.note.kind]
	end
	if state.have then
		parts[#parts + 1] = state.usable == false and L.CANT_RIDE or L.HAVE
	elseif state.have == false then
		parts[#parts + 1] = L.MISSING
	end
	if guide.onlyFor then
		parts[#parts + 1] = ORANGE .. L.ONLY:format(ns.FACTION_NAMES[guide.onlyFor] or guide.onlyFor) .. "|r"
	end
	stateLine:SetText(table.concat(parts, "  |  "))

	if not step then
		stepOf:SetText("")
		mainText:SetText(L.NO_STEPS)
		extraText:SetText("")
		whereText:SetText("")
		tipText:SetText("")
		tagText:SetText("")
		prevButton:Disable()
		nextButton:Disable()
		goButton:Hide()
	else
		stepOf:SetText(L.STEP_OF:format(index, #steps))
		local main, extra = ns.StepText(step)
		if questDone(step) then
			main = main .. "  |cff59e673(" .. L.DONE .. ")|r"
		end
		mainText:SetText(main)
		extraText:SetText(extra or "")
		whereText:SetText(ns.WhereText(step.who) or "")
		tipText:SetText(step.tip or "")
		tagText:SetText(ns.Steps.Unconfirmed(step) and (ORANGE .. L.UNCONFIRMED .. "|r") or "")
		prevButton:SetEnabled(index > 1)
		nextButton:SetEnabled(index < #steps)
		goButton:SetShown(nearestSpot(stepTarget(step)) ~= nil)
	end
	local after = guide.after
	afterText:SetText(after and (index == #steps or state.have) and (L.AFTER .. ": " .. after) or "")
	updateSecure()
end

local function go(delta)
	local new = index + delta
	if guide and new >= 1 and new <= #guide.steps then
		index = new
		progress()[guide.item] = index
		show()
	end
end

local function secureButton(name, width)
	local b = CreateFrame("Button", name, frame, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	b:SetSize(width, 22)
	b:RegisterForClicks("AnyUp", "AnyDown")
	Skin.Button(b)
	return b
end

local function build()
	frame = ns.CreatePopupFrame(ns.name .. "GuideWindow", WIDTH, HEIGHT, "", "guide")
	frame:SetFrameStrata("MEDIUM")

	icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetSize(28, 28)
	icon:SetPoint("TOPLEFT", 16, -14)
	title = frame.title
	title:ClearAllPoints()
	title:SetPoint("LEFT", icon, "RIGHT", 8, 6)
	title:SetPoint("RIGHT", -30, 0)
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	stateLine = ns.CreateLabel(frame, "", "GameFontDisableSmall")
	stateLine:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
	stateLine:SetPoint("RIGHT", -16, 0)

	prevButton = ns.CreateButton(frame, L.PREV, 60, 20, function() go(-1) end)
	prevButton:SetPoint("TOPLEFT", 16, -50)
	nextButton = ns.CreateButton(frame, L.NEXT, 60, 20, function() go(1) end)
	nextButton:SetPoint("TOPRIGHT", -16, -50)
	stepOf = ns.CreateLabel(frame, "", "GameFontNormalSmall")
	stepOf:SetPoint("CENTER", frame, "TOP", 0, -60)
	stepOf:SetJustifyH("CENTER")

	mainText = ns.CreateLabel(frame, "", "GameFontHighlight")
	mainText:SetPoint("TOPLEFT", 18, -80)
	mainText:SetPoint("RIGHT", -18, 0)
	extraText = ns.CreateLabel(frame, "", "GameFontHighlightSmall")
	extraText:SetPoint("TOPLEFT", mainText, "BOTTOMLEFT", 0, -4)
	extraText:SetPoint("RIGHT", -18, 0)
	whereText = ns.CreateLabel(frame, "", "GameFontNormalSmall")
	whereText:SetPoint("TOPLEFT", extraText, "BOTTOMLEFT", 0, -4)
	whereText:SetPoint("RIGHT", -18, 0)
	tipText = ns.CreateLabel(frame, "", "GameFontHighlightSmall")
	tipText:SetPoint("TOPLEFT", whereText, "BOTTOMLEFT", 0, -8)
	tipText:SetPoint("RIGHT", -18, 0)
	tipText:SetTextColor(0.85, 0.85, 0.7)
	tagText = ns.CreateLabel(frame, "", "GameFontNormalSmall")
	tagText:SetPoint("TOPLEFT", tipText, "BOTTOMLEFT", 0, -2)

	goButton = ns.CreateButton(frame, L.GO, 70, 22, function()
		local spot = nearestSpot(stepTarget(guide.steps[index]))
		if spot then
			ns.Waypoints.Set(spot, ns.StepText(guide.steps[index]))
		end
	end, L.GO_TIP)
	goButton:SetPoint("BOTTOMLEFT", 16, 40)

	findButton = secureButton(ns.name .. "FindButton", 70)
	findButton:SetText(L.FIND)
	findButton:SetPoint("LEFT", goButton, "RIGHT", 6, 0)
	findButton:SetScript("OnEnter", function(self)
		if self.target then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(L.FIND_TIP:format(self.target), 1, 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)
	findButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

	actionButton = secureButton(ns.name .. "ActionButton", 80)
	actionButton:SetPoint("LEFT", findButton, "RIGHT", 6, 0)

	afterText = ns.CreateLabel(frame, "", "GameFontDisableSmall")
	afterText:SetPoint("BOTTOMLEFT", 18, 14)
	afterText:SetPoint("RIGHT", -18, 0)
	afterText:SetHeight(24)
	afterText:SetJustifyV("TOP")

	frame:RegisterEvent("PLAYER_REGEN_DISABLED")
	frame:RegisterEvent("PLAYER_REGEN_ENABLED")
	frame:RegisterEvent("QUEST_TURNED_IN")
	frame:SetScript("OnEvent", function(_, event)
		local special = frame:GetName()
		if event == "PLAYER_REGEN_DISABLED" then
			for i = #UISpecialFrames, 1, -1 do
				if UISpecialFrames[i] == special then
					table.remove(UISpecialFrames, i)
				end
			end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if not tContains(UISpecialFrames, special) then
				tinsert(UISpecialFrames, special)
			end
			if pendingShow then
				local id = pendingShow
				pendingShow = nil
				ns.ShowGuide(id)
			elseif secureWaiting then
				updateSecure()
			end
		elseif event == "QUEST_TURNED_IN" and frame:IsShown() and guide then
			C_Timer.After(0.5, show)
		end
	end)
end

function ns.ShowGuide(itemId)
	if not frame then
		if InCombatLockdown() then
			pendingShow = itemId
			ns.Print(L.COMBAT_WAIT)
			return
		end
		build()
	end
	guide = ns.Steps.Build(itemId)
	if not guide then
		return
	end
	local saved = progress()[itemId]
	index = (saved and guide.steps[saved]) and saved or firstOpenStep()
	show()
	if not frame:IsShown() then
		if InCombatLockdown() then
			pendingShow = itemId
			ns.Print(L.COMBAT_WAIT)
			return
		end
		frame:Show()
	end
end

function ns.RefreshGuide()
	if frame and frame:IsShown() and guide then
		show()
	end
end

-- The guide window, like Worth Preparing's Guide Me: one step at a time, stays up while you play.
-- Find and the action button are secure (targeting is protected): the window can't open, resize or change them mid-fight.
local _, ns = ...
local Skin, L, D = ns.Skin, ns.L, ns.Data

local MIN_W, MAX_W = 300, 600
local SEP = "  \194\183  "
local ICONS = {
	quest = "Interface\\GossipFrame\\AvailableQuestIcon",
	buy = "Interface\\GossipFrame\\VendorGossipIcon",
	kill = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
	loot = "Interface\\GossipFrame\\BankerGossipIcon",
	open = "Interface\\GossipFrame\\BankerGossipIcon",
	find = "Interface\\Common\\UI-Searchbox-Icon",
	action = "Interface\\GossipFrame\\GossipGossipIcon",
	learn = "Interface\\GossipFrame\\TrainerGossipIcon",
	wait = "Interface\\Icons\\INV_Misc_PocketWatch_01",
	go = "Interface\\Icons\\INV_Misc_Map_01",
}

local frame
local guide, index, done, lastDone, haveAtOpen
local pendingShow, secureWaiting, sizeWaiting, finishWaiting
local waypointKey

local function inCombat()
	return InCombatLockdown ~= nil and InCombatLockdown()
end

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

local function firstOpenStep(list)
	for i = 1, #guide.steps do
		if not list[i] then
			return i
		end
	end
	return math.max(#guide.steps, 1)
end

-- a dungeon's entrances can be on more than one map
function ns.NearestSpot(target)
	if not (target and target.map and target.spots) then
		return nil
	end
	local best, bestDist
	local function consider(map, spots)
		for i = 1, #spots - 1, 2 do
			local spot = { mapID = map, x = spots[i] / 1000, y = spots[i + 1] / 1000 }
			local dist = ns.Waypoints.Distance(spot)
			if not best or (dist and (not bestDist or dist < bestDist)) then
				best, bestDist = spot, dist
			end
		end
	end
	consider(target.map, target.spots)
	for map, spots in pairs(target.entrances or {}) do
		if map ~= target.map then
			consider(map, spots)
		end
	end
	return best, bestDist
end

local function formatDistance(yards)
	if not yards then
		return nil
	end
	if yards >= 1000 then
		return string.format("%.1fk yd", yards / 1000)
	end
	return math.floor(yards + 0.5) .. " yd"
end

-- the client's own word for a slash command; some languages have no "/tm"
local function command(prefix, fallback)
	local best
	for i = 1, 4 do
		local w = _G[prefix .. i]
		if type(w) == "string" and w:find("^/[^%s%c]+$") then
			if w == fallback then
				return w
			end
			if not best or #w > #best then
				best = w
			end
		end
	end
	return best
end

local function pingCommand()
	return command("SLASH_PING", "/ping") or (C_Ping and "/ping" or nil)
end

local function canPing()
	return pingCommand() ~= nil
end

-- "!n" never takes the mark off on a second press; ping 5 is the plain ping the ping key sends
local function findMacro(name)
	local settings = ns.GetSettings()
	local lines = { "/cleartarget", "/targetexact " .. name }
	if (settings.findMarker or 0) > 0 then
		lines[#lines + 1] = (command("SLASH_TARGET_MARKER", "/tm") or "/tm") .. " [@target,exists] !" .. settings.findMarker
	end
	if settings.findPing and canPing() then
		lines[#lines + 1] = pingCommand() .. " [@target,exists] 5"
	end
	return table.concat(lines, "\n")
end

local function findTip(name)
	local settings = ns.GetSettings()
	local marker = (settings.findMarker or 0) > 0
	local ping = settings.findPing and canPing()
	local key = marker and ping and "FIND_TIP_BOTH" or marker and "FIND_TIP_MARK" or ping and "FIND_TIP_PING" or "FIND_TIP"
	return L[key]:format(name)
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

local function layoutButtons()
	local prev
	for _, b in ipairs({ frame.map, frame.find, frame.action }) do
		if b:IsShown() then
			b:ClearAllPoints()
			if prev then
				b:SetPoint("LEFT", prev, "RIGHT", 6, 0)
			else
				b:SetPoint("BOTTOMLEFT", 16, 14)
			end
			prev = b
		end
	end
end

local function updateSecure()
	if inCombat() then
		secureWaiting = true
		return
	end
	secureWaiting = false
	local step = guide and guide.steps[index]
	local find = step and step.find
	setMacro(frame.find, find and findMacro(find) or nil)
	frame.find.target = find
	frame.find:SetShown(find ~= nil)
	local action = step and step.type == "action" and actionMacro(step) or nil
	setMacro(frame.action, action)
	frame.action:SetShown(action ~= nil)
	if action then
		frame.action:SetText(L.ACTIONS[step.action])
	end
	layoutButtons()
end

local function stepTarget(step)
	if not step or (done and step == guide.steps[index] and done[index]) then
		return nil
	end
	return step.who
end

local function whereLine(step)
	local target = stepTarget(step)
	if not target then
		return ""
	end
	local parts = {}
	local nearest, dist = ns.NearestSpot(target)
	if target.inst then
		parts[#parts + 1] = L.INSIDE:format(ns.InstanceName(target.inst))
		parts[#parts + 1] = L.ENTRANCE:format(ns.MapName(nearest and nearest.mapID or target.map))
	elseif target.map then
		parts[#parts + 1] = ns.MapName(target.map)
	end
	if dist then
		parts[#parts + 1] = formatDistance(dist)
	end
	local spots = not target.inst and target.spots and #target.spots / 2 or 0
	if spots > 1 then
		parts[#parts + 1] = L.SPOT_COUNT:format(spots)
	end
	if step.where then
		parts[#parts + 1] = step.where
	elseif not target.map then
		parts[#parts + 1] = L.NO_LOCATION
	end
	return table.concat(parts, SEP)
end

local function contentHeight()
	local h = 44
	for _, fs in ipairs({ frame.progress, frame.next, frame.where, frame.extra, frame.tip }) do
		local text = fs:GetText()
		if text and text ~= "" then
			h = h + fs:GetStringHeight() + 4
		end
	end
	return math.max(h + 48, 128)
end

local function fitHeight()
	if inCombat() then
		sizeWaiting = true
		return
	end
	sizeWaiting = false
	local left, top = frame:GetLeft(), frame:GetTop()
	frame:SetHeight(frame.folded and 52 or contentHeight())
	if left and top then
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
end

local function setWaypoint(step)
	local target = stepTarget(step)
	local spot = target and ns.NearestSpot(target)
	local key = spot and (guide.item .. ":" .. index) or nil
	if key == waypointKey then
		return
	end
	waypointKey = key
	if spot then
		ns.Waypoints.Set(spot, (ns.StepText(step)))
	end
end

local show

-- a step that just finished moves the guide on to the next one not done
local function advance()
	done = ns.Progress.Done(guide)
	if done[index] and not lastDone then
		for i = index + 1, #guide.steps do
			if not done[i] then
				index = i
				progress()[guide.item] = i
				break
			end
		end
	end
	lastDone = done[index]
end

-- got it while guided: say so and close, like Worth Preparing's Guide Me
local function finishIfOwned()
	if haveAtOpen ~= false or ns.Ownership.State(guide.item).have ~= true then
		return false
	end
	if inCombat() then
		finishWaiting = true
		return false
	end
	finishWaiting = false
	ns.Print(L.GUIDE_FINISHED:format(guide.name or ns.ItemName(guide.item)))
	progress()[guide.item] = nil
	frame:Hide()
	return true
end

function show(moved)
	if finishIfOwned() then
		return
	end
	if moved then
		done = ns.Progress.Done(guide)
		lastDone = done[index]
	else
		advance()
	end
	ns.Progress.Watch(guide, index, function()
		if not frame.folded then
			show()
		end
	end)
	local steps = guide.steps
	local step = steps[index]
	frame.title:SetText(guide.name or ns.ItemName(guide.item))

	local short, _, color = ns.Verdict(guide.item, guide.onlyFor)
	local parts = {}
	if step then
		parts[#parts + 1] = L.STEP_OF:format(index, #steps)
	end
	parts[#parts + 1] = ns.ColorText(short, color)
	frame.progress:SetText(table.concat(parts, SEP))

	if not step then
		frame.icon:SetTexture(nil)
		frame.next:SetText(L.NO_STEPS)
		frame.where:SetText("")
		frame.extra:SetText("")
		frame.tip:SetText("")
		frame.back:Disable()
		frame.forward:Disable()
		frame.map:Hide()
	else
		local icon = ICONS[step.type]
		if step.type == "use" or step.type == "craft" or step.type == "buy" and not step.who then
			local item = D.Item(step.item)
			icon = item and item.icon or icon
		end
		frame.icon:SetTexture(icon)
		local main, extra = ns.StepText(step)
		if done[index] then
			main = main .. "  " .. ns.ColorText("(" .. L.DONE .. ")", ns.COLORS.have)
		end
		frame.next:SetText(main)
		frame.where:SetText(whereLine(step))
		frame.extra:SetText(extra or "")
		local tip = step.tip or (index == #steps and guide.after and (L.AFTER .. ": " .. guide.after)) or ""
		if step.tip and ns.Steps.Unconfirmed(step) then
			tip = tip .. "  " .. ns.ColorText("(" .. L.UNCONFIRMED .. ")", ns.COLORS.missing)
		end
		frame.tip:SetText(tip)
		frame.back:SetEnabled(index > 1)
		frame.forward:SetEnabled(index < #steps)
		frame.map:SetShown(ns.NearestSpot(stepTarget(step)) ~= nil)
		setWaypoint(step)
	end
	updateSecure()
	fitHeight()
	ns.RefreshMainWindow()
end

local function go(delta)
	local new = index + delta
	if guide and new >= 1 and new <= #guide.steps then
		index = new
		progress()[guide.item] = index
		show(true)
	end
end

local function secureButton(name, width)
	local b = CreateFrame("Button", name, frame, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	b:SetSize(width, 20)
	b:RegisterForClicks("AnyUp", "AnyDown")
	Skin.Button(b)
	return b
end

local function savedWidth()
	local size = ns.GetSettings().guideWindowSize
	return math.max(MIN_W, size and size.w or 320)
end

local function createGrip()
	local grip = CreateFrame("Button", nil, frame)
	frame.grip = grip
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -4, 4)
	grip:SetNormalTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Down")
	Skin.ResizeGrip(grip)
	local startX, startW
	grip:SetScript("OnMouseDown", function(self)
		if inCombat() then
			return
		end
		self.dragging = true
		local left, top = frame:GetLeft(), frame:GetTop()
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		startX = GetCursorPosition() / frame:GetEffectiveScale()
		startW = frame:GetWidth()
		self:SetScript("OnUpdate", function()
			local x = GetCursorPosition() / frame:GetEffectiveScale()
			frame:SetWidth(math.max(MIN_W, math.min(MAX_W, startW + (x - startX))))
			frame:SetHeight(contentHeight())
		end)
	end)
	grip:SetScript("OnMouseUp", function(self)
		if not self.dragging then
			return
		end
		self.dragging = nil
		self:SetScript("OnUpdate", nil)
		ns.GetSettings().guideWindowSize = { w = math.floor(frame:GetWidth() + 0.5) }
		ns.SavePopupPosition(frame, "guideWindow")
	end)
end

local function setFolded(folded)
	if inCombat() then
		return
	end
	frame.folded = folded
	for _, part in ipairs({ frame.progress, frame.iconHolder, frame.next, frame.where, frame.extra, frame.tip,
		frame.map, frame.back, frame.forward, frame.grip }) do
		part:SetShown(not folded)
	end
	if folded then
		frame.find:Hide()
		frame.action:Hide()
		ns.SetSign(frame.minimize, "+")
	else
		ns.SetSign(frame.minimize, "_")
		show()
	end
	fitHeight()
end

local function build()
	frame = ns.CreatePopupFrame(ns.name .. "GuideWindow", savedWidth(), 128, "", "guideWindow")
	local settings = ns.GetSettings()
	frame:SetScale(settings.guideScale or 1)
	frame:SetAlpha(settings.guideAlpha or 1)
	ns.RestorePopupPosition(frame, "guideWindow", "TOP", "TOP", 280, -70)
	-- stays up while you play: not closed by Escape, and under dialogs
	for i = #UISpecialFrames, 1, -1 do
		if UISpecialFrames[i] == frame:GetName() then
			table.remove(UISpecialFrames, i)
		end
	end
	frame:SetFrameStrata("MEDIUM")

	frame.progress = ns.CreateLabel(frame, "", "GameFontDisableSmall")
	frame.progress:SetPoint("TOPLEFT", 18, -44)
	frame.progress:SetPoint("RIGHT", -18, 0)

	-- on its own frame: the skins fade textures sitting on the window itself
	local iconHolder = CreateFrame("Frame", nil, frame)
	frame.iconHolder = iconHolder
	iconHolder:SetSize(18, 18)
	iconHolder:SetPoint("TOPLEFT", frame.progress, "BOTTOMLEFT", 0, -4)
	frame.icon = iconHolder:CreateTexture(nil, "ARTWORK")
	frame.icon:SetAllPoints()

	frame.next = ns.CreateLabel(frame, "", "GameFontHighlight")
	frame.next:SetPoint("TOPLEFT", iconHolder, "TOPRIGHT", 6, -1)
	frame.next:SetPoint("RIGHT", -18, 0)
	frame.next:SetWordWrap(true)

	frame.where = ns.CreateLabel(frame, "", "GameFontHighlightSmall")
	frame.where:SetPoint("TOPLEFT", frame.next, "BOTTOMLEFT", 0, -4)
	frame.where:SetPoint("RIGHT", -18, 0)
	frame.where:SetWordWrap(true)

	frame.extra = ns.CreateLabel(frame, "", "GameFontHighlightSmall")
	frame.extra:SetPoint("TOPLEFT", frame.where, "BOTTOMLEFT", 0, -4)
	frame.extra:SetPoint("RIGHT", -18, 0)
	frame.extra:SetWordWrap(true)

	frame.tip = ns.CreateLabel(frame, "", "GameFontHighlightSmall")
	frame.tip:SetPoint("TOPLEFT", frame.extra, "BOTTOMLEFT", 0, -4)
	frame.tip:SetPoint("RIGHT", -18, 0)
	frame.tip:SetWordWrap(true)
	frame.tip:SetTextColor(0.55, 0.8, 1)

	frame.map = ns.CreateButton(frame, L.MAP, 56, 20, function()
		local spot = ns.NearestSpot(stepTarget(guide.steps[index]))
		if spot then
			ns.Waypoints.OpenMap(spot)
		end
	end, L.MAP_TIP)
	frame.map:SetPoint("BOTTOMLEFT", 16, 14)

	frame.find = secureButton(ns.name .. "FindButton", 56)
	frame.find:SetText(L.FIND)
	frame.find:SetScript("OnEnter", function(self)
		if self.target then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(findTip(self.target), 1, 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)
	frame.find:SetScript("OnLeave", function() GameTooltip:Hide() end)

	frame.action = secureButton(ns.name .. "ActionButton", 64)

	frame.forward = ns.CreateButton(frame, L.NEXT, 56, 20, function() go(1) end)
	frame.forward:SetPoint("BOTTOMRIGHT", -24, 14)
	frame.back = ns.CreateButton(frame, L.PREV, 56, 20, function() go(-1) end)
	frame.back:SetPoint("RIGHT", frame.forward, "LEFT", -6, 0)
	createGrip()

	frame.minimize = ns.CreateButton(frame, "_", 20, 18, function() setFolded(not frame.folded) end, L.FOLD_TIP)
	frame.minimize:SetPoint("RIGHT", frame.close, "LEFT", -4, 0)
	ns.SetSign(frame.minimize, "_")

	frame:HookScript("OnHide", function()
		ns.Progress.Watch(nil)
		ns.Waypoints.Clear()
		waypointKey = nil
		ns.RefreshMainWindow()
	end)

	-- distance changes as you move
	local elapsed = 0
	frame:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed >= 0.5 then
			elapsed = 0
			if guide and not frame.folded then
				frame.where:SetText(whereLine(guide.steps[index]))
			end
		end
	end)

	frame:RegisterEvent("PLAYER_REGEN_ENABLED")
	frame:RegisterEvent("QUEST_TURNED_IN")
	frame:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if pendingShow then
				local id, at = pendingShow[1], pendingShow[2]
				pendingShow = nil
				ns.ShowGuide(id, at)
			else
				if finishWaiting and frame:IsShown() and guide then
					show()
				end
				if secureWaiting and frame:IsShown() then
					updateSecure()
				end
				if sizeWaiting then
					fitHeight()
				end
			end
		elseif event == "QUEST_TURNED_IN" and frame:IsShown() and guide then
			C_Timer.After(0.5, function()
				if frame:IsShown() and guide then
					show()
				end
			end)
		end
	end)
end

-- at: a step to open on, else where you left off
function ns.ShowGuide(itemId, at)
	if (not frame or not frame:IsShown()) and inCombat() then
		pendingShow = { itemId, at }
		ns.Print(L.COMBAT_WAIT)
		return
	end
	if not frame then
		build()
	end
	local g = ns.Steps.Build(itemId)
	if not g then
		return
	end
	guide = g
	haveAtOpen = ns.Ownership.State(itemId).have
	local saved = progress()[itemId]
	index = (at and g.steps[at] and at) or ((saved and g.steps[saved]) and saved) or firstOpenStep(ns.Progress.Done(g))
	progress()[itemId] = index
	if frame.folded then
		setFolded(false)
	end
	frame:Show()
	show(true)
end

function ns.RefreshGuide()
	if frame and frame:IsShown() and guide and not frame.folded then
		guide = ns.Steps.Build(guide.item) or guide
		show()
	end
end

-- the item and step the guide window is on, while it's up
function ns.GuideState()
	if frame and frame:IsShown() and guide then
		return guide.item, index
	end
end

function ns.SetGuideWindowScale(scale)
	ns.GetSettings().guideScale = scale
	if frame then
		ns.SetScaleKeepingTopLeft(frame, scale)
	end
end

function ns.SetGuideWindowAlpha(alpha)
	ns.GetSettings().guideAlpha = alpha
	if frame then
		frame:SetAlpha(alpha)
	end
end

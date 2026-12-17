-- Headless UI check. Lua 5.1, mocked client (from Worth Preparing's harness), real data.
-- usage (from the addon folder): lua5.1 Tools/uiharness.lua   env: FACTION=Alliance, V=1 prints the debug report
local mode = "none"
local objs, order = {}, {}
local NOW = 100
local timers = {}
local function ser(v, d)
	d = d or 0
	if type(v)=="table" then
		if v.__id then return "#"..v.__id end
		if d>2 then return "{..}" end
		local ks={} for k in pairs(v) do ks[#ks+1]=tostring(k) end table.sort(ks)
		local o={} for _,k in ipairs(ks) do local x=v[k]; if x==nil then x=v[tonumber(k)] end o[#o+1]=k.."="..ser(x,d+1) end
		return "{"..table.concat(o,",").."}"
	elseif type(v)=="function" then return "fn" end
	return tostring(v)
end
TAINT = nil  -- "eui" while engine code runs
local M = {}
local new
local proto = {}
local mt = {}
mt.__index = function(t,k)
	local f = proto[k]
	if f then
		return function(self, ...)
			if self.__log and not (k:match("^Get") or k:match("^Is") or k=="HasFocus") then
				local a = {} for i=1,select("#",...) do a[i]=ser((select(i,...))) end
				self.__log[#self.__log+1] = k.."("..table.concat(a,",")..")"
			end
			return f(self, ...)
		end
	end
	if type(k)=="string" and k:match("^[A-Z]") and (proto.__generic[k]) then
		return function(self, ...)
			local a = {} for i=1,select("#",...) do a[i]=ser((select(i,...))) end
			self.__log[#self.__log+1] = k.."("..table.concat(a,",")..")"
		end
	end
	return nil
end
proto.__generic = {}
for w in ([[SetFrameStrata SetToplevel SetMovable SetResizable SetClampedToScreen SetResizeBounds SetDontSavePosition EnableMouse EnableKeyboard RegisterForDrag RegisterForClicks StartMoving StopMovingOrSizing Raise SetJustifyH SetJustifyV SetWordWrap SetMaxLines SetSpacing SetShadowOffset SetShadowColor SetTexCoord SetBlendMode SetDesaturated SetRotation SetGradient SetAutoFocus SetNumeric SetTextInsets SetMultiLine SetCursorPosition HighlightText SetFocus ClearFocus SetOrientation SetValueStep SetObeyStepOnDrag SetHitRectInsets LockHighlight UnlockHighlight SetClipsChildren SetMaxLetters SetID SetSnapToPixelGrid SetTexelSnappingBias RegisterEvent UnregisterEvent SetScrollChild SetUserPlaced SetLooping SetFromAlpha SetToAlpha SetDuration SetMouseClickEnabled SetMouseMotionEnabled SetPushedTextOffset SetIgnoreParentAlpha SetIgnoreParentScale SetDefaultText SetAttribute SetPropagateKeyboardInput AddMaskTexture SetBorderBlendMode SetShown2 EnableMouseWheel SetCountInvisibleLetters CopyFontObject SetDrawLayer SetDisabledTexture SetTextScale SetMask SetNonBlocking SetParent SetNonSpaceWrap SetTextToFit SetSmoothing]]):gmatch("%S+") do proto.__generic[w]=true end
local n=0
function new(type_, name, parent, template)
	n=n+1
	local o = setmetatable({__id=n,__type=type_,__name=name,__parent=parent,__tpl=template,__log={},__kids={},__regions={},__scripts={},__shown=true,__w=100,__h=20,__alpha=1,__level=parent and (parent.__level or 0)+1 or 0,__by=TAINT or "ws"}, mt)
	order[#order+1]=o
	if name then _G[name]=o end
	return o
end
local function isRegion(o) return o.__type=="Texture" or o.__type=="FontString" end
local function frame(type_, name, parent, template)
	if type_=="DropdownButton" and not template then error("x") end
	local o = new(type_,name,parent,template)
	if parent then parent.__kids[#parent.__kids+1]=o end
	local save=TAINT; TAINT="blizz"
	if template then
		if template:find("UIPanelScrollFrameTemplate") then
			o.ScrollBar = frame("Slider",nil,o)
			o.ScrollBar.ScrollUpButton = frame("Button",nil,o.ScrollBar); o.ScrollBar.ScrollDownButton=frame("Button",nil,o.ScrollBar)
			for _,k in ipairs{"ScrollUpButton","ScrollDownButton"} do o.ScrollBar[k]:SetNormalTexture("x") end
			o.ScrollBar.__thumb = o.ScrollBar:CreateTexture()
		elseif template:find("UIPanelButtonTemplate") then
			for _,k in ipairs{"Left","Middle","Right"} do o[k]=o:CreateTexture() end
			o:SetHighlightTexture("hl"); o.Text=o:CreateFontString(); o.__fs=o.Text
		elseif template:find("PanelTabButton") then
			for _,k in ipairs{"Left","Middle","Right","LeftActive"} do o[k]=o:CreateTexture() end
			o.Text=o:CreateFontString(); o.__fs=o.Text
		elseif template:find("UICheckButton") then
			o:SetNormalTexture("n"); o:SetPushedTexture("p"); o:SetCheckedTexture("c"); o:SetHighlightTexture("h")
		elseif template:find("UIPanelCloseButton") then o:SetNormalTexture("n")
		elseif template:find("WowStyle1") then o.Background=o:CreateTexture(); o.Arrow=o:CreateTexture(); o.Text=o:CreateFontString(); o.__fs=o.Text; proto.__generic.SetupMenu=true; o.SetupMenu=function(self,f) self.__menu=f end o.__fs=o.Text
		elseif template:find("SearchBox") then for _,k in ipairs{"Left","Middle","Right","searchIcon"} do o[k]=o:CreateTexture() end
		elseif template:find("GlowBox") then for _,k in ipairs{"BG","ShadowTop","GlowTop"} do o[k]=o:CreateTexture() end
		end
	end
	TAINT=save
	return o
end
function proto.CreateTexture(self,nm,layer,inh,sub) local o=new("Texture",nm,self); o.__layer=layer; self.__regions[#self.__regions+1]=o; return o end
function proto.CreateFontString(self,nm,layer,inh) local o=new("FontString",nm,self,inh); self.__regions[#self.__regions+1]=o; return o end
function proto.CreateMaskTexture(self) return new("MaskTexture",nil,self) end
function proto.CreateAnimationGroup(self) return new("AnimationGroup",nil,self) end
function proto.CreateAnimation(self) return new("Animation",nil,self) end
function proto.GetRegions(self) return unpack(self.__regions) end
function proto.GetChildren(self) return unpack(self.__kids) end
function proto.GetParent(self) return self.__parent end
function proto.GetName(self) return self.__name end
function proto.GetObjectType(self) return self.__type end
function proto.IsObjectType(self,t) return self.__type==t or (t=="Button" and self.__type=="CheckButton") end
function proto.IsForbidden() return false end
local function setTex(key) return function(self,f) if f~="" or not self[key] then if not self[key] then self[key]=self:CreateTexture() end end self[key].__file=f end end
for _,k in ipairs{"Normal","Pushed","Highlight","Checked","DisabledChecked"} do proto["Set"..k.."Texture"]=setTex("__"..k); proto["Get"..k.."Texture"]=function(self) return self["__"..k] end end
proto.GetDisabledTexture=function() end
function proto.SetThumbTexture(self,t) self.__thumb=t end
function proto.GetThumbTexture(self) return self.__thumb end
function proto.SetTexture(self,f) self.__file=f end
function proto.SetAtlas(self,f) self.__file=f end
function proto.GetTexture(self) return self.__file end
function proto.SetColorTexture(self,r,g,b,a) self.__color={r,g,b,a}; self.__file=nil end
function proto.SetVertexColor(self,r,g,b,a) self.__vc={r,g,b,a} end
function proto.GetVertexColor(self) return unpack(self.__vc or {1,1,1,1}) end
function proto.SetTextColor(self,r,g,b,a) self.__tc={r,g,b,a} end
function proto.GetTextColor(self) return unpack(self.__tc or {1,1,1,1}) end
function proto.SetFont(self,...) self.__font={...} end
function proto.GetFont(self) return unpack(self.__font or {"F",12,""}) end
function proto.SetFontObject(self,f) self.__fo=f; self.__tc=nil end
function proto.GetFontObject(self) return type(self.__fo)=="table" and self.__fo or nil end
for _,k in ipairs{"Normal","Highlight","Disabled"} do proto["Set"..k.."FontObject"]=function(self,f) self["__f"..k]=f end end
function proto.SetText(self,t) if self.__fs then self.__fs.__text=t elseif self.__type=="Button" then self.__fs=self:CreateFontString(); self.__fs.__text=t end self.__text=t; local s=self.__scripts.OnTextChanged if s then s(self,false) end end
function proto.SetFormattedText(self,t) self.__text=t end
function proto.GetText(self) return self.__text or "" end
function proto.GetFontString(self) return self.__fs end
function proto.GetStringWidth(self) return 50 end
function proto.GetStringHeight(self) return 12 end
function proto.GetCursorPosition() return 0 end
function proto.SetSize(self,w,h) self.__w,self.__h=w,h end
function proto.SetWidth(self,w) self.__w=w end
function proto.SetHeight(self,h) self.__h=h end
function proto.GetWidth(self) return self.__w>1 and self.__w or 600 end
function proto.GetHeight(self) return self.__h end
function proto.GetSize(self) return self.__w,self.__h end
for _,k in ipairs{"ClearAllPoints","SetScale"} do proto[k]=function() end end
-- the client's rule: protected frames anchor only to frames
local function anchorCheck(self,rel) if self.__tpl=="SecureActionButtonTemplate" and type(rel)=="table" and (rel.__type=="Texture" or rel.__type=="FontString") then error("Cannot anchor protected frames to regions") end end
function proto.SetPoint(self,p,rel) anchorCheck(self,rel) end
function proto.SetAllPoints(self,rel) anchorCheck(self,rel) end
function proto.GetPoint() return "CENTER",nil,"CENTER",0,0 end
function proto.GetNumPoints() return 1 end
function proto.GetScale() return 1 end
function proto.GetEffectiveScale() return 1 end
function proto.GetLeft() return 10 end function proto.GetRight() return 900 end
function proto.GetTop() return 600 end function proto.GetBottom() return 10 end
function proto.SetAlpha(self,a) self.__alpha=a end function proto.GetAlpha(self) return self.__alpha end
function proto.SetFrameLevel(self,l) self.__level=l end function proto.GetFrameLevel(self) return self.__level end
function proto.GetFrameStrata() return "HIGH" end
local function fire(o,s,...) local f=o.__scripts[s] if f then f(o,...) end end
function proto.Show(self) local was=self.__shown self.__shown=true if not was then fire(self,"OnShow") end end
function proto.Hide(self) local was=self.__shown self.__shown=false if was then fire(self,"OnHide") end end
function proto.SetShown(self,s) if s then self:Show() else self:Hide() end end
function proto.IsShown(self) return self.__shown end
function proto.IsVisible(self) local o=self while o do if not o.__shown then return false end o=o.__parent end return true end
function proto.HasFocus() return false end
function proto.SetScript(self,s,f) self.__scripts[s]=f end
function proto.GetScript(self,s) return self.__scripts[s] end
function proto.HookScript(self,s,f) local old=self.__scripts[s] self.__scripts[s]=old and function(...) old(...) f(...) end or f end
function proto.SetEnabled(self,e) local w=self.__en~=false; self.__en=e and true or false; if w~=self.__en then fire(self,e and "OnEnable" or "OnDisable") end end
function proto.Enable(self) self:SetEnabled(true) end function proto.Disable(self) self:SetEnabled(false) end
function proto.IsEnabled(self) return self.__en~=false end
function proto.SetChecked(self,c) self.__ck=c end function proto.GetChecked(self) return self.__ck end
function proto.SetMinMaxValues(self,a,b) end function proto.SetValue(self,v) self.__v=v end function proto.GetValue(self) return self.__v or 0 end
function proto.GetVerticalScroll() return 0 end function proto.SetVerticalScroll() end function proto.GetVerticalScrollRange() return 0 end
function proto.IsMouseOver() return false end
function proto.SetAttribute(self,k,v) self.__attr=self.__attr or {} self.__attr[k]=v self.__log[#self.__log+1]="SetAttribute("..tostring(k)..","..tostring(v)..")" end
function proto.GetAttribute(self,k) return self.__attr and self.__attr[k] end
function proto.IsProtected(self) return self.__tpl=="SecureActionButtonTemplate" end
function proto.GetID() return 1 end
function proto.SetBackdrop(self,b) self.__bd=b end
local function bdc(k) return function(self,...) if not self.__bd then self.__log[#self.__log]=nil return end self[k]={...} end end
proto.SetBackdropColor=bdc("__bdc") proto.SetBackdropBorderColor=bdc("__bdb")

CreateFrame = frame
GetLocale=function() return "enUS" end
function proto.IsPlaying(self) return self.__playing end
function proto.Play(self) self.__playing=true end
function proto.Stop(self) self.__playing=false end
function proto.GetTextInsets() return 2,2,2,2 end
function proto.GetAtlas(self) return self.__atlas end
function proto.SetAtlas(self,a) self.__atlas=a self.__file=a end
function proto.GetDrawLayer() return "ARTWORK",0 end
function proto.SetDrawLayer() end
MenuStyleMixin={} function CreateFromMixins(m) local t={} for k,v in pairs(m) do t[k]=v end return t end
SOUNDKIT={IG_MAINMENU_OPTION_CHECKBOX_ON=1}
local function newDesc() local d={els={},inits={}}
	function d:AddInitializer(f) self.inits[#self.inits+1]=f end
	function d:EnumerateElementDescriptions() return ipairs(self.els) end
	local function add(kind,text) local e=newDesc() e.kind=kind e.text=text table.insert(d.els,e) return e end
	function d:CreateRadio(t,isSel,onSel) local e=add("radio",t) e.onSel=onSel return e end function d:CreateCheckbox(t) return add("check",t) end
	function d:CreateButton(t) return add("button",t) end function d:CreateTitle(t) return add("title",t) end
	function d:CreateDivider() return add("div") end function d.SetScrollMode() end function d.SetEnabled() end
	return d end
MENUS=0
local function runMenu(owner, root, style)
	MENUS=MENUS+1
	if style then local m=frame("Frame",nil,UIParent) m.AttachTexture=function(self) return self:CreateTexture() end style.Generate(m) assert(style.GetInset(m).left) end
	local function walk(d) for _,e in ipairs(d.els) do
		local b=frame(e.kind=="title" and "Frame" or "Button",nil,UIParent) b.AttachTexture=function(self) return self:CreateTexture() end
		b.fontString=b:CreateFontString() b.fontString.__text=e.text b.highlight=b:CreateTexture()
		if e.kind=="radio" or e.kind=="check" then b.leftTexture1=b:CreateTexture() b.leftTexture1.__atlas=e.kind=="radio" and "common-dropdown-tickradial" or "common-dropdown-ticksquare" b.leftTexture2=b:CreateTexture() end
		for _,f in ipairs(e.inits) do f(b,e,nil) end
		if style then STYLED=(STYLED or 0)+#e.inits end
		walk(e) end end
	walk(root)
end
MenuUtil={CreateRootMenuDescription=function(st) local d=newDesc() d.style=st return d end,
	CreateContextMenu=function(owner,gen) local d=newDesc() gen(owner,d) runMenu(owner,d,owner.menuMixin) end}
Menu={PopulateDescription=function(gen,owner,root) gen(owner,root) end,GetManager=function() return {OpenContextMenu=function(_,owner,root) runMenu(owner,root,root.style) return {} end} end}
proto.__generic.SetupMenu=nil

function proto.GetJustifyH(self) return "LEFT" end function proto.GetJustifyV(self) return "MIDDLE" end
function proto.GetFontObjectForAlphabet(self,a) return self end
FAMS=0
function CreateFontFamily(nm,m) assert(#m==5) for _,x in ipairs(m) do assert(x.file and x.height and x.flags and x.alphabet) end FAMS=FAMS+1 return new("Font",nm) end
function CreateFont(nm) return new("Font",nm) end
UIParent = frame("Frame","UIParent"); UIParent.__w,UIParent.__h=1920,1080
Minimap = frame("Frame","Minimap",UIParent)
DEFAULT_CHAT_FRAME = {AddMessage=function(_,m) if os.getenv("V") or m:find("fail") then print("CHAT",m) end end}
for _,k in ipairs{"GameFontNormal","GameFontNormalSmall","GameFontNormalLarge","GameFontHighlight","GameFontHighlightSmall","GameFontHighlightLarge","GameFontDisable","GameFontDisableSmall","ChatFontNormal"} do new("Font",k) end
UISpecialFrames={} StaticPopupDialogs={} SlashCmdList={}
POPUPS={}
function StaticPopup_Show(k,a,b,d) POPUPS[#POPUPS+1]=k POPUP_ARGS={a,b,d} end function StaticPopup_Hide(k) POPUPS[#POPUPS+1]="-"..k end
C_Timer={After=function(t,f) timers[#timers+1]=f end,NewTimer=function(t,f) local c={Cancel=function(s) s.x=true end} timers[#timers+1]=function() if not c.x then f() end end return c end,NewTicker=function() return {Cancel=function() end} end}
function FLUSH() for _=1,20 do local l=timers timers={} if #l==0 then break end for _,f in ipairs(l) do f() end end end
function PENDING() return #timers end
tinsert=table.insert wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
strsplit=function(d,str,n) local out,start={},1 while true do if n and #out==n-1 then out[#out+1]=str:sub(start) break end local i=str:find(d,start,true) if not i then out[#out+1]=str:sub(start) break end out[#out+1]=str:sub(start,i-1) start=i+#d end return unpack(out) end strtrim=function(s) return s end date=os.date time=function() return 1000000 end
date=function(f,t) return os.date("!"..f,t or 0) end
GetTime=function() return NOW end
GetCursorPosition=function() return 0,0 end
InCombatLockdown=function() return false end
GetBindingKey=function() end SetBinding=function() end SaveBindings=function() end GetCurrentBindingSet=function() return 1 end
IsInInstance=function() return false end GetInstanceInfo=function() return "x","none" end
GetRealZoneText=function() return "Z" end GetZoneText=GetRealZoneText GetSubZoneText=GetRealZoneText GetMinimapZoneText=GetRealZoneText
UnitName=function() return "Me" end IsInGroup=function() return false end IsInRaid=IsInGroup UnitExists=IsInGroup IsInGuild=IsInGroup
IsControlKeyDown=IsInGroup IsShiftKeyDown=IsInGroup IsAltKeyDown=IsInGroup
GetChatWindowInfo=function() end
C_AddOns={GetAddOnMetadata=function() return "0.2" end}
local HARNESS_PLUGIN=os.getenv("PLUGIN") and os.getenv("PLUGIN"):match("([^/]+)/*$")
C_AddOns.IsAddOnLoaded=function(a) return a=="WorthPreparing" or a==HARNESS_PLUGIN end
C_AddOns.DoesAddOnExist=function(a) return a=="WorthPreparing" or a==HARNESS_PLUGIN end
C_ChatInfo={InChatMessagingLockdown=function() return false end,SendChatMessage=function() end}
ChatTypeInfo=setmetatable({},{__index=function() return {r=1,g=1,b=1} end})
PlaySound=function() end PlaySoundFile=PlaySound
bit=bit or {band=function(a,b) return 0 end,bor=function() return 0 end,rshift=function() return 0 end,lshift=function() return 0 end}
function hooksecurefunc(t,k,f) if type(t)=="string" then local o,g=_G[t],k _G[t]=function(...) local r=o(...) g(...) return r end else local o=t[k] rawset(t,k,function(...) local r=o(...) f(...) return r end) end end
function PanelTemplates_SetNumTabs() end
function PanelTemplates_SetTab(f,i) f.selectedTab=i end
function PanelTemplates_UpdateTabs() end
function PanelTemplates_GetSelectedTab(f) return f.selectedTab end
geterrorhandler=function() return function(e) print("ERROR",e) ERRORS=(ERRORS or 0)+1 end end
STANDARD_TEXT_FONT="F"
ReloadUI=function() end

-- Worth Collecting ------------------------------------------------------------------------------------
local ROOT = (arg[0]:match("^(.*)/Tools/") or ".") .. "/"
proto.__generic.UnregisterAllEvents = true
proto.GetShadowOffset = function() return 1, -1 end
proto.SetFrameStrata = function(self, s) self.__strata = s end
proto.GetFrameStrata = function(self) return self.__strata or "MEDIUM" end
C_Ping = {}
tContains=function(t,v) for _,x in ipairs(t) do if x==v then return true end end return false end
FACTION = os.getenv("FACTION") or "Horde"
DONE = {}
UnitLevel=function() return 30 end
UnitFactionGroup=function() return FACTION end
UnitClass=function() return "C", "WARRIOR", 1 end
UnitGUID=function() return "Player-1-0001" end
GetRealmName=function() return "R" end
GetBuildInfo=function() return "1.60.1", "70755" end
issecretvalue=function() return false end
C_QuestLog={IsQuestFlaggedCompleted=function(id) return DONE[id]==true end}
C_Map={GetBestMapForUnit=function() return 1458 end,GetPlayerMapPosition=function() return {x=0.5,y=0.5} end,
	GetWorldPosFromMapPos=function(map,pos) return 1,{x=map*10+pos.x*1000,y=pos.y*1000} end,
	GetMapInfo=function(m) return {name="Map"..m} end,CanSetUserWaypointOnMap=function() return true end,
	SetUserWaypoint=function(p) WAYPOINT=p end,GetUserWaypoint=function() return WAYPOINT end,ClearUserWaypoint=function() WAYPOINT=nil end}
CreateVector2D=function(x,y) return {x=x,y=y} end
UiMapPoint={CreateFromCoordinates=function(m,x,y) return {uiMapID=m,position={x=x,y=y}} end}
C_SuperTrack={SetSuperTrackedUserWaypoint=function() end}
OpenWorldMap=function() end
-- one owned mount (Black Stallion, spell 470), the slime pet missing, no toys
C_MountJournal={GetMountIDs=function() return {1} end,
	GetMountInfoByID=function(id) return "Black Stallion",470,1,false,true,0,false,false,nil,false,true,1 end}
C_PetJournal={GetNumCollectedInfo=function(sp) return 0, 3 end}
PlayerHasToy=function() return false end
BAGS={[280612]=1}
C_Item={GetItemCount=function(id) return BAGS[id] or 0 end}
GetCVarBool=function() return false end

local function ev(e,...) for _,o in ipairs({unpack(order)}) do local reg=false for _,l in ipairs(o.__log) do if l=="RegisterEvent("..e..")" then reg=true end end if reg and o.__scripts.OnEvent then o.__scripts.OnEvent(o,e,...) end end end
local ns = {}
for line in io.lines(ROOT.."WorthCollecting.toc") do
	if line:match("%.lua%s*$") then
		local f = line:gsub("%s+$",""):gsub("\\","/")
		assert(loadfile(ROOT..f))("WorthCollecting", ns)
	end
end
ev("ADDON_LOADED","WorthCollecting")
ev("PLAYER_LOGIN") FLUSH()

local failures, checks = 0, 0
local function check(cond, what) checks=checks+1 if not cond then failures=failures+1 print("FAIL: "..what) end end
local function shownRows() local n=0 for _,o in ipairs(order) do if o.entry and o.__shown then n=n+1 end end return n end
local function text(fs) return fs and fs.__text or "" end

check(WorthCollectingDB and WorthCollectingDB.settings and WorthCollectingDB.settings.minimapIcon, "saved settings filled in")
check(_G.WorthCollectingMinimapButton ~= nil, "minimap button made")
SlashCmdList.WORTHCOLLECTING("") FLUSH()
local main = _G.WorthCollectingMainWindow
check(main and main.__shown, "slash opens the main window")
check(not ERRORS, "tabs built without errors: "..tostring(ERRORS))
local tabNames = {}
for i=1,3 do local t=_G["WorthCollectingFrameTab"..i] tabNames[#tabNames+1]=t and t.__fs and t.__fs.__text or (t and t.__text) or "?" end
check(table.concat(tabNames,",")=="Collection,Options,About", "tabs: "..table.concat(tabNames,","))
local missing = shownRows()
check(missing > 200, "missing list has most collectibles: "..missing)
local horse
for _,o in ipairs(order) do if o.entry and o.entry.id==2411 and o.__shown then horse=o end end
check(horse == nil, "owned Black Stallion hidden under Missing")
check(text(main.footer):find("^Have %d+ of %d+%. Showing %d+%.$"), "footer counts: "..text(main.footer))
-- search
local search
for _,o in ipairs(order) do if o.placeholder and o.clear then search=o end end
local function find(t) search:SetText(t) search.__scripts.OnTextChanged(search) FLUSH() return shownRows() end
check(find("slime")==1, "search slime finds 1, got "..shownRows())
check(find("undercity")>=1, "search matches zones")
check(find("black stallion")==1, "search finds owned items too")
check(find("zzzz")==0, "nonsense search finds nothing")
local empty
for _,o in ipairs(order) do if o.text and o.text.__text and o.text.__text:find("^Nothing matches") then empty=o end end
check(empty and empty.__shown, "empty state shown")
empty.__scripts.OnClick(empty) FLUSH()
check(search:GetText()=="" and WorthCollectingDB.settings.listHave=="all" and shownRows()>missing, "empty state clears filters")
WorthCollectingDB.settings.listHave="missing" ns.RefreshAll() FLUSH()

-- detail pane
ns.SelectItem(275682) FLUSH()
local guideMe, stepRows = nil, {}
for _,o in ipairs(order) do
	if o.__fs and o.__fs.__text=="Guide Me" then guideMe=o end
	if o.stepIndex and o.__shown then stepRows[#stepRows+1]=o end
end
check(#stepRows>=4, "detail lists the slime's steps: "..#stepRows)
local headerTexts = {}
for _,o in ipairs(order) do if o.__text and o.__shown ~= false then headerTexts[o.__text]=true end end
local verdict = FACTION=="Horde" and "You don't have this yet" or "Horde only: this character can't get it"
check(headerTexts["Excitable Slime"] and headerTexts[verdict], "detail header names it and says: "..verdict)

-- guide
guideMe.__scripts.OnClick(guideMe) FLUSH()
local gw = _G.WorthCollectingGuideWindow
local findB, act = _G.WorthCollectingFindButton, _G.WorthCollectingActionButton
check(gw and gw.__shown, "Guide Me opens the guide window")
local m1 = findB:GetAttribute("macrotext1") or ""
check(m1:find("/targetexact Boyle",1,true), "step 1 Find targets Boyle")
check(m1:find("/tm [@target,exists] !1\n/ping [@target,exists] 5",1,true), "Find marks with a star and sends the plain ping: "..m1)
WorthCollectingDB.settings.findMarker, WorthCollectingDB.settings.findPing = 0, false ns.RefreshGuide()
local m0 = findB:GetAttribute("macrotext1") or ""
check(m0 == "/cleartarget\n/targetexact Boyle", "marker and ping can be turned off: "..m0)
WorthCollectingDB.settings.findMarker, WorthCollectingDB.settings.findPing = 1, true ns.RefreshGuide()
check(not act.__shown, "no action on step 1")
check(WAYPOINT and WAYPOINT.uiMapID==1458, "step 1 sets a waypoint in Undercity")
local inSpecial = 0 for _,n in ipairs(UISpecialFrames) do if n=="WorthCollectingGuideWindow" then inSpecial=inSpecial+1 end end
check(inSpecial==0, "Escape doesn't close the guide window")
check(gw.__strata=="MEDIUM", "guide window under dialogs")
local nextB
for _,o in ipairs(order) do if o.__parent==gw and o.__fs and o.__fs.__text=="Next" then nextB=o end end
nextB.__scripts.OnClick(nextB) nextB.__scripts.OnClick(nextB) FLUSH()
check(act.__shown and act:GetAttribute("macrotext1")=="/targetexact Excitable Slime\n/dance", "step 3 action dances at the slime")
check(findB.__shown and (findB:GetAttribute("macrotext1") or ""):find("Excitable Slime",1,true), "Find on the dance step")
local status
for _,o in ipairs(order) do if o.__text=="Guide is on step 3 of "..#stepRows then status=o end end
check(status, "detail says which step the guide is on")
-- combat: secure changes wait
InCombatLockdown=function() return true end
nextB.__scripts.OnClick(nextB)
check(act:GetAttribute("macrotext1")=="/targetexact Excitable Slime\n/dance", "combat: action kept")
InCombatLockdown=function() return false end
ev("PLAYER_REGEN_ENABLED")
check(not act.__shown, "after combat: step 4 applied")
local savedStep = WorthCollectingDB.characters["Player-1-0001"].steps[275682]
check(savedStep==4, "progress saved per character GUID: "..tostring(savedStep))
-- a step row opens the guide there
stepRows[2].__scripts.OnClick(stepRows[2]) FLUSH()
check(WorthCollectingDB.characters["Player-1-0001"].steps[275682]==2, "clicking a step opens the guide on it")
check(PENDING()==0, "nothing keeps refreshing while the guide is open: "..PENDING().." timers")
-- moving on by itself
local function stepNow() return WorthCollectingDB.characters["Player-1-0001"].steps[275682] end
local slimeNpc = ns.Data.NpcByName("Excitable Slime")
check(slimeNpc ~= nil, "the dance step's slime has an NPC ID")
stepRows[1].__scripts.OnClick(stepRows[1]) FLUSH()
check(stepNow()==1, "back on the buy step")
BAGS[278265]=1 ev("BAG_UPDATE_DELAYED") FLUSH()
check(stepNow()==2, "sludge in your bags moves the guide to finding the slime: "..tostring(stepNow()))
local realGUID, realName = UnitGUID, UnitName
UnitGUID=function(u) if u=="target" then return "Creature-0-1-2-3-"..slimeNpc.."-0000AAAA" end return "Player-1-0001" end
UnitName=function(u) return u=="target" and "Excitable Slime" or "Me" end
ev("PLAYER_TARGET_CHANGED") FLUSH()
check(stepNow()==3, "targeting a slime moves on to dancing: "..tostring(stepNow()))
UnitGUID, UnitName = realGUID, realName
ev("CHAT_MSG_MONSTER_EMOTE", "Boyle sighs.", "Boyle", "", "", "", "", 0, 0, "", 0, 0, "Creature-0-1-2-3-1-0000BBBB") FLUSH()
check(stepNow()==3, "someone else's chat doesn't count")
ev("CHAT_MSG_MONSTER_EMOTE", "%s wobbles.", "Excitable Slime", "", "", "", "", 0, 0, "", 0, 0, "Creature-0-1-2-3-"..slimeNpc.."-0000AAAA") FLUSH()
check(stepNow()==3, "other slime chatter doesn't count once the note names the words")
ev("CHAT_MSG_MONSTER_EMOTE", "%s wriggles in place while facing you. Maybe you should inspect it?", "Excitable Slime", "", "", "", "", 0, 0, "", 0, 0, "Creature-0-1-2-3-"..slimeNpc.."-0000AAAA") FLUSH()
check(stepNow()==4, "the slime emoting back moves on to the quest: "..tostring(stepNow()))
check(ns.Debug.Report():find("wriggles in place",1,true), "the slime's line is in the debug report for curators")
stepRows[1].__scripts.OnClick(stepRows[1]) FLUSH()
ev("BAG_UPDATE_DELAYED") FLUSH()
check(stepNow()==1, "going back by hand stays put on a done step")
check(PENDING()==0, "no refresh loop after moving on")
BAGS[278265]=nil
-- curated done
local g = ns.Steps.Build(275682)
check(ns.Progress.Checks(g.steps[1]).item==278265 and ns.Progress.Checks(g.steps[2]).target==true, "default checks: bags, target")
check(ns.Progress.Checks(g.steps[3]).heard=="wriggles in place", "the slime note's done replaces the default chat check")
local saved = ns.Notes[275682].steps[3].done
ns.Notes[275682].steps[3].done = nil
check(ns.Progress.Checks(ns.Steps.Build(275682).steps[3]).heard==true, "without it, any line from the slime counts")
ns.Notes[275682].steps[3].done = saved
-- getting it closes the guide
local petCount = 0
C_PetJournal.GetNumCollectedInfo=function() return petCount, 3 end
local printed = {}
local realPrint = print
print=function(...) printed[#printed+1]=table.concat({...}," ") end
check(gw.__shown, "guide open before learning the pet")
petCount = 1 ev("NEW_PET_ADDED") FLUSH()
print = realPrint
check(not gw.__shown, "learning the pet closes the guide")
check(table.concat(printed,"\n"):find("Excitable Slime: you have it now. Guide finished.",1,true), "and says so in chat")
check(WorthCollectingDB.characters["Player-1-0001"].steps[275682]==nil, "and forgets where it was")
check(WAYPOINT==nil, "and clears its waypoint")
ns.ShowGuide(275682) FLUSH() ev("NEW_PET_ADDED") FLUSH()
check(gw.__shown, "a guide opened for something you have stays open")
petCount = 0
gw:Hide()
ns.ShowGuide(275682) FLUSH()
InCombatLockdown=function() return true end
petCount = 1 ev("NEW_PET_ADDED") FLUSH()
check(gw.__shown, "combat: stays open")
InCombatLockdown=function() return false end
ev("PLAYER_REGEN_ENABLED") FLUSH()
check(not gw.__shown, "closes once combat ends")
petCount = 0
C_PetJournal.GetNumCollectedInfo=function(sp) return 0, 3 end
-- ownership
check(ns.Ownership.State(280612).have==true, "torch in bags counts as owned")
check(ns.Ownership.State(2411).have==true and ns.Ownership.State(2411).usable==true, "mount owned and rideable")
check(ns.Ownership.State(275682).have==false, "slime pet missing")
-- closing clears our waypoint
gw:Hide()
check(WAYPOINT==nil, "closing the guide clears its waypoint")
-- combat open waits
InCombatLockdown=function() return true end
ns.ShowGuide(280612)
check(not gw.__shown, "combat: guide doesn't open")
InCombatLockdown=function() return false end
ev("PLAYER_REGEN_ENABLED")
check(gw.__shown, "opens after combat")
-- finished quests move the start on
DONE[97583]=true WorthCollectingDB.characters["Player-1-0001"].steps[275682]=nil
ns.ShowGuide(275682)
check(WorthCollectingDB.characters["Player-1-0001"].steps[275682]==#stepRows, "slime done: opens on the last step")
DONE[97583]=nil
-- a step with no place says so, or what the note says
ns.SelectItem(19450) FLUSH()
local function rowTexts() local t = {} for _,o in ipairs(order) do if o.stepIndex and o.__shown and o.text then t[#t+1]=o.text.__text or "" end end return t end
local jt = rowTexts()
check(jt[1] and jt[1]:find("Inside Blackrock Depths, entrance in Map1427 or Map1428",1,true)
	and jt[1]:find("Behind the bar in the Grim Guzzler",1,true), "Jubling buy step says which dungeon, its entrances, and the note's where: "..tostring(jt[1]))
-- a way you can get to beats one you can't: Deathcharger's drop over the placeholder vendor
ns.SelectItem(13335) FLUSH()
local dc = ns.Steps.Build(13335)
check(dc.way.kind == "drop" and dc.steps[1].who.name == "Baron Rivendare", "Deathcharger's main way is Rivendare's drop")
local otherRow
for _,o in ipairs(order) do if o.__shown and o.text and o.text.__text and o.text.__text:find("^Vendor") then otherRow=o end end
check(otherRow and otherRow.text.__text:find("Location not known yet",1,true), "the vendor with no place says so: "..tostring(otherRow and otherRow.text.__text))
local dcText = select(2, ns.StepText(dc.steps[1]))
check(dcText and dcText:find("0.02% drop chance",1,true), "a 2-in-10000 drop says 0.02%: "..tostring(dcText))
ns.ShowGuide(19450) FLUSH()
check(WAYPOINT and (WAYPOINT.uiMapID==1427 or WAYPOINT.uiMapID==1428), "the guide's waypoint goes to the dungeon entrance")
local whereFs
for _,o in ipairs(order) do if o.__parent==gw and o.__text and o.__text:find("^Inside Blackrock Depths") then whereFs=o end end
check(whereFs and whereFs.__text:find("entrance in",1,true), "guide window says inside Blackrock Depths, entrance in: "..tostring(whereFs and whereFs.__text))
gw:Hide()
-- toys show their Use: and flavor text, mounts nothing
ns.SelectItem(18660) FLUSH()
local desc
for _,o in ipairs(order) do if o.__shown and o.__text and o.__text:find("^|cff1eff00Use:") then desc=o end end
check(desc and desc.__parent.guide ~= nil, "the description sits in the header")
check(desc and desc.__text:find("Enlarges the entire world",1,true) and desc.__text:find("Gnomish Technology",1,true), "World Enlarger shows its Use: line and flavor: "..tostring(desc and desc.__text))
ns.SelectItem(13335) FLUSH()
check(not (desc and desc.__shown), "a mount with no text shows none")
-- steps are numbered, not bulleted
ns.SelectItem(275682) FLUSH()
local nums = {}
for _,o in ipairs(order) do if o.stepIndex and o.__shown and o.num then nums[#nums+1] = (o.num.__shown and o.num.__text or "") .. (o.dot.__shown and "dot" or "") end end
check(nums[1] == "1." and nums[2] == "2." and #nums >= 3, "the slime's steps read 1., 2., ...: "..table.concat(nums, " "))
-- /wcollect here: map and coordinates ready to paste
check(ns.HereLine() == "map = 1458, at = { 50.0, 50.0 },", "here line: "..tostring(ns.HereLine()))
local before = #POPUPS
ns.kit.onSlash("here")
check(POPUPS[before+1] == "WorthCollecting_COPY" and StaticPopupDialogs.WorthCollecting_COPY.hasEditBox and POPUP_ARGS[3] == ns.HereLine(), "/wcollect here opens a copy box")
-- Wowhead button: Forever item link in the copy box
local wh
for _,o in ipairs(order) do if o.__fs and o.__fs.__text=="Wowhead" then wh=o end end
before = #POPUPS
wh.__scripts.OnClick(wh)
check(POPUPS[before+1] == "WorthCollecting_COPY" and POPUP_ARGS[3] == "https://www.wowhead.com/forever/item=275682", "Wowhead button copies the slime's Forever link: "..tostring(POPUP_ARGS and POPUP_ARGS[3]))
-- done checks for made steps
local sqg = ns.Steps.Build(4401)
check(ns.Progress.Checks(sqg.steps[#sqg.steps]).item==4401 and ns.Progress.Checks(sqg.steps[#sqg.steps-1]).known==3928, "craft step: done with the item, recipe step: done once learned")
-- a promotion stays out of Missing and the counts
WorthCollectingDB.settings.listHave, WorthCollectingDB.settings.listKind = "missing", "all"
ns.SelectItem(nil) ns.RefreshAll() FLUSH()
local before = shownRows()
local footBefore = text(main.footer)
ns.Notes[288185] = { source = "promo" }
ns.ForgetEntries() ns.RefreshAll() FLUSH()
check(shownRows() == before - 1, "a promotion leaves the Missing list: "..before.." -> "..shownRows())
local hb, tb = footBefore:match("Have (%d+) of (%d+)")
local ha, ta = text(main.footer):match("Have (%d+) of (%d+)")
check(tonumber(ta) == tonumber(tb) - 1 and ha == hb, "and the total: "..footBefore.." -> "..text(main.footer))
local short, long = ns.Verdict(288185)
check(short == "Promotion" and long:find("Not yet confirmed",1,true), "it says Promotion, not yet confirmed: "..tostring(long))
ns.Notes[288185].verified = { who = "test", when = "2026-12-13" }
check(not select(2, ns.Verdict(288185)):find("Not yet confirmed",1,true), "verified, it's confirmed")
local m1, t1 = ns.MissingCounts()
ns.Notes[288185] = nil ns.ForgetEntries() ns.RefreshAll() FLUSH()
local m2, t2 = ns.MissingCounts()
check(m1 == m2 - 1 and t1 == t2 - 1, "minimap counts leave it out too")
-- a promotion with quest data: no guide, its quests still listed under other ways
local zl = ns.Steps.Build(13582)
check(zl.way == nil and #zl.steps == 0 and #zl.ways > 0, "Zergling Leash: promotion, no steps, the Welcome! quests kept as other ways")
check(ns.Verdict(13582) == "Promotion", "Zergling Leash says Promotion")
check(ns.Verdict(280614) == "Shop", "Pachimari says Shop")
ns.SelectItem(280614) FLUSH()
local howRow
for _,o in ipairs(order) do if o.stepIndex == nil and o.__shown and o.name and o.name.__text and o.name.__text:find("^Comes with the Skyborne Epic Pack") then howRow = o end end
check(howRow, "a Shop note's how text shows where the steps would be")
-- the Sources filter
WorthCollectingDB.settings.listHave, WorthCollectingDB.settings.listKind = "all", "all"
ns.RefreshAll() FLUSH()
local allRows = shownRows()
WorthCollectingDB.settings.listSourcesHidden.vendor = true ns.RefreshAll() FLUSH()
local notBought = shownRows()
local anyVendor = false
for _,o in ipairs(order) do if o.entry and o.__shown and o.entry.group == "vendor" then anyVendor = true end end
check(notBought < allRows and not anyVendor, "unticking Buying it hides what's bought: "..allRows.." -> "..notBought)
local srcDrop
for _,o in ipairs(order) do if o.__menu and o.__text == "Not bought" then srcDrop = o end end
check(srcDrop, "the Sources dropdown says Not bought")
search:SetText("black stallion") search.__scripts.OnTextChanged(search) FLUSH()
check(shownRows()==0, "a search still honours the Sources filter")
search:SetText("") search.__scripts.OnTextChanged(search) FLUSH()
wipe(WorthCollectingDB.settings.listSourcesHidden)
WorthCollectingDB.settings.listHave = "missing" ns.RefreshAll() FLUSH()
-- other tabs
ns.SelectMainTab("options") FLUSH()
local opt = {}
for _,o in ipairs(order) do if o.__text then opt[o.__text]=true end end
check(opt["General"] and opt["Guide"] and opt["Danger Zone"] and opt["Waypoints through"] and opt["Find marks it with"] and opt["Find pings it"], "Options has General, Guide (with Find settings), Danger Zone")
check(opt["Patch Notes"] and opt["Credits"], "About has credits and patch notes")
-- debug report
local report = ns.Debug.Report()
check(report:find("== Collection ==",1,true) and report:find("Find macro: /cleartarget",1,true), "debug report has sections")
if os.getenv("V") then print(report) end
print(("%d UI checks, %d failed%s"):format(checks, failures, ERRORS and (", "..ERRORS.." errors") or ""))
os.exit(failures==0 and 0 or 1)

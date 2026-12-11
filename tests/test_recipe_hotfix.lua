-- Local mock tests only; no live WoW calls.
local dir=arg[1] or 'Goldonos'; local n=0
local function check(x,label) assert(x,label); n=n+1; print('PASS '..label) end
local frames={}; local methods={}
function methods:RegisterEvent(e) self.event=e end
function methods:SetScript(e,f) self[e]=f end
function methods:UnregisterEvent() self.event=nil end
function CreateFrame() local f=setmetatable({},{__index=methods}); frames[#frames+1]=f; return f end
SlashCmdList={}; local clock=1796990000; local secret={}; local combat=false; local build='71346'; local shown=true; local linked=false; local region=3; local surname='Tester'; local child=202; local base=202; local ids={101,102,103}; local calls={base=0,list=0,detail=0,skill=0,prohibited=0}; local learned={[101]=true,[102]=true}; local wrong={}; local change=false; local failBag=false
function GetBuildInfo() return '1.60.1',build,'Dec 9 2026',16001 end
function issecretvalue(v) return v==secret end
function InCombatLockdown() return combat end
function GetServerTime() return clock end
function UnitNameUnmodified(u) assert(u=='player'); return 'Alpha',surname end
function GetCurrentRegion() return region end
function UnitFactionGroup(u) assert(u=='player'); return 'Alliance' end
function UnitLevel(u) assert(u=='player'); return 54 end
function GetMoney() return 123456 end
function GetProfessions() return 1,2,nil,nil,nil end
function GetProfessionInfo(i) if i==1 then return 'Engineering',nil,250,300,nil,nil,202 else return 'Mining',nil,230,300,nil,nil,186 end end
local function prohibited() calls.prohibited=calls.prohibited+1; error('prohibited') end
GetRealmName=prohibited; GetRealmID=prohibited; GetNormalizedRealmName=prohibited; UnitName=prohibited; GetInboxInvoiceInfo=prohibited; C_AuctionHouse={SendSearchQuery=prohibited,ReplicateItems=prohibited}
C_Container={GetContainerNumSlots=function(b) return b==0 and 3 or 0 end,GetContainerItemInfo=function(b,s) if failBag then return secret end; if s<3 then return {itemID=123,stackCount=s,itemName='Solid Stone'} end end}
ProfessionsFrame={IsShown=function() return shown end}
C_TradeSkillUI={IsTradeSkillLinked=function() return linked end,IsTradeSkillGuild=function() return false end,IsNPCCrafting=function() return false end,IsRuneforging=function() return false end,IsDataSourceChanging=function() return false end,
 GetChildProfessionInfo=function() return {professionID=child,professionName='Engineering'} end,
 GetBaseProfessionInfo=function() calls.base=calls.base+1; return {professionID=base,professionName='Engineering'} end,
 GetProfessionSpells=prohibited,GetAllRecipeIDs=prohibited,
 GetFilteredRecipeIDs=function() calls.list=calls.list+1; return ids end,
 IsRecipeInSkillLine=function(id,p) calls.skill=calls.skill+1; return not wrong[id] end,
 GetRecipeInfo=function(id) calls.detail=calls.detail+1; if change then child=186 end; return {learned=not not learned[id],name='Recipe '..id} end}
GoldonosDB={schema=1,loads=4}; local G={}; assert(loadfile(dir..'/Core.lua'))('Goldonos',G); assert(loadfile(dir..'/Tracker.lua'))('Goldonos',G)
for _,f in ipairs(frames) do f.OnEvent(f,'ADDON_LOADED','Goldonos') end
check(GoldonosDB.loads==5 and GoldonosTrackerDB.schema==1,'prior counter and tracker schema retained')
local cap=G.trackerCapture; local codec=G.trackerCodec
local function step(f) clock=clock+5; return pcall(f) end
local function row(kind,id) for _,v in pairs(GoldonosTrackerDB.rows) do local _,_,t=codec.parse(v); if t[1]==kind and (not id or t[6]==tostring(id)) then return t end end end
local function snapshot() return codec.export(GoldonosTrackerDB.rows) end
local function fails(f,msg) local ok,e=step(f); return not ok and tostring(e):find(msg,1,true)~=nil end
check(calls.list==0 and calls.detail==0,'no automatic reads on load')
shown=false; local ok,msg=step(cap.all); check(ok and msg:find('Character: PASS',1,true) and msg:find('Skills: PASS',1,true) and msg:find('Bags: PASS',1,true),'closed profession Capture All retains other modules')
check(row('C')[2]=='Alpha Tester' and row('C')[3]=='Region:3' and row('C')[7]=='123456','realmless identity and copper')
check(row('S')[7]=='Engineering' and row('B')[7]=='3','skills and aggregated bags regression')
check(calls.list==0 and fails(cap.recipes,'Open your own profession first'),'closed profession refuses before recipe list')
shown=true; check(step(cap.recipes) and row('R',202)[8]=='1','learned only and skipped count')
check(calls.base==0,'valid child does not require base')
local previous=snapshot(); child=0; check(step(cap.recipes) and row('R',202)~=nil and calls.base==2,'zero child falls back to positive base before and after')
child=0; base=0; check(fails(cap.recipes,'Base profession ID: invalid number'),'zero base also refuses')
child=secret; check(fails(cap.recipes,'Child profession ID: restricted'),'restricted child refuses')
child=202; base=0; ids={[10]=101,[400]=102,[999]=103}; check(step(cap.recipes),'sparse numeric indexes accepted within count cap')
ids={101,101,102}; local d=calls.detail; check(step(cap.recipes) and calls.detail-d==2,'duplicate IDs read once')
ids={101,102,103}; wrong[103]=true; d=calls.detail; check(step(cap.recipes) and calls.detail-d==2,'out-of-skill recipe not read'); wrong={}
previous=snapshot(); ids={101}; check(fails(cap.recipes,'Filtered list misses saved recipes') and snapshot()==previous,'partial narrower filter cannot erase prior recipes')
ids={}; check(fails(cap.recipes,'No visible recipes'),'empty list diagnosed')
ids={101,0}; d=calls.detail; check(fails(cap.recipes,'Recipe spell ID: invalid number') and calls.detail==d,'bad recipe ID refuses before detail reads')
ids={}; for i=1,251 do ids[i]=i end; d=calls.detail; check(fails(cap.recipes,'Recipe cap exceeded') and calls.detail==d,'250 cap retained before detail reads')
ids={101,102}; linked=true; local l=calls.list; check(fails(cap.recipes,'Profession source not confirmed') and calls.list==l,'linked guard fails before list'); linked=false
local list=C_TradeSkillUI.GetFilteredRecipeIDs; C_TradeSkillUI.GetFilteredRecipeIDs=nil; check(fails(cap.recipes,'Visible recipe list API unavailable'),'missing list API fails closed'); C_TradeSkillUI.GetFilteredRecipeIDs=list
previous=snapshot(); change=true; check(fails(cap.recipes,'Profession changed during capture') and snapshot()==previous,'changed profession cannot commit'); change=false; child=202
combat=true; l=calls.list; check(fails(cap.recipes,'Unavailable in combat') and calls.list==l,'combat guard retained'); combat=false
build='99999'; check(fails(cap.recipes,'Client build not audited'),'build gate retained'); build='71346'
failBag=true; ok,msg=step(cap.all); check(ok and msg:find('Bags: SKIP/FAIL',1,true) and msg:find('Recipes: PASS',1,true),'module failure does not block recipes'); failBag=false
check(not pcall(cap.all),'shared cooldown retained')
local ex=snapshot(); check(codec.export(codec.decode(ex))==ex and codec.export(codec.merge(codec.decode(ex),codec.decode(ex)))==ex,'sync roundtrip and idempotence')
check(codec.decode(ex..'x')==nil,'corrupt sync refused')
check(calls.prohibited==0,'no realm, old recipe enumeration, AH or mail calls')
print(n..' tests passed in '.._VERSION..'; simulated API only')

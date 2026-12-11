local dir=arg[1] or 'Goldonos'; local n=0
local function check(x,label) assert(x,label); n=n+1; print('PASS '..label) end
local frames, calls={},0; local clock=1796990000; local combat=false; local build='71346'; local name='Alpha'; local linked=false; local shown=true; local restricted={}
local fonts={}; local methods={}; local function widget() return setmetatable({scripts={}},{__index=methods}) end
for _,k in ipairs({'SetSize','SetPoint','SetFrameStrata','EnableMouse','SetMovable','RegisterForDrag','StartMoving','StopMovingOrSizing','SetAllPoints','SetColorTexture','SetWidth','SetJustifyH','SetJustifyV','SetAutoFocus','ClearFocus','HighlightText','SetMultiLine','SetFontObject','SetMaxLetters','SetScrollChild','SetCursorPosition','SetFocus'}) do methods[k]=function() end end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:RegisterEvent(event) self.event=event end
function methods:UnregisterEvent() self.event=nil end
function methods:SetText(s) self.text=s end
function methods:GetText() return self.text end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:CreateTexture() return widget() end
function methods:CreateFontString() local f=widget(); fonts[#fonts+1]=f; return f end
function CreateFrame(kind,_,parent,template) local f=widget(); f.kind=kind; f.template=template; frames[#frames+1]=f; return f end
UIParent=widget(); GameFontHighlightSmall=widget(); SlashCmdList={}
function GetBuildInfo() return '1.60.1',build,'Dec 9 2026',16001 end
function issecretvalue(v) return v==restricted end
function InCombatLockdown() return combat end
function GetServerTime() return clock end
local surname='Tester'; local region=2; local identityCalls=0
function UnitNameUnmodified(unit) assert(unit=='player'); identityCalls=identityCalls+1; return name,surname end
function GetCurrentRegion() return region end
function GetRealmName() calls=calls+1; error('Realm API must not be used') end
GetNormalizedRealmName=GetRealmName; GetRealmID=GetRealmName; UnitName=GetRealmName
function UnitFactionGroup(unit) assert(unit=='player'); return 'Alliance' end
function UnitLevel(unit) assert(unit=='player'); return 60 end
function GetMoney() return 123456 end
function GetProfessions() return 1,2,nil,4,5 end
function GetProfessionInfo(i) local p=({[1]={'Engineering',250,300,202},[2]={'Mining',230,300,186},[4]={'Fishing',100,150,356},[5]={'Cooking',150,225,185}})[i]; return p[1],nil,p[2],p[3],nil,nil,p[4] end
ProfessionsFrame={IsShown=function() return shown end}
local function forbidden() calls=calls+1; error('Forbidden call') end
C_AuctionHouse={SendSearchQuery=forbidden,ReplicateItems=forbidden}; C_Item={GetItemInfo=forbidden}; GetInboxInvoiceInfo=forbidden
local recipesRead=0; local known={101,102,103}; local guardCalls=0
C_TradeSkillUI={GetAllRecipeIDs=forbidden,IsTradeSkillLinked=function() guardCalls=guardCalls+1; return linked end,IsTradeSkillGuild=function() return false end,IsNPCCrafting=function() return false end,IsRuneforging=function() return false end,IsDataSourceChanging=function() return false end,GetBaseProfessionInfo=function() return {professionID=202} end,GetChildProfessionInfo=function() return {professionID=202,professionName='Engineering'} end,GetProfessionSpells=function(base,child) assert(base==202 and child==202); return known end,GetRecipeInfo=function(id) recipesRead=recipesRead+1; if id==103 then return nil end; return {learned=true,name='Recipe '..id} end}
local bagReads=0; C_Container={GetContainerNumSlots=function(bag) assert(bag>=0 and bag<=4); return bag==0 and 4 or 0 end,GetContainerItemInfo=function(bag,slot) bagReads=bagReads+1; if slot<3 then return {itemID=123,stackCount=slot,itemName='Solid Stone'} elseif slot==3 then return {itemID=124,stackCount=2,itemName='Powder'} end end}
local G={}; GoldonosDB={schema=1,loads=4}; assert(loadfile(dir..'/Core.lua'))('Goldonos',G); assert(loadfile(dir..'/Tracker.lua'))('Goldonos',G)
check(#frames==2 and frames[1].event=='ADDON_LOADED' and frames[2].event=='ADDON_LOADED','register two local load events only')
for _,f in ipairs(frames) do f.scripts.OnEvent(f,'ADDON_LOADED','OtherAddon') end
check(GoldonosTrackerDB==nil,'ignore unrelated load')
for _,f in ipairs(frames) do f.scripts.OnEvent(f,'ADDON_LOADED','Goldonos') end
check(GoldonosDB.loads==5 and GoldonosTrackerDB.schema==1,'preserve prior counter and initialize separate DB')
local codec=G.trackerCodec; local cap=G.trackerCapture
local function step(fn) clock=clock+5; return pcall(fn) end
local function rows() return GoldonosTrackerDB.rows end
local function count(t) local i=0; for _ in pairs(t) do i=i+1 end; return i end
local function find(kind,who) for _,v in pairs(rows()) do local _,_,t=codec.parse(v); if t[1]==kind and t[2]==(who or (name..' '..surname)) then return t end end end
check(count(rows())==0 and calls==0 and bagReads==0 and recipesRead==0,'no automatic capture or probes invoked')
check(step(cap.character) and find('C')[7]=='123456','character capture gold copper')
check(not pcall(cap.skills),'manual capture cooldown enforced')
check(step(cap.skills) and #find('S')==21,'skills preserve nil index and first aid/fishing/cooking slots')
check(step(cap.recipes) and #find('R')==12 and find('R')[8]=='1','learned recipes only; skipped count explicit')
check(guardCalls==2 and recipesRead==3,'ownership guard before and after read')
check(step(cap.bags) and bagReads==4,'only equipped bags and backpack')
local b=find('B'); local qty={}; for i=6,#b,3 do qty[b[i]]=b[i+1] end; check(qty['123']=='3' and qty['124']=='2','aggregate item stacks')
local original=codec.export(rows()); check(type(original)=='string' and count(codec.decode(original))==4,'export/import round trip')
check(codec.export(codec.decode(original))==original,'canonical output and checksum')
check(codec.decode(original:sub(1,-2))==nil,'truncation rejected')
check(codec.decode(original..'\n')==nil and codec.decode('return os.execute("x")')==nil,'malformed import rejected')
check(codec.decode(original:gsub('\n','\r\n'))~=nil,'Windows newlines accepted')
check(codec.parse('C\tAlpha\tRealm\tAlliance\t1796990000\t060\t1')==nil,'noncanonical numeric keys rejected')
check(codec.parse('C\tAlpha|x\tRealm\tAlliance\t1796990000\t60\t1')==nil,'UI markup rejected')
check(codec.parse('B\tAlpha\tRealm\tAlliance\t1796990000\t1\t1\tA\t1\t2\tB')==nil,'duplicate item IDs rejected')
check(codec.decode(string.rep('x',200001))==nil,'import size limit')
linked=true; local before=codec.export(rows()); local r0=recipesRead; check(not step(cap.recipes) and recipesRead==r0 and codec.export(rows())==before,'linked profession refuses without recipe reads or writes'); linked=false
shown=false; check(not step(cap.recipes) and recipesRead==r0,'closed profession refused'); shown=true
local guard=C_TradeSkillUI.IsDataSourceChanging; C_TradeSkillUI.IsDataSourceChanging=nil; check(not step(cap.recipes) and recipesRead==r0,'missing guard fails closed'); C_TradeSkillUI.IsDataSourceChanging=guard
known={}; for i=1,251 do known[i]=i end; check(not step(cap.recipes) and recipesRead==r0,'recipe cap refuses before details'); known={101,102,103}
local get=C_TradeSkillUI.GetRecipeInfo; C_TradeSkillUI.GetRecipeInfo=function() linked=true; return {learned=true,name='Test'} end; check(not step(cap.recipes) and codec.export(rows())==before,'ownership changed during capture; no write'); linked=false; C_TradeSkillUI.GetRecipeInfo=get
combat=true; local br=bagReads; check(not step(cap.bags) and bagReads==br,'combat blocks capture'); combat=false
build='99999'; check(not step(cap.bags) and bagReads==br,'unknown build blocks capture'); build='71346'
local gi=C_Container.GetContainerItemInfo; C_Container.GetContainerItemInfo=function() return restricted end; check(not step(cap.bags) and codec.export(rows())==before,'secret bag value refuses; prior snapshot intact'); C_Container.GetContainerItemInfo=gi
local gs=C_Container.GetContainerNumSlots; C_Container.GetContainerNumSlots=function() return 201 end; check(not step(cap.bags) and bagReads==br,'slot cap refuses'); C_Container.GetContainerNumSlots=gs
name='Beta'; check(step(cap.character) and step(cap.skills) and count(rows())==6,'alt snapshots separate')
local combined=codec.export(rows()); local merged=codec.merge(codec.decode(original),codec.decode(combined)); check(codec.export(merged)==combined,'merge adds alt records')
check(codec.export(codec.merge(merged,codec.decode(original)))==combined,'older snapshot does not replace newer or delete alt')
check(codec.export(codec.merge(merged,merged))==combined,'duplicate import idempotent')
name='Alpha'; function GetMoney() return 222222 end; check(step(cap.character),'newer capture'); local latest=codec.export(rows()); check(codec.export(codec.merge(codec.decode(latest),codec.decode(combined)))==latest,'newer character wins independently')
SlashCmdList.GOLDONOS(''); local tracker=frames[3]; check(tracker.shown,'tracker slash opens panel'); local function click(label) for _,f in ipairs(frames) do if f.text==label and f.scripts.OnClick then f.scripts.OnClick(); return end end; error('button not found: '..label) end
click('Professions'); click('Recipes'); click('Bags'); click('Characters'); click('Next page'); click('Prev page'); check(calls==0,'tabs and pages do not invoke prohibited probes')
click('Export'); local edit; for _,f in ipairs(frames) do if f.kind=='EditBox' and f.text and f.text:match('^GOLDONOS%-1:') then edit=f end end; check(edit and edit.text==latest,'export button writes local data text'); click('Merge import'); check(codec.export(rows())==latest,'UI import idempotent'); edit.text='invalid'; click('Merge import'); check(codec.export(rows())==latest,'UI rejects invalid import')
SlashCmdList.GOLDONOS('diag'); check(calls==0,'diagnostics still available, zero AH or mail calls')
local olddb=GoldonosTrackerDB; local event=frames[2]; event.scripts.OnEvent(event,'ADDON_LOADED','Goldonos'); check(GoldonosTrackerDB==olddb,'existing tracker database not overwritten on load')
-- Regression: the realmless client never needs any realm API.
local savedFaction=UnitFactionGroup
name='Realmless'; check(step(cap.character) and find('C')[3]=='Region:2' and calls==0,'realmless capture does not query any realm API')
local beforeFallback=codec.export(rows()); surname=''; local ok,msg=step(cap.character); check(not ok and msg:find('Surname: empty',1,true) and codec.export(rows())==beforeFallback,'missing surname refused, old data intact')
surname='Tester'; region=0; ok,msg=step(cap.character); check(not ok and codec.export(rows())==beforeFallback,'invalid region refused without data loss'); region=2
name=''; ok,msg=step(cap.character); check(not ok and msg:find('First name: empty',1,true),'empty first name identifies field')
name='Same'; surname='One'; check(step(cap.character),'first of two same-first-name characters'); surname='Two'; check(step(cap.character) and find('C','Same One') and find('C','Same Two'),'distinct full names do not collide')
name='RegionTest'; surname='Tester'; check(step(cap.character),'first region record'); region=3; check(step(cap.character),'second region record'); local rc=0; for _,line in pairs(rows()) do local _,_,t=codec.parse(line); if t[1]=='C' and t[2]=='RegionTest Tester' then rc=rc+1 end end; check(rc==2,'same full name in different regions does not collide'); region=2
name='Secret'; surname=restricted; ok,msg=step(cap.character); check(not ok and msg:find('Surname: restricted',1,true),'secret surname refused without inspecting it'); surname='Tester'
name='NoFaction'; function UnitFactionGroup() return '' end
ok,msg=step(cap.character); check(not ok and msg:find('Faction: empty',1,true),'empty faction refused instead of inventing identity')
function UnitFactionGroup() return restricted end
ok,msg=step(cap.character); check(not ok and msg:find('Faction: restricted',1,true),'secret faction refused')
UnitFactionGroup=savedFaction
name='AllClosed'; shown=false; local oldReads=recipesRead; local oldBagReads=bagReads
local identityBefore=identityCalls; ok,msg=step(cap.all); check(identityCalls-identityBefore==1,'one identity read per Capture All'); check(ok and msg:find('Character: PASS',1,true) and msg:find('Skills: PASS',1,true) and msg:find('Bags: PASS',1,true) and msg:find('Recipes: SKIP/FAIL',1,true),'Capture All reports partial success when profession closed')
check(find('C') and find('S') and find('B') and not find('R') and recipesRead==oldReads and bagReads-oldBagReads==4,'closed profession skipped and other three snapshots saved')
check(not pcall(cap.all),'Capture All has shared cooldown')
shown=true; name='AllOpen'; oldReads=recipesRead; ok,msg=step(cap.all); check(ok and find('R') and recipesRead-oldReads==3 and msg:find('Recipes: PASS',1,true),'one click reads current own profession as well')
name='AllLinked'; linked=true; oldReads=recipesRead; ok,msg=step(cap.all); check(ok and find('C') and find('B') and not find('R') and recipesRead==oldReads,'Capture All retains linked profession guard'); linked=false
name='Partial'; local savedMoney=GetMoney; function GetMoney() return restricted end
ok,msg=step(cap.all); check(ok and not find('C') and find('B') and find('S') and msg:find('Character: SKIP/FAIL',1,true),'one failed module does not erase other successful modules'); GetMoney=savedMoney
combat=true; oldReads=recipesRead; check(not step(cap.all) and recipesRead==oldReads,'Capture All refuses combat'); combat=false
check(SLASH_GOLDONOS2=='/gdns','short alias registered')
SlashCmdList.GOLDONOS(''); click('Characters'); local prev,nextPage; for _,f in ipairs(frames) do if f.text=='Prev page' then prev=f elseif f.text=='Next page' then nextPage=f end end; check(prev and nextPage and not prev.shown and not nextPage.shown,'single-page navigation hidden')
click('Diagnostics'); check(not tracker.shown,'diagnostics hides tracker'); click('Back'); check(tracker.shown,'diagnostics Back returns to tracker')
local olddb2=GoldonosTrackerDB; GoldonosTrackerDB={schema=1,rows={}}; click('Export'); local found=false; for _,f in ipairs(fonts) do if type(f.text)=='string' and f.text:find('No saved data. Capture All first.',1,true) then found=true end end; check(found,'empty export has clear refusal'); GoldonosTrackerDB=olddb2
check(calls==0,'no forbidden API called by any hotfix regression')
GoldonosTrackerDB={schema=9,rows={}}; check(not step(cap.character) and GoldonosTrackerDB.schema==9,'unknown tracker schema not overwritten')
print(n..' tests passed in '.._VERSION..'; simulated API only')

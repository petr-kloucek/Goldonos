local dir=arg[1] or 'Goldonos'; local n=0
local function check(x,label) assert(x,label); n=n+1; print('PASS '..label) end
local frames={}; local methods={}; local function noop() end
local function widget(kind,parent) local f=setmetatable({kind=kind,parent=parent,shown=true,scripts={}},{__index=methods}); frames[#frames+1]=f; return f end
for _,k in ipairs({'SetSize','SetPoint','SetFrameStrata','EnableMouse','SetMovable','RegisterForDrag','StartMoving','StopMovingOrSizing','SetAllPoints','SetColorTexture','SetWidth','SetJustifyH','SetJustifyV','SetAutoFocus','ClearFocus','HighlightText','SetMultiLine','SetFontObject','SetMaxLetters','SetScrollChild','SetCursorPosition','SetFocus'}) do methods[k]=noop end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:RegisterEvent(event) self.event=event end
function methods:UnregisterEvent() self.event=nil end
function methods:SetText(s) self.text=s end
function methods:GetText() return self.text end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:CreateTexture() return widget('Texture',self) end
function methods:CreateFontString() return widget('FontString',self) end
function CreateFrame(kind,_,parent,template) local f=widget(kind,parent); f.template=template; return f end
UIParent=widget('Root'); GameFontHighlightSmall=widget('Font'); SlashCmdList={}
function GetBuildInfo() return '1.60.1','71346','',16001 end
function issecretvalue() return false end
function InCombatLockdown() return false end
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return 'Alliance' end
function GetServerTime() return 1797004000 end
local calls=0; local function forbidden() calls=calls+1; error('Forbidden query') end
C_AuctionHouse={SendSearchQuery=forbidden,ReplicateItems=forbidden,GetCommoditySearchResultInfo=forbidden}; C_TradeSkillUI={GetRecipeSchematic=forbidden}; C_Item={GetItemInfo=forbidden}; GetInboxInvoiceInfo=forbidden
local G={}; assert(loadfile(dir..'/Core.lua'))('Goldonos',G); assert(loadfile(dir..'/Tracker.lua'))('Goldonos',G); assert(loadfile(dir..'/Economy.lua'))('Goldonos',G)
for _,f in ipairs(frames) do if f.event=='ADDON_LOADED' then f.scripts.OnEvent(f,'ADDON_LOADED','Goldonos') end end
local function button(name,parent) for _,f in ipairs(frames) do if f.kind=='Button' and f.text==name and (not parent or f.parent==parent) then return f end end; error('Button missing: '..name) end
local function click(name,parent) local b=button(name,parent); assert(b.shown); b.scripts.OnClick() end
SlashCmdList.GOLDONOS(''); local tracker=button('Characters').parent
check(tracker.shown and not button('Sync').shown and not button('Export').shown and not button('Merge import').shown,'sync controls exist but are hidden')
click('Crafting',tracker); local economy=button('Capture recipe').parent
check(economy.shown and not tracker.shown,'Crafting opens its own panel')
click('PVP',economy); click('Prices',economy); click('Recipe list',economy); check(calls==0,'market selection and reports do not query recipe or AH data')
click('Back',economy); check(tracker.shown and not economy.shown,'Back returns to tracker')
click('Crafting',tracker); SlashCmdList.GOLDONOS(''); check(tracker.shown and not economy.shown,'slash closes crafting and opens tracker')
SlashCmdList.GOLDONOS('diag'); local diag=button('Back',nil); check(not tracker.shown,'diagnostic slash hides tracker')
check(calls==0,'diagnostics do not invoke probes')
assert(loadfile(dir..'/Planner.lua'))('Goldonos',G)
-- Synthetic rows: show, filter, sort and click without native recipe or AH reads.
local d=GoldonosEconomyDB; local scope='3:Alliance:PVP'; local function recipe(id,name,owner,prof,out)
 local r={scope=scope,id=id,name=name,owner=owner,profession=prof,output=out,yield=1,stamp=1797004000,materials={{id=400,qty=1,name='Raw'}}}; d.recipes[tostring(id)]=r; return r end
local function price(id,c) d.prices[scope..':'..id]={scope=scope,id=id,name='Item '..id,stamp=1797004000,source='Manual estimate',manual=c} end
recipe(101,'A Craft','Alpha Tester','Engineering',501); recipe(102,'B Craft','Beta Tester','Alchemy',502); recipe(103,'C Craft','Alpha Tester','Engineering',503)
price(400,10); price(501,30); price(502,20)
SlashCmdList.GOLDONOS(''); click('Crafting',tracker); click('PVP',economy)
local rows={}; for _,f in ipairs(frames) do if f.kind=='Button' and f.parent==economy and f.cols then rows[#rows+1]=f end end
check(#rows==7 and rows[1].shown and rows[1].row.id==101 and rows[2].row.id==102 and rows[3].row.id==103,'table sorts known profit before unknown')
check(rows[3].cols[4].text=='UNKNOWN','unknown price not zero')
local inputs={}; for _,f in ipairs(frames) do if f.kind=='EditBox' and f.parent==economy then inputs[#inputs+1]=f end end
-- first 6 inputs are rule, manual item, price, recipe ID, quantity and fee; then filters.
inputs[9]:SetText('Alchemy'); click('Filter',economy); check(rows[1].row.id==102 and not rows[2].shown,'profession filter')
inputs[9]:SetText(''); inputs[8]:SetText('Alpha'); click('Filter',economy); check(rows[1].row.id==101 and rows[2].row.id==103 and not rows[3].shown,'owner filter')
inputs[8]:SetText(''); inputs[7]:SetText('B Craft'); click('Filter',economy); check(rows[1].row.id==102 and not rows[2].shown,'name filter')
rows[1].scripts.OnClick(); check(not rows[1].shown and inputs[4].text=='102','row click selects recipe without typing ID')
local report; for _,f in ipairs(frames) do if f.kind=='EditBox' and f.parent and f.parent.kind=='ScrollFrame' and f.parent.parent==economy then report=f end end
check(report and report.text:find('Best found',1,true) and report.text:find('Shopping list',1,true),'detail renders chain plan and shopping list')
click('Stock: OFF',economy); click('Calc',economy); check(report.text:find('no saved bags',1,true),'stock toggle explicitly reports absent snapshot')
check(calls==0,'all new local views invoke no native recipe/AH queries')
print(n..' tests passed in '.._VERSION..'; simulated UI only')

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
print(n..' tests passed in '.._VERSION..'; simulated UI only')

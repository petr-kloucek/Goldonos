local path=arg[1] or 'Goldonos/Core.lua'
local n=0
local function check(x,s) assert(x,s); n=n+1; print('PASS '..s) end
local frames={}; local calls=0; local versionCalls=0
local function forbidden() calls=calls+1; error('probe invoked') end
C_TradeSkillUI={GetAllRecipeIDs=forbidden}; C_Container={GetContainerNumSlots=forbidden}; C_Item={GetItemInfo=forbidden}; C_AuctionHouse={SendSearchQuery=forbidden,ReplicateItems=forbidden}; GetInboxInvoiceInfo=forbidden
local methods={}
for _,m in ipairs({'SetSize','SetPoint','SetFrameStrata','EnableMouse','SetMovable','RegisterForDrag','StartMoving','StopMovingOrSizing','SetAllPoints','SetColorTexture','SetWidth','SetJustifyH','SetJustifyV','SetAutoFocus','ClearFocus','HighlightText'}) do methods[m]=function() end end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:RegisterEvent(event) self.event=event end
function methods:UnregisterEvent(event) self.event=nil end
function methods:SetText(text) self.text=text end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
local function widget() return setmetatable({scripts={}},{__index=methods}) end
function methods:CreateTexture() return widget() end
function methods:CreateFontString() return widget() end
function CreateFrame(kind,parentName,parent,template) local f=widget(); f.kind=kind; f.template=template; frames[#frames+1]=f; return f end
UIParent=widget(); SlashCmdList={}; function GetBuildInfo() versionCalls=versionCalls+1; return '1.60.1','71346','Dec 9 2026',16001 end
local function loadAddon(db) GoldonosDB=db; frames={}; assert(loadfile(path))('Goldonos',{}); return frames[1] end
local e=loadAddon(nil); check(e.event=='ADDON_LOADED','register only ADDON_LOADED'); e.scripts.OnEvent(e,'ADDON_LOADED','OtherAddon'); check(GoldonosDB==nil,'ignore unrelated addon'); e.scripts.OnEvent(e,'ADDON_LOADED','Goldonos'); check(GoldonosDB.loads==1,'initialize local counter'); check(e.event==nil,'unregister after own load'); check(versionCalls==0,'no automatic version read'); SlashCmdList.GOLDONOS(); local panel=frames[2]; check(panel.shown and panel.body.text:find('71346',1,true),'slash opens and reports build'); check(panel.body.text:find('Counter source: new (no previous table)',1,true),'counter identifies missing prior table'); check(panel.body.text:find('AuctionHouse.ReplicateItems: present',1,true),'probe presence'); check(calls==0,'no probed API called'); local count=#frames; C_AuctionHouse=nil; SlashCmdList.GOLDONOS(); check(#frames==count,'reuse own UI'); check(panel.body.text:find('AuctionHouse.ReplicateItems: missing',1,true),'missing namespace tolerated'); frames[3].scripts.OnClick(); check(not panel.shown,'close button'); local db=GoldonosDB; local e2=loadAddon(db); e2.scripts.OnEvent(e2,'ADDON_LOADED','Goldonos'); check(db.loads==2,'simulate reload with same saved table'); SlashCmdList.GOLDONOS(); check(frames[2].body.text:find('Counter source: existing table',1,true),'counter identifies existing table'); local invalid={schema=2,loads=9}; e=loadAddon(invalid); e.scripts.OnEvent(e,'ADDON_LOADED','Goldonos'); check(GoldonosDB==invalid and invalid.loads==9,'preserve unknown schema'); check(calls==0,'all forbidden probe calls zero'); print(n..' tests passed in '.._VERSION..'; not a real client test')

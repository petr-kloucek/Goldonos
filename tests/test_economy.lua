local dir=arg[1] or 'Goldonos'; local n=0
local function check(x,label) assert(x,label); n=n+1; print('PASS '..label) end
local clock=1797004000; local secret={}; local combat=false; local build='71346'; local shown=true; local linked=false; local ah=true; local buy=true; local full=true; local rid=101; local region=3; local faction='Alliance'; local count=2; local price=20; local owned=false; local variable=false; local learned=true; local calls={schematic=0,ah=0,forbidden=0}; local frames={}; local methods={}
function methods:RegisterEvent(e) self.event=e end
function methods:SetScript(e,f) self[e]=f end
function methods:UnregisterEvent() self.event=nil end
function CreateFrame() local f=setmetatable({},{__index=methods}); frames[#frames+1]=f; return f end
SlashCmdList={}; function GetBuildInfo() return '1.60.1',build,'',16001 end
function issecretvalue(v) return v==secret end
function InCombatLockdown() return combat end
function GetCurrentRegion() return region end
function UnitFactionGroup() return faction end
function GetServerTime() return clock end
function UnitNameUnmodified() return 'Alpha','Tester' end
local function forbidden() calls.forbidden=calls.forbidden+1; error('Forbidden') end
GetRealmName=forbidden; GetRealmID=forbidden; GetNormalizedRealmName=forbidden; GetInboxInvoiceInfo=forbidden
Enum={TradeskillRecipeType={Item=1},CraftingReagentType={Basic=1}}
local function info() return {recipeID=rid,learned=learned,name='Craft',disabled=false,supportsQualities=false,supportsCraftingStats=false,isRecraft=false,isDummyRecipe=false,isGatheringRecipe=false,isEnchantingRecipe=false,isSalvageRecipe=false} end
ProfessionsFrame={IsShown=function() return shown end,CraftingPage={SchematicForm={IsShown=function() return shown end,GetRecipeInfo=info}}}
C_TradeSkillUI={IsTradeSkillLinked=function() return linked end,IsTradeSkillGuild=function() return false end,IsNPCCrafting=function() return false end,IsRuneforging=function() return false end,IsDataSourceChanging=function() return false end,GetChildProfessionInfo=function() return {professionID=202,professionName='Engineering'} end,IsRecipeInSkillLine=function() return true end,GetRecipeSchematic=function(id,recraft) assert(not recraft); calls.schematic=calls.schematic+1; return {recipeID=id,recipeType=1,isRecraft=false,quantityMin=2,quantityMax=variable and 3 or 2,outputItemID=500,reagentSlotSchematics={{required=true,hiddenInCraftingForm=false,reagentType=1,variableQuantities={},reagents={{itemID=400}},quantityRequired=3}}} end,GetAllRecipeIDs=forbidden,GetProfessionSpells=forbidden}
AuctionHouseFrame={IsShown=function() return ah end,CommoditiesBuyFrame={IsShown=function() return buy end,GetItemID=function() return 400 end}}
C_AuctionHouse={SendSearchQuery=forbidden,ReplicateItems=forbidden,StartCommoditiesPurchase=forbidden,HasFullCommoditySearchResults=function() return full end,GetNumCommoditySearchResults=function() return count end,GetCommoditySearchResultInfo=function(id,i) calls.ah=calls.ah+1; return {itemID=id,unitPrice=price*i,quantity=10,containsAccountItem=owned,containsOwnerItem=false} end}
C_Item={IsItemDataCachedByID=function() return true end,GetItemNameByID=function(id) return 'Item '..id end}
GoldonosDB={schema=1,loads=5}; local G={}; assert(loadfile(dir..'/Core.lua'))('Goldonos',G); assert(loadfile(dir..'/Tracker.lua'))('Goldonos',G); assert(loadfile(dir..'/Economy.lua'))('Goldonos',G)
for _,f in ipairs(frames) do f.OnEvent(f,'ADDON_LOADED','Goldonos') end
local E=G.economy; local d=GoldonosEconomyDB; local function step(f,...) clock=clock+5; return pcall(f,...) end
local s='3:Alliance:PVP'; local function recipe() return E.listRecipes(d,s)[1] end
check(calls.schematic==0 and calls.ah==0,'no automatic capture')
check(not step(E.captureRecipe,'') and calls.schematic==0,'explicit ruleset required')
check(step(E.captureRecipe,'PVP') and recipe().yield==2 and recipe().materials[1].qty==3,'selected recipe fixed output and materials')
check(not pcall(E.captureAH,'PVP'),'shared economy cooldown')
variable=true; local old=recipe(); check(not step(E.captureRecipe,'PVP') and recipe()==old,'variable output rejected without overwriting'); variable=false
linked=true; local before=calls.schematic; check(not step(E.captureRecipe,'PVP') and calls.schematic==before,'linked source refused'); linked=false
learned=false; check(not step(E.captureRecipe,'PVP'),'unlearned refused'); learned=true
combat=true; before=calls.schematic; check(not step(E.captureRecipe,'PVP') and calls.schematic==before,'combat guard'); combat=false
build='99999'; check(not step(E.captureAH,'PVP'),'unknown build refused'); build='71346'
full=false; before=calls.ah; check(not step(E.captureAH,'PVP') and calls.ah==before,'incomplete AH result rejected'); full=true
buy=false; check(not step(E.captureAH,'PVP') and calls.ah==before,'native commodity buy frame required'); buy=true
check(step(E.captureAH,'PVP') and calls.ah-before==2,'manual native commodity capture')
local p=d.prices[s..':400']; check(E.quote(p,15)==400 and E.quote(p,21)==nil,'depth cost and insufficient supply')
owned=true; check(not step(E.captureAH,'PVP') and d.prices[s..':400']==p,'own supply excluded and prior price retained'); owned=false
check(step(E.manualPrice,'PVP',500,100),'manual output price')
local z=E.calc(d,s,recipe(),10,5); check(z.crafts==5 and z.made==10 and z.cost==400 and z.net==950 and z.profit==550 and z.roi==137.5,'quantity and fee math')
z=E.calc(d,s,recipe(),11,5); check(z.made==12 and z.crafts==6 and z.cost==520 and z.profit==620,'round up craft batches and all produced sold')
z=E.calc(d,s,recipe(),100,5); check(not z.complete and z.profit==nil,'missing depth never zero cost')
check(#E.listRecipes(d,'3:Alliance:PVE')==0,'ruleset isolation'); region=2; check(E.scope('PVP')=='2:Alliance:PVP','region isolation'); region=3; faction='Horde'; check(E.scope('PVP')=='3:Horde:PVP','faction isolation'); faction='Alliance'
check(step(E.manualPrice,'PVP',300,10),'manual reagent unit price')
d.recipes['testcomponent']={scope=s,owner='Beta Tester',id=102,name='Component',output=400,yield=2,materials={{id=300,name='Raw',qty=1}},stamp=clock}
local main; for _,r in ipairs(E.listRecipes(d,s)) do if r.id==101 then main=r end end
z=E.calc(d,s,main,10,5); check(z.materials[1].craft==80 and z.materials[1].owner=='Beta Tester' and z.cost==400,'alt component option independent of buy-all total')
count=101; before=calls.ah; check(step(E.captureAH,'PVP') and calls.ah-before==100 and d.prices[s..':400'].partial,'AH tier read cap')
check(calls.forbidden==0,'no searches, replication, purchases, mail or realm calls')
local prior=GoldonosEconomyDB; frames[3].OnEvent(frames[3],'ADDON_LOADED','Goldonos'); check(GoldonosEconomyDB==prior,'existing economy data retained')
print(n..' tests passed in '.._VERSION..'; simulated API only')

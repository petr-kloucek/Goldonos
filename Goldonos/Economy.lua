-- Goldonos 0.2.1-dev: bounded, manual crafting and commodity price snapshots.
local ADDON,G=...
local function refuse(s) error(s,0) end
local function public(v,t,label)
 if type(issecretvalue)~="function" or issecretvalue(v) or type(v)~=t then refuse(label..": unavailable/restricted") end
 return v
end
local function int(v,lo,hi,label)
 v=public(v,"number",label); if v~=math.floor(v) or v<lo or v>hi then refuse(label..": invalid number") end; return v
end
local function text(v,label)
 v=public(v,"string",label); if #v==0 or #v>150 or v:find("[%c|]") then refuse(label..": invalid text") end; return v
end
local function tbl(v,l) return public(v,"table",l) end
local function isbool(v,l) return public(v,"boolean",l) end
local function validList(t,max,label)
 tbl(t,label); local n=0
 for k in pairs(t) do int(k,1,max,label.." index"); n=n+1; if n>max then refuse(label..": limit") end end
 for i=1,n do if issecretvalue(t[i]) or t[i]==nil then refuse(label..": incomplete/restricted") end end
 return n
end
local function db()
 local d=tbl(GoldonosEconomyDB,"Economy DB"); if int(d.schema,1,1,"Economy schema")~=1 then refuse("Unknown economy schema") end
 tbl(d.recipes,"Recipes DB"); tbl(d.prices,"Prices DB"); return d
end
local function save(t,key,row,limit)
 local n=0; for _ in pairs(t) do n=n+1; if n>limit then refuse("Database limit; keep backup") end end
 if t[key]==nil and n>=limit then refuse("Database limit; keep backup") end
 if t[key]~=nil then local old=tbl(t[key],"Old snapshot"); if int(old.stamp,1,4102444800,"Old timestamp")>row.stamp then refuse("Newer snapshot retained") end end
 t[key]=row
end
-- Only faction AH is supported. Ruleset and house are user assertions, not detected.
local function scope(rule)
 G.economyGate(); local region=int(GetCurrentRegion(),1,10000,"Region")
 local faction=text(UnitFactionGroup("player"),"Faction")
 if faction~="Alliance" and faction~="Horde" then refuse("Select a faction character") end
 if rule~="PVP" and rule~="PVE" and rule~="HC" then refuse("Select your actual ruleset: PVP, PVE or HC") end
 return tostring(region)..":"..faction..":"..rule,region,faction
end
local last
local function start(rule)
 local s,r,f=scope(rule); local d=db(); local stamp=int(GetServerTime(),1,4102444800,"Server time")
 if last and stamp-last<5 then refuse("Wait 5 seconds between economy captures") end
 last=stamp; return d,s,stamp,r,f
end
local function itemName(id)
 local I=C_Item
 if type(I)=="table" and type(I.IsItemDataCachedByID)=="function" and type(I.GetItemNameByID)=="function" then
  local cached=I.IsItemDataCachedByID(id)
  if not issecretvalue(cached) and cached==true then
   local n=I.GetItemNameByID(id); if not issecretvalue(n) and type(n)=="string" and #n>0 and #n<=150 and not n:find("[%c|]") then return n end
  end
 end
 return "Item #"..id
end
local function ownName()
 local first,surname=UnitNameUnmodified("player"); return text(text(first,"First name").." "..text(surname,"Surname"),"Character")
end
local function readSchematic(T,pid,pname,info,id,s,owner,stamp)
 if int(info.recipeID,1,10^7,"Recipe spell ID")~=id then refuse("Recipe ID mismatch") end
 if not isbool(info.learned,"Learned") or not isbool(T.IsRecipeInSkillLine(id,pid),"Skill line") then refuse("Unsupported: Recipe not learned in selected profession") end
 for _,k in ipairs({"disabled","supportsQualities","supportsCraftingStats","isRecraft","isDummyRecipe","isGatheringRecipe","isEnchantingRecipe","isSalvageRecipe"}) do if isbool(info[k],k) then refuse("Unsupported: Unsupported recipe: "..k) end end
 local sc=tbl(T.GetRecipeSchematic(id,false),"Recipe schematic")
 if int(sc.recipeID,1,10^7,"Schematic recipe ID")~=id or isbool(sc.isRecraft,"Recraft") then refuse("Wrong recipe schematic") end
 if not Enum or not Enum.TradeskillRecipeType then refuse("Recipe enum unavailable") end
 if int(sc.recipeType,0,100,"Recipe type")~=Enum.TradeskillRecipeType.Item then refuse("Unsupported: Only item recipes supported") end
 local out=int(sc.outputItemID,1,10^7,"Output item ID"); local lo=int(sc.quantityMin,1,1000,"Min output"); local hi=int(sc.quantityMax,1,1000,"Max output"); if lo~=hi then refuse("Unsupported: Variable output not supported yet") end
 local slots=sc.reagentSlotSchematics; local n=validList(slots,12,"Reagent slots"); if n==0 then refuse("Unsupported: No supported material slots") end
 local mats={}; local by={}
 for i=1,n do
  local slot=tbl(slots[i],"Reagent slot")
  if not isbool(slot.required,"Required slot") or isbool(slot.hiddenInCraftingForm,"Hidden slot") then refuse("Unsupported: Optional/hidden reagent not supported") end
  if not Enum.CraftingReagentType then refuse("Reagent enum unavailable") end
  if int(slot.reagentType,0,100,"Reagent type")~=Enum.CraftingReagentType.Basic then refuse("Unsupported: Non-basic reagent") end
  if validList(slot.variableQuantities,12,"Variable quantities")~=0 or validList(slot.reagents,12,"Reagent alternatives")~=1 then refuse("Unsupported: Variable/alternative reagent not supported") end
  local r=tbl(slot.reagents[1],"Reagent"); if issecretvalue(r.currencyID) then refuse("Currency reagent restricted") end; if r.currencyID~=nil then refuse("Unsupported: Currency reagent not supported") end
  local mid=int(r.itemID,1,10^7,"Material item ID"); local q=int(slot.quantityRequired,1,1000,"Material quantity")
  if by[mid] then by[mid].qty=by[mid].qty+q else local m={id=mid,qty=q,name=itemName(mid)}; by[mid]=m; mats[#mats+1]=m end
 end
 return {scope=s,owner=owner,stamp=stamp,id=id,name=text(info.name,"Recipe name"),output=out,yield=lo,materials=mats,profession=pname}
end
local function captureRecipe(rule)
 local d,s,stamp=start(rule); local T=G.economyOwnProfession(); local pid,pname=G.economySelectedProfession(T); local owner=ownName()
 local page=tbl(ProfessionsFrame.CraftingPage,"Crafting page"); local form=tbl(page.SchematicForm,"Schematic form")
 if not isbool(form:IsShown(),"Schematic visible") then refuse("Select a learned item recipe in your profession") end
 local info=tbl(form:GetRecipeInfo(),"Selected recipe"); local id=int(info.recipeID,1,10^7,"Recipe spell ID")
 local row=readSchematic(T,pid,pname,info,id,s,owner,stamp)
 G.economyOwnProfession(); if G.economySelectedProfession(T)~=pid then refuse("Profession changed") end
 local current=tbl(form:GetRecipeInfo(),"Selected recipe"); if int(current.recipeID,1,10^7,"Selected recipe ID")~=id then refuse("Recipe changed") end
 save(d.recipes,s..":"..owner..":"..id,row,500); return "Saved "..row.name.." (#"..id..")",id
end
-- Each click reads at most 20 visible IDs; no timers, no automatic continuation.
local batchCursor={}
local function visibleIDs(T)
 local raw=tbl(T.GetFilteredRecipeIDs(),"Visible recipes"); local seen,ids={},{}; local count=0
 for k,v in pairs(raw) do
  int(k,1,10^7,"List index"); local id=int(v,1,10^7,"Visible recipe ID"); count=count+1
  if count>250 then refuse("Visible list exceeds 250; narrow your filters") end
  if not seen[id] then seen[id]=true; ids[#ids+1]=id end
 end
 table.sort(ids); if #ids==0 then refuse("No visible recipes; check filters") end
 return ids,table.concat(ids,",")
end
local function captureBatch(rule)
 local d,s,stamp=start(rule); local T=G.economyOwnProfession(); local pid,pname=G.economySelectedProfession(T); local owner=ownName()
 local ids,signature=visibleIDs(T); local key=s..":"..owner..":"..pid
 local first=1; if batchCursor.key==key and batchCursor.signature==signature then first=batchCursor.next end
 local finish=math.min(first+19,#ids); local staged={}; for k,v in pairs(d.recipes) do staged[k]=v end
 local saved,skipped,why=0,0,{}
 for i=first,finish do
  local id=ids[i]; local info=tbl(T.GetRecipeInfo(id),"Visible recipe info")
  local ok,row=pcall(readSchematic,T,pid,pname,info,id,s,owner,stamp)
  if ok then save(staged,s..":"..owner..":"..id,row,500); saved=saved+1
  elseif type(row)=="string" and not issecretvalue(row) and row:sub(1,13)=="Unsupported: " then skipped=skipped+1; if #why<2 then why[#why+1]=row:sub(14) end
  else refuse("Batch aborted; previous data retained: "..(not issecretvalue(row) and type(row)=="string" and row or "restricted/unavailable")) end
 end
 G.economyOwnProfession(); if G.economySelectedProfession(T)~=pid then refuse("Profession changed; batch not saved") end
 local _,after=visibleIDs(T); if after~=signature then refuse("Recipe list changed; batch not saved") end
 d.recipes=staged; batchCursor={key=key,signature=signature,next=finish<#ids and finish+1 or 1}
 return string.format("Batch %d-%d/%d: %d saved, %d unsupported. %s %s",first,finish,#ids,saved,skipped,finish<#ids and "Click again after 5s." or "List finished.",table.concat(why,"; "))
end
local function captureAH(rule)
 local d,s,stamp=start(rule); local frame=AuctionHouseFrame
 if not frame or not isbool(frame:IsShown(),"Auction house visible") then refuse("Open the native AH buy tab") end
 local buy=frame.CommoditiesBuyFrame
 if not buy or not isbool(buy:IsShown(),"Commodity buy frame visible") then refuse("Open a commodity result in the native Buy tab; item auctions not supported") end
 local id=int(buy:GetItemID(),1,10^7,"Selected commodity ID"); local A=C_AuctionHouse
 if not isbool(A.HasFullCommoditySearchResults(id),"Full results") then refuse("Wait for the native search to finish") end
 local count=int(A.GetNumCommoditySearchResults(id),1,100000,"Loaded price tiers")
 local tiers={}; local prev=0
 for i=1,math.min(count,100) do
  local r=tbl(A.GetCommoditySearchResultInfo(id,i),"Commodity result")
  if int(r.itemID,1,10^7,"Result item ID")~=id then refuse("Search result mismatch") end
  local p=int(r.unitPrice,1,10^9,"Unit price"); local q=int(r.quantity,1,10^9,"Quantity")
  if p<prev then refuse("Price tiers not sorted; capture refused") end; prev=p
  -- Do not count listings containing account-owned stock as buyable supply.
  if not isbool(r.containsAccountItem,"Account-owned result") and not isbool(r.containsOwnerItem,"Own result") then tiers[#tiers+1]={price=p,qty=q} end
 end
 if #tiers==0 then refuse("No confirmed external supply") end
 if not isbool(frame:IsShown(),"Auction house visible") or not isbool(buy:IsShown(),"Commodity buy visible") or int(buy:GetItemID(),1,10^7,"Selected commodity")~=id or not isbool(A.HasFullCommoditySearchResults(id),"Full results") or int(A.GetNumCommoditySearchResults(id),1,100000,"Price tier count")~=count then refuse("Search changed during capture") end
 save(d.prices,s..":"..id,{scope=s,id=id,name=itemName(id),stamp=stamp,source="AH commodity",tiers=tiers,partial=count>100},1000)
 return "Saved AH price #"..id.." ("..#tiers.." external tiers)"
end
local function manualPrice(rule,id,price)
 local d,s,stamp=start(rule); id=int(id,1,10^7,"Item ID"); price=int(price,1,10^9,"Copper per unit")
 save(d.prices,s..":"..id,{scope=s,id=id,name=itemName(id),stamp=stamp,source="Manual estimate",manual=price},1000); return "Saved manual unit price #"..id
end
local function priceInfo(d,s,id)
 local p=d.prices[s..":"..id]; if p==nil then return end
 tbl(p,"Saved price"); if p.scope~=s or p.id~=id then refuse("Price key mismatch") end
 int(p.stamp,1,4102444800,"Price timestamp"); text(p.name,"Item name")
 if p.source=="Manual estimate" then int(p.manual,1,10^9,"Manual price")
 elseif p.source=="AH commodity" then
  if validList(p.tiers,100,"Saved tiers")==0 then refuse("Empty tiers") end
  local prev=0; for _,t in ipairs(p.tiers) do tbl(t,"Tier"); local v=int(t.price,1,10^9,"Tier price"); int(t.qty,1,10^9,"Tier quantity"); if v<prev then refuse("Unsorted saved tiers") end; prev=v end
 else refuse("Unknown price source") end
 return p
end
local function quote(p,q)
 if not p then return nil end
 if p.source=="Manual estimate" then local v=p.manual*q; if v>10^12 then refuse("Quote exceeds calculation limit") end; return v end
 local total=0; for _,t in ipairs(p.tiers) do local used=math.min(q,t.qty); total=total+used*t.price; if total>10^12 then refuse("Quote exceeds calculation limit") end; q=q-used; if q==0 then return total end end
end
local function validateRecipe(r,s)
 tbl(r,"Saved recipe"); if r.scope~=s then refuse("Recipe scope mismatch") end
 text(r.name,"Recipe name"); text(r.owner,"Owner"); int(r.id,1,10^7,"Recipe ID"); int(r.output,1,10^7,"Output ID"); int(r.yield,1,1000,"Yield"); int(r.stamp,1,4102444800,"Recipe timestamp")
 if validList(r.materials,12,"Materials")==0 then refuse("No materials") end
 local seen={}; for _,m in ipairs(r.materials) do tbl(m,"Material"); int(m.id,1,10^7,"Material ID"); int(m.qty,1,12000,"Material quantity"); text(m.name,"Material name"); if seen[m.id] then refuse("Duplicate material") end; seen[m.id]=true end
 return r
end
local function listRecipes(d,s)
 local a={}; local n=0; for _,r in pairs(d.recipes) do n=n+1; if n>500 then refuse("Recipe DB cap") end; if tbl(r,"Recipe").scope==s then a[#a+1]=validateRecipe(r,s) end end
 table.sort(a,function(a,b) if a.name==b.name then return a.owner<b.owner end; return a.name<b.name end); return a
end
local function calc(d,s,r,qty,fee)
 validateRecipe(r,s); qty=int(qty,1,1000,"Quantity"); fee=int(fee,0,100,"AH cut percent")
 local crafts=math.ceil(qty/r.yield); local made=crafts*r.yield; local result={crafts=crafts,made=made,materials={},cost=0,complete=true}
 local all=listRecipes(d,s); local cache={}
 local function get(id) if cache[id]==nil then cache[id]=priceInfo(d,s,id) or false end; return cache[id] or nil end
 for _,m in ipairs(r.materials) do
  local q=m.qty*crafts; local p=get(m.id); local buy=quote(p,q); local best,source
  for _,sub in ipairs(all) do if sub.output==m.id and sub.id~=r.id then
   local sc=math.ceil(q/sub.yield); local total=0; local ok=true
   for _,sm in ipairs(sub.materials) do
    if sm.id==r.output or sm.id==sub.output then ok=false; break end
    local c=quote(get(sm.id),sm.qty*sc); if not c then ok=false; break end; total=total+c
   end
   if ok and (not best or total<best) then best=total; source=sub.owner end
  end end
  result.materials[#result.materials+1]={name=m.name,id=m.id,qty=q,buy=buy,craft=best,owner=source,price=p}
  if buy then result.cost=result.cost+buy else result.complete=false end
 end
 local sell=get(r.output); result.sell=sell
 if sell then local unit=sell.manual or sell.tiers[1].price; result.gross=unit*made; result.net=math.floor(result.gross*(100-fee)/100); if result.complete then result.profit=result.net-result.cost; if result.cost>0 then result.roi=result.profit/result.cost*100 end end end
 return result
end
G.economy={captureRecipe=captureRecipe,captureBatch=captureBatch,priceInfo=priceInfo,captureAH=captureAH,manualPrice=manualPrice,quote=quote,calc=calc,listRecipes=listRecipes,scope=scope}
local ev=CreateFrame("Frame"); ev:RegisterEvent("ADDON_LOADED"); ev:SetScript("OnEvent",function(self,_,name) if name==ADDON then if GoldonosEconomyDB==nil then GoldonosEconomyDB={schema=1,recipes={},prices={}} end; self:UnregisterEvent("ADDON_LOADED") end end)
local function money(v)
 if v==nil then return "UNKNOWN" end
 local sign=v<0 and "-" or ""; v=math.abs(math.floor(v)); return string.format("%s%dg %02ds %02dc",sign,math.floor(v/10000),math.floor(v/100)%100,v%100)
end
local function stamp(p,now) if not p then return "missing price" end; return p.source..", age "..math.max(0,math.floor((now-p.stamp)/60)).." min"..(p.partial and ", first 100 tiers only" or "") end
local panel,report,status,rule,recipeID,qty,fee,itemID,unitPrice
local scroll,filters,rowButtons,headers,pageText,prevPage,nextPage,stockButton
local listPage=1; local selected; local useStock=false; local sortProfit=true
local calculate
local function positive(s,label,max) if type(s)~="string" or not s:match("^%d+$") then refuse(label..": enter whole number") end; return int(tonumber(s),1,max,label) end
local function market() return text(rule:GetText(),"Ruleset"):upper() end
local function setReport(s)
 if rowButtons then for _,b in ipairs(rowButtons) do b:Hide() end; for _,h in ipairs(headers) do h:Hide() end; pageText:Hide(); prevPage:Hide(); nextPage:Hide() end
 if scroll then scroll:Show() end; report:ClearFocus(); report:SetText(s); report:SetCursorPosition(0)
end
local function professionIndex(scope)
 local region,faction=scope:match("^(%d+):([^:]+):"); local index={}
 for _,line in pairs(GoldonosTrackerDB.rows) do local _,_,t=G.trackerCodec.parse(line); if t and t[1]=="R" and t[3]=="Region:"..region and t[4]==faction then
  for i=9,#t,2 do index[t[2]..":"..t[i]]=t[7] end
 end end
 return index
end
local function settings()
 local q=positive(qty:GetText(),"Quantity",1000); local f=fee:GetText(); if not f:match("^%d+$") then refuse("Enter AH fee percent") end
 return q,int(tonumber(f),0,100,"AH fee")
end
local function renderList()
 local s=scope(market()); local d=db(); local q,f=settings(); local rows={}; local professions=professionIndex(s)
 local cache={}; local function get(id) if cache[id]==nil then cache[id]=priceInfo(d,s,id) or false end; return cache[id] or nil end
 local function match(v,input) return v:lower():find(input:GetText():lower(),1,true)~=nil end
 for _,r in ipairs(listRecipes(d,s)) do
  local prof=r.profession or professions[r.owner..":"..r.id] or "Unknown"
  if match(r.name,filters[1]) and match(r.owner,filters[2]) and match(prof,filters[3]) then
   local n=math.ceil(q/r.yield); local cost=0; local valid=true
   for _,m in ipairs(r.materials) do local c=quote(get(m.id),m.qty*n); if not c then valid=false; break end; cost=cost+c end
   local sell=get(r.output); local profit=valid and sell and math.floor((sell.manual or sell.tiers[1].price)*n*r.yield*(100-f)/100)-cost or nil
   rows[#rows+1]={r=r,prof=prof,cost=valid and cost or nil,profit=profit}
  end
 end
 table.sort(rows,function(a,b) if sortProfit and a.profit~=b.profit then if a.profit==nil then return false elseif b.profit==nil then return true else return a.profit>b.profit end end; if a.r.name~=b.r.name then return a.r.name<b.r.name end; if a.r.owner~=b.r.owner then return a.r.owner<b.r.owner end; return a.r.id<b.r.id end)
 local pages=math.max(1,math.ceil(#rows/#rowButtons)); listPage=math.min(pages,math.max(1,listPage)); scroll:Hide()
 for _,h in ipairs(headers) do h:Show() end
 for i,b in ipairs(rowButtons) do
  local z=rows[(listPage-1)*#rowButtons+i]; b.row=z and z.r or nil
  if z then
   b.cols[1]:SetText(z.r.name); b.cols[2]:SetText(z.r.owner.." / "..z.prof); b.cols[3]:SetText(money(z.cost)); b.cols[4]:SetText(z.profit and ((z.profit>=0 and "|cff66dd88" or "|cffff7777")..money(z.profit).."|r") or "UNKNOWN"); b.cols[5]:SetText(z.profit and z.cost>0 and string.format("%.1f%%",z.profit/z.cost*100) or "-"); b:Show()
  else b:Hide() end
 end
 pageText:SetText(string.format("%d recipes | page %d/%d | Buy-all estimate; click a row for full plan",#rows,listPage,pages)); pageText:Show(); prevPage:Show(); nextPage:Show()
 return "Captured schematics only. Filter native profession and Capture next 20 for more."
end
local function renderMissing()
 local s=scope(market()); local d=db(); local region,faction=s:match("^(%d+):([^:]+):"); local lines={"Learned in tracker, schematic missing in this market.","Tracker has no ruleset. Confirm on the actual character; open profession and Capture next 20."}; local have={}
 for _,r in ipairs(listRecipes(d,s)) do have[r.owner..":"..r.id]=true end
 local missing={}
 for _,line in pairs(GoldonosTrackerDB.rows) do local _,_,t=G.trackerCodec.parse(line); if t and t[1]=="R" and t[3]=="Region:"..region and t[4]==faction then
  for i=9,#t,2 do if not have[t[2]..":"..t[i]] then missing[#missing+1]=t[2].." / "..t[7].." | "..t[i+1].." ["..t[i].."]" end end
 end end
 table.sort(missing); for _,line in ipairs(missing) do lines[#lines+1]=line end; setReport(table.concat(lines,"\n"):sub(1,60000)); return "Missing schematics: "..#missing
end
local function renderPrices()
 local s=scope(market()); local d=db(); local now=int(GetServerTime(),1,4102444800,"Server time"); local lines={"Faction AH market: "..s,"Unit prices and observed external supply (not sales):"}; local rows={}; local n=0
 for _,p in pairs(d.prices) do n=n+1; if n>1000 then refuse("Price DB cap") end; if tbl(p,"Price").scope==s then rows[#rows+1]=priceInfo(d,s,int(p.id,1,10^7,"Item ID")) end end
 table.sort(rows,function(a,b) return a.name<b.name end)
 for _,p in ipairs(rows) do local supply=0; for _,t in ipairs(p.tiers or {}) do supply=supply+t.qty end; lines[#lines+1]=p.id.." | "..p.name.." | "..money(p.manual or p.tiers[1].price).."/unit | "..(p.manual and "depth unknown" or (supply.." observed units")).." | "..stamp(p,now) end
 if #rows==0 then lines[#lines+1]="No prices saved. Open a commodity in native AH Buy tab and click Capture AH item, or enter a manual unit price." end
 setReport(table.concat(lines,"\n"):sub(1,60000)); return "Saved prices: "..#rows
end
calculate=function()
 local s=scope(market()); local d=db(); local id=positive(recipeID:GetText(),"Recipe ID",10^7); local q,f=settings()
 local r; for _,x in ipairs(listRecipes(d,s)) do if x.id==id then if selected==x then r=x; break elseif not r or x.stamp>r.stamp then r=x end end end; if not r then refuse("Capture this recipe schematic first") end
 local z=calc(d,s,r,q,f); local now=int(GetServerTime(),1,4102444800,"Server time"); local l={r.name.." | "..r.owner.." | "..s,"Requested "..q.." units; "..z.crafts.." crafts; "..z.made.." produced (all sold in estimate).","Output #"..r.output.." | "..stamp(z.sell,now),"\nMaterials (all bought, full replacement cost):"}
 for _,m in ipairs(z.materials) do l[#l+1]=m.qty.." x "..m.name.." ["..m.id.."] | buy "..money(m.buy).." | "..stamp(m.price,now); if m.craft then l[#l+1]="  Make component: "..money(m.craft).." ("..m.owner.."; independent one-level estimate)" end end
 l[#l+1]="\nBuy-all materials: "..money(z.complete and z.cost or nil); l[#l+1]="Gross sale estimate: "..money(z.gross); l[#l+1]="After "..f.."% AH cut: "..money(z.net); l[#l+1]="Estimated profit: "..money(z.profit)..(z.roi and string.format(" | ROI %.1f%%",z.roi) or "")
 if G.economy.plan then
  local stock,when={},nil
  if useStock then stock,when=G.economy.savedStock(GoldonosTrackerDB.rows,s,r.owner) end
  l[#l+1]="\nChain plans | stock "..(useStock and (when and ("assumed same ruleset; "..r.owner..", age "..math.max(0,math.floor((now-when)/60)).." min") or "no saved bags") or "off")
  local plans={}; local missing={}
  for _,mode in ipairs({"buy","craft","best"}) do
   local ok,p,miss=pcall(G.economy.plan,d,s,r,q,mode,stock)
   if ok and p then plans[mode]=p elseif not ok then l[#l+1]="Plan "..mode..": limit or unavailable" end
   if ok and miss then for mid in pairs(miss) do missing[mid]=true end end
  end
  local best=plans.best
  for _,mode in ipairs({"buy","craft"}) do local p=plans[mode]; if p and p.total and (not best or not best.total or p.total<best.total) then best=p end end
  plans.best=best
  for _,mode in ipairs({"buy","craft","best"}) do local p=plans[mode]; local name=mode=="buy" and "Buy All" or mode=="craft" and "Craft All (known components)" or "Best found (heuristic)"; l[#l+1]=name..": "..money(p and p.total)..(p and (" | cash "..money(p.cash).." | stock value "..(p.unknown and "UNKNOWN" or money(p.value)).." | est. profit "..money(p.total and z.net and z.net-p.total or nil)) or "") end
  if best and best.total and plans.buy and plans.buy.total then l[#l+1]="Savings vs Buy All: "..money(plans.buy.total-best.total)..(plans.buy.total>0 and string.format(" (%.1f%%)",(1-best.total/plans.buy.total)*100) or "") end
  if best then
   l[#l+1]="\nShopping list (best found):"; local ids={}; for mid in pairs(best.buy) do ids[#ids+1]=mid end; table.sort(ids)
   for _,mid in ipairs(ids) do local count=best.buy[mid]; local p=priceInfo(d,s,mid); local c=quote(p,count); local first=p.manual or p.tiers[1].price; l[#l+1]=count.." x "..p.name.." ["..mid.."] | "..money(c).." | avg "..string.format("%.2fc",c/count).." | impact "..(p.manual and "UNKNOWN (manual)" or string.format("%.2f%%",(c/count/first-1)*100)) end
   local craftLines={}; for name,n in pairs(best.made) do craftLines[#craftLines+1]=n.." crafts: "..name end; table.sort(craftLines); for _,line in ipairs(craftLines) do l[#l+1]=line end
   for mid,n in pairs(best.used) do l[#l+1]="Use "..n.." saved stock ["..mid.."]" end
  end
  local ids={}; for mid in pairs(missing) do ids[#ids+1]=mid end; table.sort(ids); if #ids>0 then l[#l+1]="\nMissing price / insufficient depth in explored alternatives:"; local names={}; for _,rr in ipairs(listRecipes(d,s)) do names[rr.output]=rr.name; for _,m in ipairs(rr.materials) do names[m.id]=m.name end end; for _,mid in ipairs(ids) do l[#l+1]=(names[mid] or "Item").." ["..mid.."]" end end
 end
 l[#l+1]="No deposit losses, sale probability, cooldowns or vendor costs modeled. Stock valued at lowest observed ask. Prices are not sales. Best found is not guaranteed globally optimal; verify tradeability and alt transfers."
 setReport(table.concat(l,"\n")); return "Calculation updated; verify prices and availability."
end
local function action(fn)
 local ok,msg=pcall(fn); if type(issecretvalue)=="function" and not issecretvalue(msg) and type(msg)=="string" then status:SetText((ok and "" or "Refused: ")..msg:gsub("[%c|]"," "):sub(1,300)) else status:SetText("Refused: unavailable") end
end
local function open()
 G.economyGate()
 if not panel then
  panel=CreateFrame("Frame",nil,UIParent); panel:SetSize(750,620); panel:SetPoint("CENTER"); panel:SetFrameStrata("DIALOG"); panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton"); panel:SetScript("OnDragStart",panel.StartMoving); panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
  local bg=panel:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.06,0.07,0.09,0.97)
  local function label(s,x,y,w,font) local f=panel:CreateFontString(nil,"OVERLAY",font or "GameFontNormal"); f:SetPoint("TOPLEFT",x,y); f:SetWidth(w); f:SetJustifyH("LEFT"); f:SetText(s); return f end
  local function input(s,x,y,w,max) local e=CreateFrame("EditBox",nil,panel,"InputBoxTemplate"); e:SetSize(w,24); e:SetPoint("TOPLEFT",x,y); e:SetAutoFocus(false); e:SetMaxLetters(max); e:SetText(s); e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); return e end
  local function button(s,x,y,w,fn) local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate"); b:SetSize(w,26); b:SetPoint("TOPLEFT",x,y); b:SetText(s); b:SetScript("OnClick",fn); return b end
  label("Goldonos 0.2.1-dev | Crafting & Market",16,-14,600,"GameFontNormalLarge")
  local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT"); close:SetScript("OnClick",function() panel:Hide() end)
  label("Faction AH only - set ruleset",16,-44,240); rule=input("",260,-39,70,3)
  for i,v in ipairs({"PVP","PVE","HC"}) do button(v,340+(i-1)*65,-39,60,function() rule:SetText(v); action(renderList) end) end
  button("Back",650,-39,80,function() panel:Hide(); G.openTracker() end)
  button("Capture recipe",16,-76,145,function() action(function() local msg,id=captureRecipe(market()); recipeID:SetText(tostring(id)); selected=nil; renderList(); return msg end) end)
  button("Capture AH item",166,-76,155,function() action(function() local msg=captureAH(market()); renderPrices(); return msg end) end)
  button("Recipe list",326,-76,115,function() listPage=1; action(renderList) end); button("Prices",446,-76,100,function() action(renderPrices) end); button("Capture next 20",550,-76,180,function() action(function() local msg=captureBatch(market()); action(renderList); return msg end) end)
  label("Manual unit price (copper)",16,-117,225); itemID=input("",250,-112,110,8); unitPrice=input("",375,-112,125,10); button("Save price",515,-112,110,function() action(function() local msg=manualPrice(market(),positive(itemID:GetText(),"Item ID",10^7),positive(unitPrice:GetText(),"Unit copper",10^9)); renderPrices(); return msg end) end)
  label("Recipe spell ID",16,-157,125); recipeID=input("",145,-152,110,8); label("Units",270,-157,50); qty=input("10",320,-152,50,4)
  for i,v in ipairs({1,10,100}) do button(tostring(v),378+(i-1)*48,-152,45,function() qty:SetText(tostring(v)) end) end
  label("AH cut %",530,-157,75); fee=input("5",608,-152,42,3); button("Calc",657,-152,74,function() action(calculate) end)
  status=label("Select your actual ruleset. Use faction AH only (NOT neutral). Open your own learned item recipe or a commodity in native AH Buy. Wait 5s between captures.",16,-190,710,"GameFontHighlightSmall"); status:SetJustifyV("TOP")
  label("Recipe",16,-225,85); label("Owner",215,-225,70); label("Profession",391,-225,90)
  filters={input("",72,-220,132,80),input("",270,-220,110,80),input("",465,-220,100,80)}
  button("Filter",570,-220,65,function() listPage=1; action(renderList) end); button("Sort",640,-220,80,function() sortProfit=not sortProfit; listPage=1; action(renderList) end)
  stockButton=button("Stock: OFF",16,-251,130,function() useStock=not useStock; stockButton:SetText(useStock and "Stock: ON" or "Stock: OFF"); status:SetText(useStock and "Stock uses saved recipe-owner bags; confirm same ruleset and freshness." or "Stock disabled.") end)
  label("Stock opt-in; table is buy-all without stock.",155,-256,370,"GameFontHighlightSmall"); button("Missing recipes",555,-251,165,function() action(renderMissing) end)
  scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",16,-285); scroll:SetPoint("BOTTOMRIGHT",-35,20)
  report=CreateFrame("EditBox",nil,scroll); report:SetMultiLine(true); report:SetAutoFocus(false); report:SetFontObject(GameFontHighlightSmall); report:SetWidth(690); report:SetMaxLetters(60000); report:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); scroll:SetScrollChild(report)
  local xs={8,215,420,525,635}; local ws={205,202,103,108,65}; headers={}; rowButtons={}
  for i,name in ipairs({"Recipe","Owner / profession","Cost","Profit","ROI"}) do headers[i]=label(name,16+xs[i],-286,ws[i],"GameFontHighlightSmall") end
  for i=1,7 do
   local b=button("",16,-305-(i-1)*35,700,function() local r=rowButtons[i].row; if r then selected=r; recipeID:SetText(tostring(r.id)); action(calculate) end end); b:SetSize(700,32); b.cols={}
   for j=1,5 do local col=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); col:SetPoint("TOPLEFT",xs[j],-4); col:SetSize(ws[j],27); col:SetJustifyH("LEFT"); b.cols[j]=col end
   rowButtons[i]=b
  end
  prevPage=button("Prev",16,-574,65,function() listPage=math.max(1,listPage-1); action(renderList) end); nextPage=button("Next",86,-574,65,function() listPage=listPage+1; action(renderList) end); pageText=label("",160,-579,555,"GameFontHighlightSmall")
  setReport("No market selected. Faction AH only; do not capture at neutral AH. Prices are snapshots, not live sales.")
 end
 panel:Show()
end
G.openEconomy=open
G.closeEconomy=function() if panel then panel:Hide() end end

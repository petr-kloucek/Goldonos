-- Goldonos 0.2.0-dev: bounded, manual crafting and commodity price snapshots.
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
local function captureRecipe(rule)
 local d,s,stamp=start(rule); local T=G.economyOwnProfession(); local pid=G.economySelectedProfession(T)
 local first,surname=UnitNameUnmodified("player"); local owner=text(text(first,"First name").." "..text(surname,"Surname"),"Character")
 local page=tbl(ProfessionsFrame.CraftingPage,"Crafting page"); local form=tbl(page.SchematicForm,"Schematic form")
 if not isbool(form:IsShown(),"Schematic visible") then refuse("Select a learned item recipe in your profession") end
 local info=tbl(form:GetRecipeInfo(),"Selected recipe"); local id=int(info.recipeID,1,10^7,"Recipe spell ID")
 if not isbool(info.learned,"Learned") or not isbool(T.IsRecipeInSkillLine(id,pid),"Skill line") then refuse("Recipe not learned in selected profession") end
 for _,k in ipairs({"disabled","supportsQualities","supportsCraftingStats","isRecraft","isDummyRecipe","isGatheringRecipe","isEnchantingRecipe","isSalvageRecipe"}) do if isbool(info[k],k) then refuse("Unsupported recipe: "..k) end end
 local sc=tbl(T.GetRecipeSchematic(id,false),"Recipe schematic")
 if int(sc.recipeID,1,10^7,"Schematic recipe ID")~=id or isbool(sc.isRecraft,"Recraft") then refuse("Wrong recipe schematic") end
 if not Enum or not Enum.TradeskillRecipeType or int(sc.recipeType,0,100,"Recipe type")~=Enum.TradeskillRecipeType.Item then refuse("Only item recipes supported") end
 local out=int(sc.outputItemID,1,10^7,"Output item ID"); local lo=int(sc.quantityMin,1,1000,"Min output"); local hi=int(sc.quantityMax,1,1000,"Max output"); if lo~=hi then refuse("Variable output not supported yet") end
 local slots=sc.reagentSlotSchematics; local n=validList(slots,12,"Reagent slots"); if n==0 then refuse("No supported material slots") end
 local mats={}; local by={}
 for i=1,n do
  local slot=tbl(slots[i],"Reagent slot")
  if not isbool(slot.required,"Required slot") or isbool(slot.hiddenInCraftingForm,"Hidden slot") then refuse("Optional/hidden reagent not supported") end
  if not Enum.CraftingReagentType or int(slot.reagentType,0,100,"Reagent type")~=Enum.CraftingReagentType.Basic then refuse("Non-basic reagent") end
  if validList(slot.variableQuantities,12,"Variable quantities")~=0 or validList(slot.reagents,1,"Reagent alternatives")~=1 then refuse("Variable/alternative reagent not supported") end
  local r=tbl(slot.reagents[1],"Reagent"); if issecretvalue(r.currencyID) or r.currencyID~=nil then refuse("Currency reagent not supported") end
  local mid=int(r.itemID,1,10^7,"Material item ID"); local q=int(slot.quantityRequired,1,1000,"Material quantity")
  if by[mid] then by[mid].qty=by[mid].qty+q else local m={id=mid,qty=q,name=itemName(mid)}; by[mid]=m; mats[#mats+1]=m end
 end
 G.economyOwnProfession(); if G.economySelectedProfession(T)~=pid then refuse("Profession changed") end
 local current=tbl(form:GetRecipeInfo(),"Selected recipe"); if int(current.recipeID,1,10^7,"Selected recipe ID")~=id then refuse("Recipe changed") end
 local row={scope=s,owner=owner,stamp=stamp,id=id,name=text(info.name,"Recipe name"),output=out,yield=lo,materials=mats}
 save(d.recipes,s..":"..owner..":"..id,row,500); return "Saved "..row.name.." (#"..id..")",id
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
G.economy={captureRecipe=captureRecipe,captureAH=captureAH,manualPrice=manualPrice,quote=quote,calc=calc,listRecipes=listRecipes,scope=scope}
local ev=CreateFrame("Frame"); ev:RegisterEvent("ADDON_LOADED"); ev:SetScript("OnEvent",function(self,_,name) if name==ADDON then if GoldonosEconomyDB==nil then GoldonosEconomyDB={schema=1,recipes={},prices={}} end; self:UnregisterEvent("ADDON_LOADED") end end)
local function money(v) return v and string.format("%.4fg",v/10000) or "UNKNOWN / insufficient depth" end
local function stamp(p,now) if not p then return "missing price" end; return p.source..", age "..math.max(0,math.floor((now-p.stamp)/60)).." min"..(p.partial and ", first 100 tiers only" or "") end
local panel,report,status,rule,recipeID,qty,fee,itemID,unitPrice
local function positive(s,label,max) if type(s)~="string" or not s:match("^%d+$") then refuse(label..": enter whole number") end; return int(tonumber(s),1,max,label) end
local function market() return text(rule:GetText(),"Ruleset"):upper() end
local function setReport(s) report:ClearFocus(); report:SetText(s); report:SetCursorPosition(0) end
local function renderList()
 local s=scope(market()); local d=db(); local lines={"Faction AH market (user-selected, NOT neutral): "..s,"Captured schematics across your characters (not a complete recipe catalog):"}
 for _,r in ipairs(listRecipes(d,s)) do lines[#lines+1]=r.id.." | "..r.name.." | "..r.owner.." | output #"..r.output end
 lines[#lines+1]="\nOther learned recipes in tracker (ruleset not recorded there):"
 if type(GoldonosTrackerDB)=="table" and type(GoldonosTrackerDB.rows)=="table" then
  local n=0; local snapshots={}; for _,line in pairs(GoldonosTrackerDB.rows) do n=n+1; if n>500 then refuse("Tracker cap") end; local _,_,t=G.trackerCodec.parse(line); if t and t[1]=="R" then snapshots[#snapshots+1]=t end end
  table.sort(snapshots,function(a,b) return a[2]..a[7]<b[2]..b[7] end)
  for _,t in ipairs(snapshots) do local ids={}; for i=9,#t,2 do ids[#ids+1]=t[i+1].." ["..t[i].."]" end; lines[#lines+1]=t[2].." / "..t[7]..": "..table.concat(ids,", ") end
 end
 setReport(table.concat(lines,"\n"):sub(1,60000)); return "Select a recipe in your native profession, then Capture recipe."
end
local function renderPrices()
 local s=scope(market()); local d=db(); local now=int(GetServerTime(),1,4102444800,"Server time"); local lines={"Faction AH market: "..s,"Unit prices and observed external supply (not sales):"}; local rows={}; local n=0
 for _,p in pairs(d.prices) do n=n+1; if n>1000 then refuse("Price DB cap") end; if tbl(p,"Price").scope==s then rows[#rows+1]=priceInfo(d,s,int(p.id,1,10^7,"Item ID")) end end
 table.sort(rows,function(a,b) return a.name<b.name end)
 for _,p in ipairs(rows) do local supply=0; for _,t in ipairs(p.tiers or {}) do supply=supply+t.qty end; lines[#lines+1]=p.id.." | "..p.name.." | "..money(p.manual or p.tiers[1].price).."/unit | "..(p.manual and "depth unknown" or (supply.." observed units")).." | "..stamp(p,now) end
 if #rows==0 then lines[#lines+1]="No prices saved. Open a commodity in native AH Buy tab and click Capture AH item, or enter a manual unit price." end
 setReport(table.concat(lines,"\n"):sub(1,60000)); return "Saved prices: "..#rows
end
local function calculate()
 local s=scope(market()); local d=db(); local id=positive(recipeID:GetText(),"Recipe ID",10^7); local q=positive(qty:GetText(),"Quantity",1000)
 local f=fee:GetText(); if not f:match("^%d+$") then refuse("Enter AH fee percent") end; f=int(tonumber(f),0,100,"AH fee")
 local r; for _,x in ipairs(listRecipes(d,s)) do if x.id==id then if not r or x.stamp>r.stamp then r=x end end end; if not r then refuse("Capture this recipe schematic first") end
 local z=calc(d,s,r,q,f); local now=int(GetServerTime(),1,4102444800,"Server time"); local l={r.name.." | "..r.owner.." | "..s,"Requested "..q.." units; "..z.crafts.." crafts; "..z.made.." produced (all sold in estimate).","Output #"..r.output.." | "..stamp(z.sell,now),"\nMaterials (all bought, full replacement cost):"}
 for _,m in ipairs(z.materials) do l[#l+1]=m.qty.." x "..m.name.." ["..m.id.."] | buy "..money(m.buy).." | "..stamp(m.price,now); if m.craft then l[#l+1]="  Make component: "..money(m.craft).." ("..m.owner.."; independent one-level estimate)" end end
 l[#l+1]="\nBuy-all materials: "..money(z.complete and z.cost or nil); l[#l+1]="Gross sale estimate: "..money(z.gross); l[#l+1]="After "..f.."% AH cut: "..money(z.net); l[#l+1]="Estimated profit: "..money(z.profit)..(z.roi and string.format(" | ROI %.1f%%",z.roi) or "")
 l[#l+1]="No deposit losses, sale probability, cooldowns, vendor costs or inventory discounts modeled. Listed prices are not completed sales. Component estimates are not a combined optimized shopping plan."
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
  label("Goldonos 0.2.0-dev | Crafting & Market",16,-14,600,"GameFontNormalLarge")
  local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT"); close:SetScript("OnClick",function() panel:Hide() end)
  label("Faction AH only - set ruleset",16,-44,240); rule=input("",260,-39,70,3)
  for i,v in ipairs({"PVP","PVE","HC"}) do button(v,340+(i-1)*65,-39,60,function() rule:SetText(v); action(renderList) end) end
  button("Back",650,-39,80,function() panel:Hide(); G.openTracker() end)
  button("Capture recipe",16,-76,145,function() action(function() local msg,id=captureRecipe(market()); recipeID:SetText(tostring(id)); renderList(); return msg end) end)
  button("Capture AH item",166,-76,155,function() action(function() local msg=captureAH(market()); renderPrices(); return msg end) end)
  button("Recipe list",326,-76,115,function() action(renderList) end); button("Prices",446,-76,100,function() action(renderPrices) end)
  label("Manual unit price (copper)",16,-117,225); itemID=input("",250,-112,110,8); unitPrice=input("",375,-112,125,10); button("Save price",515,-112,110,function() action(function() local msg=manualPrice(market(),positive(itemID:GetText(),"Item ID",10^7),positive(unitPrice:GetText(),"Unit copper",10^9)); renderPrices(); return msg end) end)
  label("Recipe spell ID",16,-157,125); recipeID=input("",145,-152,110,8); label("Units",270,-157,50); qty=input("10",320,-152,50,4)
  for i,v in ipairs({1,10,100}) do button(tostring(v),378+(i-1)*48,-152,45,function() qty:SetText(tostring(v)) end) end
  label("AH cut %",530,-157,75); fee=input("5",608,-152,42,3); button("Calc",657,-152,74,function() action(calculate) end)
  status=label("Select your actual ruleset. Use faction AH only (NOT neutral). Open your own learned item recipe or a commodity in native AH Buy. Wait 5s between captures.",16,-190,710,"GameFontHighlightSmall"); status:SetJustifyV("TOP")
  local scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",16,-250); scroll:SetPoint("BOTTOMRIGHT",-35,20)
  report=CreateFrame("EditBox",nil,scroll); report:SetMultiLine(true); report:SetAutoFocus(false); report:SetFontObject(GameFontHighlightSmall); report:SetWidth(690); report:SetMaxLetters(60000); report:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); scroll:SetScrollChild(report); setReport("No market selected. Faction AH only; do not capture at neutral AH. Prices are snapshots, not live sales.")
 end
 panel:Show()
end
G.openEconomy=open
G.closeEconomy=function() if panel then panel:Hide() end end

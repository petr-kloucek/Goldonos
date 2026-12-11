-- Goldonos 0.2.0-dev. Manual read-only snapshots and local text sync.
local ADDON, G = ...
local MAX_BYTES, MAX_ROWS, MAX_RECIPES, MAX_SLOTS = 200000, 500, 250, 200
local function word(s) return type(s)=="string" and #s>0 and #s<=150 and not s:find("[%c|]") end
local function integer(n,lo,hi) return type(n)=="number" and n==math.floor(n) and n>=lo and n<=hi end
local function split(s)
 local t={}; for v in (s.."\t"):gmatch("(.-)\t") do t[#t+1]=v end; return t
end
local function key(t) return table.concat({t[2],t[3],t[4],t[1],t[1]=="R" and t[6] or ""},"\t") end
local function parse(line)
 if type(line)~="string" or #line>60000 or line:gsub("\t",""):find("[%c|]") then return end
 local t=split(line); local k=t[1]; local stamp=tonumber(t[5]); if not word(t[2]) or not word(t[3]) or not word(t[4]) or not integer(stamp,1,4102444800) then return end
 local function n(i,a,b) return type(t[i])=="string" and t[i]:match("^%d+$") and string.format("%.0f",tonumber(t[i]))==t[i] and integer(tonumber(t[i]),a,b) end
 if not n(5,1,4102444800) then return end
 if k=="C" then if #t~=7 or not n(6,1,1000) or not n(7,0,10^12) then return end
 elseif k=="S" then
  if (#t-5)%4~=0 or #t>25 then return end
  local seen={}; for i=6,#t,4 do if not n(i,1,10^7) or not word(t[i+1]) or not n(i+2,0,10000) or not n(i+3,1,10000) or tonumber(t[i+2])>tonumber(t[i+3]) or seen[tonumber(t[i])] then return end; seen[tonumber(t[i])]=true end
 elseif k=="R" then
  if #t<8 or (#t-8)%2~=0 or #t>8+MAX_RECIPES*2 or not n(6,1,10^7) or not word(t[7]) or not n(8,0,MAX_RECIPES) or (#t-8)/2+tonumber(t[8])>MAX_RECIPES then return end
  local seen={}; for i=9,#t,2 do if not n(i,1,10^7) or not word(t[i+1]) or seen[tonumber(t[i])] then return end; seen[tonumber(t[i])]=true end
 elseif k=="B" then
  if (#t-5)%3~=0 or #t>5+MAX_SLOTS*3 then return end
  local seen={}; for i=6,#t,3 do if not n(i,1,10^7) or not n(i+1,1,10^8) or not word(t[i+2]) or seen[tonumber(t[i])] then return end; seen[tonumber(t[i])]=true end
 else return end
 return key(t),stamp,t
end
local function checksum(s)
 local a,b=1,0; for i=1,#s do a=(a+s:byte(i))%65521; b=(a+b)%65521 end; return string.format("%08x",b*65536+a)
end
local function export(rows)
 if type(rows)~="table" then return end
 local lines={}; local bytes=20
 for k,line in pairs(rows) do
  if parse(line)~=k or #lines>=MAX_ROWS then return end
  bytes=bytes+#line+1; if bytes>MAX_BYTES then return end; lines[#lines+1]=line
 end
 table.sort(lines); local body=table.concat(lines,"\n"); return "GOLDONOS-1:"..checksum(body).."\n"..body
end
local function decode(s)
 if type(s)~="string" or #s>MAX_BYTES then return end
 s=s:gsub("\r\n","\n"); local hash,body=s:match("^GOLDONOS%-1:(%x%x%x%x%x%x%x%x)\n(.*)$"); if not hash or checksum(body)~=hash then return end
 local rows={}; local count=0; if body=="" then return rows end
 for line in (body.."\n"):gmatch("(.-)\n") do
  local k=parse(line); if not k or rows[k] or count>=MAX_ROWS then return end; rows[k]=line; count=count+1
 end
 return rows
end
local function merge(old,new)
 local out={}; for k,v in pairs(old) do out[k]=v end
 for k,v in pairs(new) do local _,stamp=parse(v); local _,prev=parse(out[k]); if not stamp then return end; if not prev or stamp>prev then out[k]=v end end
 if not export(out) then return end; return out
end
G.trackerCodec={parse=parse,export=export,decode=decode,merge=merge}
local function clean(v,t)
 if type(issecretvalue)~="function" or issecretvalue(v) or type(v)~=t then error("Restricted or unavailable value") end; return v
end
local function num(v,a,b) v=clean(v,"number"); if not integer(v,a,b) then error("Invalid number") end; return v end
local function str(v,label)
 label=label or "text"
 if type(issecretvalue)~="function" or issecretvalue(v) or type(v)~="string" then error(label..": restricted or unavailable",0) end
 if not word(v) then error(label..": "..(#v==0 and "empty" or "invalid length or characters"),0) end
 return v
end
-- Forever is realmless. Never request realm identifiers or reconstruct layers.
-- The full two-part character name is unique within its region.
local function characterName()
 if type(UnitNameUnmodified)~="function" then error("Full character name API unavailable",0) end
 local first,surname=UnitNameUnmodified("player")
 return str(str(first,"First name").." "..str(surname,"Surname"),"Full character name")
end
local function regionName()
 if type(GetCurrentRegion)~="function" then error("Region API unavailable",0) end
 return "Region:"..string.format("%.0f",num(GetCurrentRegion(),1,10000))
end
local function factionName()
 return str(UnitFactionGroup("player"),"Faction")
end
local function gate()
 local _,build,_,interface=GetBuildInfo(); if clean(build,"string")~="71346" or num(interface,1,1000000)~=16001 then error("Client build not audited") end
 if type(InCombatLockdown)~="function" or clean(InCombatLockdown(),"boolean")~=false then error("Unavailable in combat") end
 if type(GoldonosTrackerDB)~="table" or GoldonosTrackerDB.schema~=1 or not export(GoldonosTrackerDB.rows) then error("Database unavailable; keep backup") end
end
local last
local function beginCapture()
 gate(); local stamp=num(GetServerTime(),1,4102444800); if last and stamp-last<5 then error("Wait 5 seconds between captures",0) end; last=stamp
 return {characterName(),regionName(),factionName(),stamp}
end
local function identity(kind,context)
 local c=context or beginCapture()
 return {kind,c[1],c[2],c[3],c[4]}
end
local function commit(t)
 for i,v in ipairs(t) do if type(v)=="number" then t[i]=string.format("%.0f",v) end end
 local line=table.concat(t,"\t"); local k=parse(line); if not k then error("Invalid snapshot") end
 local old=GoldonosTrackerDB.rows; local _,prev=parse(old[k]); local _,stamp=parse(line); if prev and stamp<prev then error("Newer snapshot retained") end
 local out={}; for a,b in pairs(old) do out[a]=b end; out[k]=line
 if not export(out) then error("Database limit; previous data retained") end; GoldonosTrackerDB.rows=out
end
local function character(context)
 local t=identity("C",context); t[6]=num(UnitLevel("player"),1,1000); t[7]=num(GetMoney(),0,10^12); commit(t); return "Character captured"
end
local function skills(context)
 local t=identity("S",context); local a,b,c,d,e=GetProfessions(); local indices={a,b,c,d,e}; local seen={}
 for i=1,5 do local idx=indices[i]; if issecretvalue(idx) then error("Restricted profession index") end; if idx~=nil then
  local name,_,rank,cap,_,_,id=GetProfessionInfo(num(idx,1,10000)); id=num(id,1,10^7)
  if not seen[id] then seen[id]=true; t[#t+1]=id; t[#t+1]=str(name,"Profession name"); t[#t+1]=num(rank,0,10000); t[#t+1]=num(cap,1,10000) end
 end end
 commit(t); return "Profession skills captured"
end
local function ownProfession()
 local T=C_TradeSkillUI; if not T or not ProfessionsFrame or clean(ProfessionsFrame:IsShown(),"boolean")~=true then error("Open your own profession first") end
 for _,name in ipairs({"IsTradeSkillLinked","IsTradeSkillGuild","IsNPCCrafting","IsRuneforging","IsDataSourceChanging"}) do if type(T[name])~="function" or clean(T[name](),"boolean")~=false then error("Profession source not confirmed: "..name) end end
 return T
end
local function recipeNumber(v,a,b,label)
 if type(issecretvalue)~="function" or issecretvalue(v) or type(v)~="number" then error(label..": restricted or unavailable",0) end
 if not integer(v,a,b) then error(label..": invalid number",0) end
 return v
end
local function selectedProfession(T)
 local p=clean(T.GetChildProfessionInfo(),"table")
 local id=recipeNumber(p.professionID,0,10^7,"Child profession ID")
 if id==0 then
  p=clean(T.GetBaseProfessionInfo(),"table")
  id=recipeNumber(p.professionID,1,10^7,"Base profession ID")
 end
 return id,str(p.professionName,"Recipe profession name")
end
G.economyGate=gate
G.economyOwnProfession=ownProfession
G.economySelectedProfession=selectedProfession
local function recipes(context)
 local t=identity("R",context); local T=ownProfession()
 local cid,pname=selectedProfession(T); t[6]=cid; t[7]=pname; t[8]=0
 if type(T.GetFilteredRecipeIDs)~="function" or type(T.IsRecipeInSkillLine)~="function" then error("Visible recipe list API unavailable",0) end
 local ids=clean(T.GetFilteredRecipeIDs(),"table"); local seen={}; local count=0
 for k,v in pairs(ids) do
  recipeNumber(k,1,10^7,"Recipe list index"); recipeNumber(v,1,10^7,"Recipe spell ID")
  count=count+1; if count>MAX_RECIPES then error("Recipe cap exceeded; show learned recipes only and retry",0) end
 end
 if count==0 then error("No visible recipes; clear the profession search and filters",0) end
 local learned={}
 for _,id in pairs(ids) do
  if not seen[id] then
   seen[id]=true
   if clean(T.IsRecipeInSkillLine(id,cid),"boolean")==true then
    local raw=T.GetRecipeInfo(id); if issecretvalue(raw) then error("Restricted recipe",0) end
    if raw~=nil then
     local r=clean(raw,"table")
     if clean(r.learned,"boolean")==true then
      learned[id]=true; t[#t+1]=id; t[#t+1]=str(r.name,"Recipe name")
     else t[8]=t[8]+1 end
    else t[8]=t[8]+1 end
   else t[8]=t[8]+1 end
  end
 end
 if #t==8 then error("No confirmed learned recipes; check profession filters",0) end
 ownProfession(); local finalID=selectedProfession(T)
 if finalID~=cid then error("Profession changed during capture",0) end
 local _,_,old=parse(GoldonosTrackerDB.rows[key(t)])
 if old then
  for i=9,#old,2 do
   if not learned[tonumber(old[i])] then error("Filtered list misses saved recipes; previous snapshot retained",0) end
  end
 end
 commit(t); return "Learned recipes captured (visible list; partial)"
end
local function bags(context)
 local t=identity("B",context); local items={}; local slots=0; local B=C_Container
 for bag=0,4 do local n=num(B.GetContainerNumSlots(bag),0,MAX_SLOTS); slots=slots+n; if slots>MAX_SLOTS then error("Bag cap exceeded") end
  for slot=1,n do local raw=B.GetContainerItemInfo(bag,slot); if issecretvalue(raw) then error("Restricted bag slot") end; if raw~=nil then local r=clean(raw,"table"); local id=num(r.itemID,1,10^7); local q=num(r.stackCount,1,10^8); local name=str(r.itemName,"Bag item name"); local x=items[id] or {0,name}; x[1]=x[1]+q; items[id]=x end end
 end
 if slots==0 then error("No bags loaded") end
 for id,x in pairs(items) do t[#t+1]=id; t[#t+1]=x[1]; t[#t+1]=x[2] end; commit(t); return "Backpack and equipped bags captured"
end
local function captureAll()
 local c=beginCapture(); local results={}
 for _,entry in ipairs({{"Character",character},{"Skills",skills},{"Bags",bags},{"Recipes",recipes}}) do
  local ok,msg=pcall(function() gate(); return entry[2](c) end)
  local detail="Unavailable"
  if type(issecretvalue)=="function" and not issecretvalue(msg) and type(msg)=="string" then
   detail=msg:gsub("[%c|]"," "):sub(-160)
  end
  results[#results+1]=entry[1]..": "..(ok and "PASS" or "SKIP/FAIL").." - "..detail
 end
 return table.concat(results,"\n")
end
-- Exposed only for local tests; callers cannot supply an arbitrary capture context.
G.trackerCapture={character=function() return character() end,skills=function() return skills() end,recipes=function() return recipes() end,bags=function() return bags() end,all=captureAll}
local event=CreateFrame("Frame"); event:RegisterEvent("ADDON_LOADED"); event:SetScript("OnEvent",function(self,_,name)
 if name~=ADDON then return end; if GoldonosTrackerDB==nil then GoldonosTrackerDB={schema=1,rows={}} end; self:UnregisterEvent("ADDON_LOADED")
end)
local panel,edit,status,tab,title,prevButton,nextButton; local page=1
local pageCount=1
local labels={C="Characters",S="Professions",R="Recipes",B="Bags",X="Sync"}
local function report(kind)
 local lines={"Saved snapshots (not live; ruleset not tracked) | "..(labels[kind] or kind)}; local data=type(GoldonosTrackerDB)=="table" and GoldonosTrackerDB.rows; local ordered={}
 if not export(data) then return "Database invalid; preserve backup" end
 for _,line in pairs(data) do ordered[#ordered+1]=line end; table.sort(ordered)
 for _,line in ipairs(ordered) do local _,_,t=parse(line); if t[1]==kind then
  lines[#lines+1]="\n"..t[2].." - "..(t[3]:match("^Region:%d+$") and t[3] or "Legacy identity: "..t[3]).." ("..t[4]..") | time "..t[5]
  if kind=="C" then lines[#lines+1]="Level "..t[6].." | "..string.format("%.2fg",tonumber(t[7])/10000)
  elseif kind=="S" then for i=6,#t,4 do lines[#lines+1]=t[i+1].." "..t[i+2].."/"..t[i+3] end
  elseif kind=="R" then lines[#lines+1]=t[7].." | partial; skipped "..t[8]; for i=9,#t,2 do lines[#lines+1]=t[i+1].." ["..t[i].."]" end
  elseif kind=="B" then for i=6,#t,3 do lines[#lines+1]=t[i+2].." x"..t[i+1] end end
 end end
 if #lines==1 then lines[#lines+1]="No saved data yet. Click Capture All." end; pageCount=math.ceil(#lines/100); page=math.max(1,math.min(page,pageCount)); local start=(page-1)*100+1; local out={"Page "..page.." / "..pageCount}; for i=start,math.min(start+99,#lines) do out[#out+1]=lines[i] end; return table.concat(out,"\n")
end
local function output(s) edit:ClearFocus(); edit:SetText(s); edit:SetCursorPosition(0) end
local function refresh()
 if title then title:SetText("Goldonos 0.2.0-dev | "..(labels[tab] or "Characters")) end
 if tab~="X" then output(report(tab)) end
 if prevButton then if tab~="X" and pageCount>1 and page>1 then prevButton:Show() else prevButton:Hide() end end
 if nextButton then if tab~="X" and pageCount>1 and page<pageCount then nextButton:Show() else nextButton:Hide() end end
end
local function action(fn)
 local ok,msg=pcall(fn); local safe="Unavailable"
 if type(issecretvalue)=="function" and not issecretvalue(msg) and type(msg)=="string" then safe=msg:gsub("[%c|]",function(c) return c=="\n" and "\n" or " " end):sub(1,1000) end
 status:SetText(ok and safe or "Action refused: "..safe); refresh()
end
local function open()
 if type(InCombatLockdown)~="function" or type(issecretvalue)~="function" then return G.openDiagnostics() end
 local combat=InCombatLockdown(); if issecretvalue(combat) or combat~=false then return end
 if not panel then
  panel=CreateFrame("Frame",nil,UIParent); panel:SetSize(700,570); panel:SetPoint("CENTER"); panel:SetFrameStrata("DIALOG"); panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton"); panel:SetScript("OnDragStart",panel.StartMoving); panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
  local bg=panel:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.06,0.07,0.09,0.97)
  title=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge"); title:SetPoint("TOPLEFT",15,-12); title:SetText("Goldonos 0.2.0-dev | Characters")
  local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT"); close:SetScript("OnClick",function() panel:Hide() end)
  status=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); status:SetPoint("TOPLEFT",15,-113); status:SetWidth(670); status:SetJustifyH("LEFT"); status:SetJustifyV("TOP"); status:SetText("Read-only. Capture buttons are manual.")
  local scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT",16,-225); scroll:SetPoint("BOTTOMRIGHT",-35,65)
  edit=CreateFrame("EditBox",nil,scroll); edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetFontObject(GameFontHighlightSmall); edit:SetWidth(630); edit:SetMaxLetters(MAX_BYTES); edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); scroll:SetScrollChild(edit)
  local function button(label,x,y,w,fn) local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate"); b:SetSize(w,25); b:SetPoint("TOPLEFT",x,y); b:SetText(label); b:SetScript("OnClick",fn); return b end
  local function choose(k)
  if k~=tab and k=="X" then output("") end
  tab=k; page=1; refresh()
  if k=="X" then status:SetText("Export: copy text with Ctrl+C. On the other PC paste it here, then Merge import. Keep exports private.") end
 end
  button("Characters",15,-40,115,function() choose("C") end); button("Professions",135,-40,115,function() choose("S") end); button("Recipes",255,-40,100,function() choose("R") end); button("Bags",360,-40,90,function() choose("B") end); button("Sync",455,-40,90,function() choose("X") end):Hide(); button("Crafting",455,-40,120,function() if G.openEconomy then local ok,msg=pcall(G.openEconomy); if ok then panel:Hide() else status:SetText("Crafting unavailable; check build and combat") end end end)
  button("Capture All",15,-73,125,function() if tab=="X" then choose("C") end; action(captureAll) end)
  button("Character",145,-73,100,function() choose("C"); action(character) end); button("Skills",250,-73,85,function() choose("S"); action(skills) end); button("Capture recipes",340,-73,125,function() choose("R"); action(recipes) end); button("Capture bags",470,-73,135,function() choose("B"); action(bags) end)
  prevButton=button("Prev page",15,-520,90,function() if tab~="X" then page=math.max(1,page-1); refresh() end end); nextButton=button("Next page",110,-520,90,function() if tab~="X" then page=math.min(pageCount,page+1); refresh() end end)
  button("Export",215,-520,90,function() action(function() gate(); if next(GoldonosTrackerDB.rows)==nil then error("No saved data. Capture All first.",0) end; local s=export(GoldonosTrackerDB.rows); if not s then error("Invalid export") end; tab="X"; output(s); edit:SetFocus(); edit:HighlightText(); return "Copy with Ctrl+C; keep the text private" end) end):Hide()
  button("Merge import",310,-520,125,function() action(function() gate(); if tab~="X" then error("Open Sync") end; local rows=decode(edit:GetText()); if not rows then error("Invalid import") end; local out=merge(GoldonosTrackerDB.rows,rows); if not out then error("Merge limit") end; GoldonosTrackerDB.rows=out; return "Import merged; newer snapshots retained" end) end):Hide()
  button("Diagnostics",550,-520,125,function() panel:Hide(); G.openDiagnostics() end)
 end
 tab=tab or "C"; page=1; refresh(); panel:Show()
end
G.openDiagnostics=SlashCmdList.GOLDONOS
G.openTracker=open
SLASH_GOLDONOS2="/gdns"
SlashCmdList.GOLDONOS=function(msg)
 if G.closeEconomy then G.closeEconomy() end
 if msg=="diag" then if panel then panel:Hide() end; G.openDiagnostics()
 else if G.closeDiagnostics then G.closeDiagnostics() end; open() end
end

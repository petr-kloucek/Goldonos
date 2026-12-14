-- Goldonos 0.2.1-dev: local bounded buy/make planning; no game API calls.
local _,G=...
local E=G.economy
local function clone(s)
 local t={cash=s.cash,value=s.value,unknown=s.unknown,buy={},stock={},used={},spare={},made={}}
 for _,k in ipairs({'buy','stock','used','spare','made'}) do for id,q in pairs(s[k]) do t[k][id]=q end end
 return t
end
local function total(s) if s and not s.unknown then return s.cash+s.value end end
local function compare(a,b)
 if not a then return b end; if not b then return a end
 local x,y=total(a),total(b); if x and y then return y<x and b or a end
 if x then return a end; if y then return b end; return b.cash<a.cash and b or a
end
function E.plan(d,scope,root,qty,mode,stock)
 if type(qty)~='number' or qty<1 or qty>1000 or qty~=math.floor(qty) then error('Invalid plan quantity',0) end
 if mode~='buy' and mode~='craft' and mode~='best' then error('Invalid plan mode',0) end
 local by,prices={},{}; local found=false
 for _,r in ipairs(E.listRecipes(d,scope)) do
  if r==root then found=true end
  local a=by[r.output] or {}; by[r.output]=a; a[#a+1]=r
 end
 if not found then error('Recipe not in market',0) end
 local function price(id) if prices[id]==nil then prices[id]=E.priceInfo(d,scope,id) or false end; return prices[id] or nil end
 local steps=0; local missing={}
 local function tick() steps=steps+1; if steps>1500 then error('Plan limit reached; narrow quantity or recipe chain',0) end end
 local function need(st,id,q,path,depth)
  tick(); if q>12000000 or depth>8 then return nil end
  local s=clone(st); local spare=math.min(q,s.spare[id] or 0); s.spare[id]=(s.spare[id] or 0)-spare; q=q-spare
  local own=math.min(q,s.stock[id] or 0); s.stock[id]=(s.stock[id] or 0)-own; q=q-own
  if own>0 then
   s.used[id]=(s.used[id] or 0)+own; local p=price(id)
   if p then s.value=s.value+own*(p.manual or p.tiers[1].price) else s.unknown=true; missing[id]=true end
  end
  if q==0 then return s end
  local p=price(id); local bought=s.buy[id] or 0; local before=bought==0 and 0 or E.quote(p,bought); local after=E.quote(p,bought+q)
  local buy
  if before and after then buy=clone(s); buy.buy[id]=bought+q; buy.cash=buy.cash+after-before else missing[id]=true end
  if mode=='buy' then return buy end
  local recipes=by[id]; if not recipes then return buy end
  if path[id] then return mode=='best' and buy or nil end
  local best=mode=='best' and buy or nil
  path[id]=true
  for _,r in ipairs(recipes) do
   tick(); local n=math.ceil(q/r.yield); local candidate=clone(s)
   for _,m in ipairs(r.materials) do candidate=need(candidate,m.id,m.qty*n,path,depth+1); if not candidate then break end end
   if candidate then
    candidate.spare[id]=(candidate.spare[id] or 0)+n*r.yield-q
    local key=r.owner..' / '..r.name; candidate.made[key]=(candidate.made[key] or 0)+n
    best=compare(best,candidate)
   end
  end
  path[id]=nil; return best
 end
 local n=math.ceil(qty/root.yield); local s={cash=0,value=0,unknown=false,buy={},stock={},used={},spare={},made={}}
 for id,q in pairs(stock or {}) do if type(id)~='number' or type(q)~='number' or q<0 or q~=math.floor(q) or q>10^8 then error('Invalid stock snapshot',0) end; s.stock[id]=q end
 local path={[root.output]=true}
 for _,m in ipairs(root.materials) do s=need(s,m.id,m.qty*n,path,1); if not s then return nil,missing end end
 s.total=total(s); s.output=n*root.yield; return s,missing
end
-- Old tracker bags lack ruleset; explicit opt-in, selected recipe owner's saved snapshot only.
function E.savedStock(rows,scope,owner)
 local region,faction=scope:match('^(%d+):([^:]+):'); local stock,when={},nil
 for _,line in pairs(rows or {}) do
  local _,_,t=G.trackerCodec.parse(line)
  if t and t[1]=='B' and t[2]==owner and t[3]=='Region:'..region and t[4]==faction then
   when=tonumber(t[5]); for i=6,#t,3 do stock[tonumber(t[i])]=tonumber(t[i+1]) end
  end
 end
 return stock,when
end

local M={}
-- Era, buildings, goods, reference prices
M.eras={
 {"Каменный век","Лесоруб","Лесопилка","Столяр","Бревно","Доска","Стол",4,10,24},
 {"Бронзовый век","Рудник","Плавильня","Литейная","Руда","Бронза","Топор",6,16,38},
 {"Железный век","Шахта","Доменная","Кузница","Железняк","Железо","Меч",9,24,58},
 {"Век пара","Прииск","Сталелитейня","Мехцех","Уголь","Сталь","Мотор",14,38,92},
 {"Век электроники","Карьер","Очистка","Завод","Кварц","Кремний","Чип",22,58,142},
 {"Космический век","Астероид","Реактор","Верфь","Реголит","Сплав","Спутник",34,90,220}
}
M.cost={45,55,70,5,15,30,60,7}
M.dx={1,0,-1,0}
M.dy={0,1,0,-1}
M.people={"Мира","Ян","Тая","Эрик","Ася","Лев","Рада","Тим"}
M.roles={"Мастер","Оптовик","Коллекционер","Строитель"}
local function cell(k,d) return {k=k,d=d or 1,item=0,t=0,qty=0,entry=d or 1} end
function M.start(n,money,rep,time)
 local e=M.eras[n]
 local s={n=n,cash=money or 320,rep=rep or 0,time=time or 0,sales=0,level=0,
 price={e[8],e[9],e[10]},stock={0,0,0},market={1,1,1},loyal={},grid={},log={},turn=0,listed={0,0,0},lesson=n==1 and 1 or 0,page=1,pos=58,cargo=0,count=0,shelf={0,0,0},courier=0,delivery=0,seller=0,slots={[2]=1,[3]=1},types={[2]={0,0,0},[3]={0,0,0}},x=2,y=5}
 for i=1,8 do s.loyal[i]=0 end
 return s
end
M.plan={{14,1},{15,4},{16,2},{17,4},{18,3},{19,4},{30,5}, {30,5},{41,6}}
M.racks={28,25,31}
M.belt=1.85
M.swing=1.1
local function nextid(i,d)
 local x=(i-1)%11+M.dx[d]
 local j=i+M.dx[d]+11*M.dy[d]
 if x>=0 and x<11 and j>=1 and j<=66 then return j end
end
M.nextid=nextid
function M.rotate(s,i,step)
 local a=s.grid[i]
 if not a or a.k>5 or s.page~=1 then return false end
 if s.lesson~=0 and (s.lesson~=8 or i~=30) then return false end
 a.d=(a.d-1+step)%4+1
 if s.lesson==8 and a.d==2 then s.lesson=9 end
 return true
end
function M.place(s,i,k,d)
 if i<1 or i>66 or s.page~=1 or i==66 or i==s.pos then return false end
 local c=s.grid[i]
 if not c and M.distance(s,i)<.88 then return false end
 if s.lesson~=0 then
  local p=M.plan[s.lesson]
  if not p or s.lesson==8 or i~=p[1] or k~=p[2] or d~=1 then return false end
 end
 if c and k==9 then
  if c.k==6 and c.qty>0 then return false end
  s.cash=s.cash+M.cost[c.k] s.grid[i]=nil return true
 end
 if c and c.k==k then return M.rotate(s,i,1) end
 if c or k==9 or s.cash<M.cost[k] then return false end
 s.cash=s.cash-M.cost[k] s.grid[i]=cell(k,d)
 if s.lesson>0 then s.lesson=s.lesson+1 end
 return true
end
M.boxSize=100
M.hand=10
M.customer=49
function M.xy(i) return (i-1)%11,math.floor((i-1)/11) end
function M.distance(s,i)
 local x,y=M.xy(i)
 return math.sqrt((s.x-x)^2+(s.y-y)^2)
end
function M.station(s,i)
 if s.page==1 then
  local a=s.grid[i]
  if a and a.k==6 then return i end
 else
  for j=1,s.slots[s.page] do if M.racks[j]==i then return j end end
 end
end
-- A small footprint at the feet lets the player slide along walls.
local function open(s,x,y)
 if x<-.28 or x>10.28 or y<-.28 or y>5.28 then return false end
 if s.page==1 then
  for i,a in pairs(s.grid) do
   local u,v=M.xy(i)
   if a.k~=4 and a.k~=8 and math.abs(x-u)<.62 and math.abs(y-v)<.58 then return false end
  end
 else
  for j=1,s.slots[s.page] do
   local u,v=M.xy(M.racks[j])
   if math.abs(x-u)<1.02 and math.abs(y-v)<.58 then return false end
  end
 end
 return true
end
function M.move(s,dx,dy,dt)
 if s.lesson==18 or (dx==0 and dy==0) then return 0 end
 local amount=dt*4.15/math.sqrt(dx*dx+dy*dy)
 local steps=math.max(1,math.ceil(amount/.09))
 local x,y=s.x,s.y
 for _=1,steps do
  local u,v=s.x+dx*amount/steps,s.y+dy*amount/steps
  if open(s,u,s.y) then s.x=u end
  if open(s,s.x,v) then s.y=v end
 end
 s.pos=1+math.floor(s.x+.5)+11*math.floor(s.y+.5)
 return math.sqrt((x-s.x)^2+(y-s.y)^2)
end
function M.allowed(s,page)
 return page>=1 and page<=3 and page~=s.page and (s.lesson==0 or (s.lesson==12 and page==2) or (s.lesson==15 and page==3))
end
function M.visit(s,page)
 if not M.allowed(s,page) or M.distance(s,66)>1.18 then return false end
 s.page=page s.x=10 s.y=5 s.pos=66
 if s.lesson>0 then s.lesson=s.lesson+1 end
 return true
end
function M.buy(s,page)
 local cost=page==2 and 80 or 120
 if s.lesson~=0 or s.page~=page or page==1 or s.slots[page]>=3 or s.cash<cost then return false end
 if M.distance(s,M.racks[s.slots[page]+1])<1.25 then return false end
 s.cash=s.cash-cost s.slots[page]=s.slots[page]+1
 return true
end
function M.capacity(s) return 100+50*s.level end
function M.total(s,page,item)
 local n=0
 for j=1,s.slots[page] do
  if s.types[page][j]==item then n=n+(page==2 and s.stock[j] or s.shelf[j]) end
 end
 return n
end
local function give(s,j,q)
 s.cargo=q>0 and j or 0 s.count=q
end
function M.use(s,i,take)
 if M.distance(s,i)>1.46 then return false end
 local j=M.station(s,i)
 if not j then return false end
 local l=s.lesson
 if s.page==1 then
  if l~=0 and (l~=11 or i~=41) then return false end
  local a=s.grid[i]
  if s.count>0 then
   if a.qty>0 and a.item~=s.cargo then return false end
   local q=math.min(M.boxSize-a.qty,s.count)
   if q<=0 then return false end
   a.item=s.cargo a.qty=a.qty+q give(s,s.cargo,s.count-q)
  else
   if a.qty==0 then return false end
   local q=math.min(a.qty,M.hand)
   give(s,a.item,q) a.qty=a.qty-q
   if a.qty==0 then a.item=0 end
  end
 else
  local shop=s.page==3
  if l~=0 and (j~=1 or (shop and l~=16) or (not shop and l~=13 and l~=14)) then return false end
  local ids=s.types[s.page]
  local items=shop and s.shelf or s.stock
  if s.count>0 then
   if items[j]>0 and ids[j]~=s.cargo then return false end
   local q=math.min(s.count,(shop and 12 or M.capacity(s))-items[j])
   if q<=0 then return false end
   ids[j]=s.cargo items[j]=items[j]+q
   give(s,s.cargo,s.count-q)
   if shop then s.listed[j]=1 end
   if l==16 then s.bot={id=3,r=3,want=3,budget=24,qty=1,age=0} end
  elseif shop and not take then
   if ids[j]==0 then return false end
   s.listed[j]=1-s.listed[j]
  else
   if items[j]==0 then return false end
   local q=math.min(items[j],M.hand)
   give(s,ids[j],q) items[j]=items[j]-q
   if shop and items[j]==0 then s.listed[j]=0 end
  end
 end
 if l>0 then s.lesson=l+1 end
 return true
end
function M.license(s) return M.eras[s.n][10]*20 end
function M.advance(s)
 if s.lesson==0 and s.n<6 and s.cash>=M.license(s) then
  return M.start(s.n+1,s.cash-M.license(s)+320,s.rep,s.time)
 end
 return s
end
local function visitor(s)
 s.turn=s.turn+1
 local id=(s.turn-1)%8+1
 local r=(id-1)%4+1
 local want=({2,1,3,3})[r]
 local budget=math.floor(M.eras[s.n][7+want]*({1.35,4,1.6,2.5})[r]*(.86+.3*math.random()))
 s.bot={id=id,r=r,want=want,budget=budget,qty=({1,4,1,2})[r],age=0}
end
function M.offer(s)
 local b=s.bot
 if not b or b.age<1.6 then return end
 local best,score,q=nil,0,0
 for i=1,s.slots[3] do
  local j=s.types[3][i]
  if s.listed[i]==1 and j>0 and s.shelf[i]>0 then
   local p=s.price[j]
   local ref=M.eras[s.n][j+7]*s.market[j]
   local fit=j==b.want and 1 or (b.r==3 and 0 or .73)
   local limit=ref*fit*(({1.12,1.04,1.23,1.09})[b.r]+s.loyal[b.id]*.03+s.rep*.001)
   local amount=math.min(b.qty,s.shelf[i],math.floor(b.budget/p))
   local value=limit/p+.03*amount
   if amount>0 and p<=limit and value>score then best,score,q=i,value,amount end
  end
 end
 if best then return best,q,s.types[3][best] end
end
local function finish(s)
 local slot,q,best=M.offer(s)
 local b=s.bot
 local msg=M.people[b.id].."  ·  "
 if best then
  local income=s.price[best]*q
  s.shelf[slot]=s.shelf[slot]-q
  s.cash=s.cash+income s.sales=s.sales+q
  s.rep=math.min(100,s.rep+1)
  s.loyal[b.id]=math.min(5,s.loyal[b.id]+1)
  s.market[best]=math.max(.72,s.market[best]-.035*q)
  msg=msg..M.eras[s.n][best+4].." ×"..q.."   +"..income
  s.chime=true
 else
  s.loyal[b.id]=math.max(-3,s.loyal[b.id]-1)
  msg=msg.."ушёл без покупки"
 end
 table.insert(s.log,1,{msg,best~=nil}) s.log[5]=nil
 s.bot=nil
 if s.lesson==17 then s.lesson=18 end
 for j=1,3 do
  s.market[j]=math.max(.72,math.min(1.38,s.market[j]+(.99-s.market[j])*.18+math.random()*.12-.04))
 end
end
function M.serve(s)
 if s.page~=3 or M.distance(s,M.customer)>1.34 or not M.offer(s) then return false end
 finish(s)
 return true
end
function M.hireSeller(s)
 local fee=M.eras[s.n][10]*10
 if s.lesson~=0 or s.seller==1 or s.cash<fee then return false end
 s.seller=1 s.cash=s.cash-fee return true
end
function M.confirm(s)
 if s.lesson~=18 then return false end
 s.lesson=0 return true
end
local function accepts(a,item)
 if not a then return false end
 if a.k==6 then return a.qty<M.boxSize and (a.qty==0 or a.item==item) end
 return a.item==0 and (a.k==4 or (a.k<=3 and a.k==item+1))
end
local function put(a,item,d)
 a.item=item a.moved=true a.entry=d
 if a.k==6 then a.qty=a.qty+1 end
end
local function arms(s,dt)
 local g=s.grid
 for i=1,66 do
  local c=g[i]
  if c and c.k==5 then
   local src=g[nextid(i,(c.d+1)%4+1)]
   local dst=g[nextid(i,c.d)]
   if c.item==0 then
    c.t=math.max(0,c.t-dt*1.5)
    if c.t==0 and src then
     local belt=src.k==4 and src.item>0 and src.t>=M.belt*.5
     local ready=src.k<=3 and src.t>=({4,2.6,3.2})[src.k]
     local box=src.k==6 and src.qty>0
     local item=ready and src.k or src.item
     if (belt or ready or box) and accepts(dst,item) then
      c.item=item
      if box then src.qty=src.qty-1 end
      if src.qty==0 then src.item=0 end
      src.t=0
     end
    end
   else
    c.t=math.min(M.swing,c.t+dt)
    if c.t>=M.swing and accepts(dst,c.item) then
     put(dst,c.item,c.d) c.item=0
    end
   end
  end
 end
end
local function courier(s,dt)
 if s.courier~=1 then return end
 s.delivery=s.delivery+dt
 if s.delivery<4 then return end
 s.delivery=0
 for _,a in pairs(s.grid) do
  if a.k==6 and a.qty>0 then
   for j=1,s.slots[2] do
    if s.types[2][j]==a.item and s.stock[j]<M.capacity(s) then
     s.stock[j]=s.stock[j]+1 a.qty=a.qty-1
     if a.qty==0 then a.item=0 end
     break
    end
   end
  end
 end
 for j=1,s.slots[3] do
  if s.listed[j]==1 and s.shelf[j]<12 then
   for k=1,s.slots[2] do
    if s.stock[k]>0 and s.types[2][k]==s.types[3][j] then
     s.stock[k]=s.stock[k]-1 s.shelf[j]=s.shelf[j]+1 break
    end
   end
  end
 end
end
function M.tick(s,dt)
 if s.lesson==18 then return end
 s.time=s.time+dt
 local g=s.grid
 for i=1,66 do
  local c=g[i]
  if c then c.moved=false c.wet=c.k==7 end
 end
 -- Flood fill connected pipes
 local changed=true
 while changed do
  changed=false
  for i,c in pairs(g) do
   if c.k==8 and not c.wet then
    for d=1,4 do
     local a=g[nextid(i,d)]
     if a and a.wet then c.wet=true changed=true break end
    end
   end
  end
 end
 arms(s,dt)
 for i=1,66 do
  local c=g[i]
  if c and c.k<=4 and not c.moved then
   local k=c.k
   c.boost=false
   if k<=3 then
    for d=1,4 do
     local a=g[nextid(i,d)]
     if a and a.k==8 and a.wet then c.boost=true end
    end
   end
   if k==1 or c.item>0 then
    local duration=({4,2.6,3.2,M.belt})[k]
    local speed=k<=3 and (1+.25*s.level)*(c.boost and 1.5 or 1) or 1
    c.t=math.min(duration,c.t+dt*speed)
    if c.t>=duration then
     local a=g[nextid(i,c.d)]
     local item=k<=3 and k or c.item
     if accepts(a,item) then
      put(a,item,c.d) c.t=0 c.item=0
     end
    end
   end
  end
 end
 if s.lesson==10 and g[41].qty>0 then s.lesson=11 end
 if s.lesson==17 then s.bot.age=math.min(5,s.bot.age+dt) end
 courier(s,dt)
 if s.lesson~=0 then return end
 local stocked=false
 for j=1,s.slots[3] do
  if s.listed[j]==1 and s.shelf[j]>0 then stocked=true end
 end
 if not stocked then s.bot=nil return end
 if not s.bot then visitor(s) end
 s.bot.age=math.min(5,s.bot.age+dt)
 if s.bot.age>=5 and (s.seller==1 or not M.offer(s)) then finish(s) end
end
-- Numeric save format, never execute save file contents
local fields={"n","cash","rep","time","sales","level","turn"}
function M.save(s)
 local v={4,s.x,s.y,s.seller,s.slots[2],s.slots[3],s.types[2][1],s.types[2][2],s.types[2][3],s.types[3][1],s.types[3][2],s.types[3][3],s.pos,s.cargo,s.count,s.courier,s.delivery,s.shelf[1],s.shelf[2],s.shelf[3],s.lesson,s.page,s.listed[1],s.listed[2],s.listed[3]}
 for _,f in ipairs(fields) do v[#v+1]=s[f] end
 for _,a in ipairs{s.price,s.stock,s.market,s.loyal} do for _,x in ipairs(a) do v[#v+1]=x end end
 for i=1,66 do
  local c=s.grid[i] or cell(0)
  for _,x in ipairs{c.k,c.d,c.item,c.t,c.qty,c.entry} do v[#v+1]=x end
 end
 local b=s.bot
 if b then for _,x in ipairs{b.id,b.r,b.want,b.budget,b.qty,b.age} do v[#v+1]=x end end
 return table.concat(v," ")
end
function M.restore(data)
 local read=data:gmatch("%S+")
 local function num() return assert(tonumber((read()))) end
 local version=num()
 assert(version>=1 and version<=4)
 local s=M.start(1)
 if version==4 then
  s.x=num() s.y=num() s.seller=num() s.slots[2]=num() s.slots[3]=num()
  for p=2,3 do for j=1,3 do s.types[p][j]=num() end end
 end
 if version>=3 then
  s.pos=num() s.cargo=num() s.count=num() s.courier=num() s.delivery=num()
  s.shelf={num(),num(),num()}
 end
 if version>=2 then
  s.lesson=num() s.page=num() s.listed={num(),num(),num()}
 else s.lesson=0 end
 for _,f in ipairs(fields) do s[f]=num() end
 assert(M.eras[s.n])
 for _,a in ipairs{s.price,s.stock,s.market,s.loyal} do for j=1,#a do a[j]=num() end end
 s.grid={}
 for i=1,66 do
  local k,d,it,t=num(),num(),num(),num()
  local qty,entry=0,d
  if version>=3 then qty=num() entry=num()
  elseif k==6 and it>0 then qty=1 end
  if k>0 then
   assert(M.cost[k] and M.dx[d])
   s.grid[i]={k=k,d=d,item=it,t=t,qty=qty,entry=entry}
  end
 end
 local id=tonumber((read()))
 if id then s.bot={id=id,r=num(),want=num(),budget=num(),qty=num(),age=num()} end
 if version<3 then
  s.lesson=0 s.page=1 s.bot=nil s.listed={0,0,0}
  if s.grid[66] then s.cash=s.cash+M.cost[s.grid[66].k] s.grid[66]=nil end
  s.pos=66
 end
 if version<4 then
  s.x,s.y=M.xy(s.pos)
  s.lesson=0 s.bot=nil
  for p=2,3 do
   local items=p==2 and s.stock or s.shelf
   local old={items[1],items[2],items[3]}
   local flags=s.listed
   if p==3 then s.listed={0,0,0} end
   local count=0
   for i=1,3 do items[i]=0 end
   for i=1,3 do
    if old[i]>0 or (p==3 and flags[i]==1) then
     count=count+1 s.types[p][count]=i items[count]=old[i]
     if p==3 then s.listed[count]=flags[i] end
    end
   end
   s.slots[p]=math.max(1,count)
  end
  if not open(s,s.x,s.y) then s.x=10 s.y=5 s.pos=66 end
 end
 return s
end
return M

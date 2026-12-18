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
local function cell(k,d) return {k=k,d=d or 1,item=0,t=0} end
function M.start(n,money,rep,time)
 local e=M.eras[n]
 local s={n=n,cash=money or 320,rep=rep or 0,time=time or 0,sales=0,level=0,
 price={e[8],e[9],e[10]},stock={0,0,0},market={1,1,1},loyal={},grid={},log={},turn=0,listed={0,0,0},lesson=n==1 and 1 or 0,page=1}
 for i=1,8 do s.loyal[i]=0 end
 return s
end
function M.rotate(s,i,step)
 local a=s.grid[i]
 if not a or a.k>5 then return false end
 a.d=(a.d-1+step)%4+1
 return true
end
function M.crate(s,j,index)
 return math.max(0,math.min(4,s.stock[j]-(index-1)*4))
end
function M.visit(s,page)
 s.page=page
 if s.lesson==1 and page==2 and s.stock[3]>0 then s.lesson=2 end
 if s.lesson==2 and page==3 then s.lesson=3 end
end
function M.list(s,j)
 if s.page~=3 then return end
 if s.lesson==3 and j==3 and s.stock[3]>0 then
  s.lesson=4
  s.listed[3]=1
  s.price[3]=M.eras[s.n][10]
  s.bot={id=3,r=3,want=3,budget=s.price[3],qty=1,age=0}
 elseif s.lesson==0 and (s.stock[j]>0 or s.listed[j]==1) then
  s.listed[j]=1-s.listed[j]
 end
end
function M.skip(s)
 s.lesson=0
 s.bot=nil
end
function M.place(s,i,k,d)
 local c=s.grid[i]
 if c and k==9 then s.cash=s.cash+M.cost[c.k] s.grid[i]=nil return true end
 if c and c.k==k then return M.rotate(s,i,1) end
 if c or k==9 or s.cash<M.cost[k] then return false end
 s.cash=s.cash-M.cost[k] s.grid[i]=cell(k,d) return true
end
local function nextid(i,d)
 local x=(i-1)%11+M.dx[d]
 local j=i+M.dx[d]+11*M.dy[d]
 if x>=0 and x<11 and j>=1 and j<=66 then return j end
end
function M.capacity(s) return 12+8*s.level end
function M.license(s) return M.eras[s.n][10]*20 end
function M.advance(s)
 if s.n<6 and s.cash>=M.license(s) then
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
local function trade(s,b)
 local best,score,q=nil,0,0
 for j=1,3 do
  local p=s.price[j]
  local ref=M.eras[s.n][j+7]*s.market[j]
  local fit=j==b.want and 1 or (b.r==3 and 0 or .73)
  local limit=ref*fit*(({1.12,1.04,1.23,1.09})[b.r]+s.loyal[b.id]*.03+s.rep*.001)
  local amount=math.min(b.qty,s.stock[j],math.floor(b.budget/p))
  local value=limit/p+.03*amount
  if s.listed[j]==1 and amount>0 and p<=limit and value>score then best,score,q=j,value,amount end
 end
 local msg=M.people[b.id].."  ·  "
 if best then
  local income=s.price[best]*q
  s.stock[best]=s.stock[best]-q
  s.cash=s.cash+income s.sales=s.sales+q
  s.rep=math.min(100,s.rep+1)
  s.loyal[b.id]=math.min(5,s.loyal[b.id]+1)
  s.market[best]=math.max(.72,s.market[best]-.035*q)
  msg=msg..M.eras[s.n][best+4].." ×"..q.."   +"..income
  s.chime=true
 else
  s.loyal[b.id]=math.max(-3,s.loyal[b.id]-1)
  msg=msg..((s.listed[b.want]==0 or s.stock[b.want]==0) and "нет на витрине" or "слишком дорого")
 end
 table.insert(s.log,1,{msg,best~=nil})
 s.log[5]=nil
end
function M.sellFirst(s)
 if s.page~=3 or s.lesson~=4 then return false end
 trade(s,s.bot)
 s.bot=nil
 s.lesson=0
 return true
end
function M.tick(s,dt)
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
 for i=1,66 do
  local c=g[i]
  if c and c.k<=6 and not c.moved then
   local k=c.k
   c.boost=false
   if k<=3 then
    for d=1,4 do
     local a=g[nextid(i,d)]
     if a and a.k==8 and a.wet then c.boost=true end
    end
   end
   if k==1 or c.item>0 then
    local duration=({4,2.6,3.2,.55,.3,0})[k]
    local speed=k<=3 and (1+.25*s.level)*(c.boost and 1.5 or 1) or 1
    c.t=math.min(duration,c.t+dt*speed)
    if c.t>=duration then
     if k==6 then
      if s.stock[c.item]<M.capacity(s) then
       s.stock[c.item]=s.stock[c.item]+1 c.item=0 c.t=0
      end
     else
      local j=nextid(i,c.d)
      if k==5 and j and not g[j] then j=nextid(j,c.d) end
      local a=g[j]
      local item=k<=3 and k or c.item
      if a and a.item==0 and (a.k==item+1 or (a.k>=4 and a.k<=6)) then
       a.item=item a.moved=true c.t=0 c.item=0
      end
     end
    end
   end
  end
 end
 if s.lesson~=0 then return end
 if s.listed[1]+s.listed[2]+s.listed[3]==0 then s.bot=nil return end
 if not s.bot then visitor(s) end
 local b=s.bot
 b.age=b.age+dt
 if b.age>=5 then
  trade(s,b)
  for j=1,3 do
   s.market[j]=math.max(.72,math.min(1.38,s.market[j]+(.99-s.market[j])*.18+math.random()*.12-.04))
  end
  visitor(s)
 end
end
-- Numeric save format, never execute save file contents
local fields={"n","cash","rep","time","sales","level","turn"}
function M.save(s)
 local v={2,s.lesson,s.page,s.listed[1],s.listed[2],s.listed[3]}
 for _,f in ipairs(fields) do v[#v+1]=s[f] end
 for _,a in ipairs{s.price,s.stock,s.market,s.loyal} do for _,x in ipairs(a) do v[#v+1]=x end end
 for i=1,66 do
  local c=s.grid[i] or cell(0)
  for _,x in ipairs{c.k,c.d,c.item,c.t} do v[#v+1]=x end
 end
 local b=s.bot
 if b then for _,x in ipairs{b.id,b.r,b.want,b.budget,b.qty,b.age} do v[#v+1]=x end end
 return table.concat(v," ")
end
function M.restore(data)
 local read=data:gmatch("%S+")
 local function num() return assert(tonumber((read()))) end
 local version=num()
 assert(version==1 or version==2)
 local s=M.start(1)
 if version==2 then
  s.lesson=num() s.page=num() s.listed={num(),num(),num()}
 else s.lesson=0 end
 for _,f in ipairs(fields) do s[f]=num() end
 assert(M.eras[s.n])
 for _,a in ipairs{s.price,s.stock,s.market,s.loyal} do for j=1,#a do a[j]=num() end end
 s.grid={}
 for i=1,66 do
  local k,d,it,t=num(),num(),num(),num()
  if k>0 then assert(M.cost[k] and M.dx[d]) s.grid[i]={k=k,d=d,item=it,t=t} end
 end
 local id=tonumber((read()))
 if id then s.bot={id=id,r=num(),want=num(),budget=num(),qty=num(),age=num()} end
 return s
end
return M

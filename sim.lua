local M={}
-- Era, buildings, goods, reference prices
M.eras={
 {"Каменный век","Лесоруб","Лесопилка","Столяр","Бревно","Доска","Стол",6,13,24},
 {"Бронзовый век","Рудник","Плавильня","Литейная","Руда","Бронза","Топор",9,20,38},
 {"Железный век","Шахта","Доменная","Кузница","Железняк","Железо","Меч",14,30,58},
 {"Век пара","Прииск","Сталелитейня","Мехцех","Уголь","Сталь","Мотор",22,47,92},
 {"Век электроники","Карьер","Очистка","Завод","Кварц","Кремний","Чип",34,73,142},
 {"Космический век","Астероид","Реактор","Верфь","Реголит","Сплав","Спутник",53,113,220}
}
M.cost={45,55,70,5,15,30,60,7} -- IDs 7 and 8 reserved for refunds on old saves
M.dx={1,0,-1,0}
M.dy={0,1,0,-1}
M.people={"Мира","Ян","Тая","Эрик","Ася","Лев","Рада","Тим"}
M.roles={"Мастер","Оптовик","Коллекционер","Строитель"}
M.dayLength=600
M.catalog={
 {"Стул","Лавка","Копьё","Полка","Сундук","Кровать","Сани","Тумба","Лодка","Шкаф","Телега","Повозка"},
 {"Серп","Шило","Кинжал","Чаша","Мотыга","Браслет","Котёл","Шлем","Щит","Панцирь","Колокол","Статуя"},
 {"Скоба","Подкова","Молот","Кирка","Замок","Тиски","Коса","Булава","Арбалет","Кольчуга","Латы","Плуг"},
 {"Болт","Клапан","Поршень","Редуктор","Лебёдка","Насос","Турбина","Пресс","Станок","Паровой котёл","Дрезина","Паровоз"},
 {"Диод","Датчик","Модуль","Реле","Плата","Камера","Рация","Радар","Планшет","Дрон","Робот","Сервер"},
 {"Зонд","Антенна","Сканер","Лазер","Гироскоп","Скафандр","Шлюз","Ровер","Челнок","Тягач","Капсула","Фрегат"}
}
function M.name(s,id)
 if id<=3 then return M.eras[s.n][4+id] end
 return M.catalog[s.n][id-3]
end
function M.base(s,id)
 if id<=3 then return M.eras[s.n][7+id] end
 return math.floor(M.eras[s.n][10]*(1.08+.12*(id-4))+.5)
end
function M.unit(s,id)
 local ratio=id==1 and .36 or id==2 and .46 or .58
 return math.floor(M.base(s,id)*ratio+.5)
end
function M.permitCost(s,id)
 if id<=3 then return 0 end
 return math.floor(M.eras[s.n][10]*(8+(id-4)*4+(id-4)^2*.72))
end
function M.permit(s,id)
 if s.lesson~=0 or id<4 or id>15 or s.unlocked[id]==1 then return false end
 local cost=M.permitCost(s,id)
 if s.cash<cost then return false end
 s.cash=s.cash-cost s.unlocked[id]=1 return true
end
function M.workshops(s)
 local result={}
 for i=1,66 do
  if s.grid[i] and s.grid[i].k==3 then result[#result+1]=i end
 end
 return result
end
function M.select(s,id,where)
 if s.lesson~=0 or id<3 or s.unlocked[id]~=1 then return false end
 if not where then
  local machines=M.workshops(s)
  if #machines>1 then return false end
  where=machines[1]
 end
 if where then
  local machine=s.grid[where]
  if not machine or machine.k~=3 then return false end
  if machine.recipe~=id then machine.recipe=id machine.t=0 end
 end
 -- New workshops inherit the most recent choice, existing ones keep theirs.
 s.recipe=id
 return true
end
local function activity()
 return {orders=0,missing=0,expensive=0,units=0,rows={},partial=0}
end
local function init(s)
 s.activity=activity() s.previous=activity() s.loadLimit=1
 s.paid={0,0,0} s.closingCash=0
 s.recipe=3 s.unlocked={}
 for j=1,15 do
  s.price[j]=M.base(s,j) s.market[j]=1 s.missed[j]=0
  s.unlocked[j]=j<=3 and 1 or 0
 end
 s.day=1 s.elapsed=0 s.debt=0 s.instalment=0 s.reserve=0 s.bankrupt=0
 s.today=0 s.todayCost=0 s.payroll=0 s.repairBill=0
 s.wages=0 s.repairs=0 s.last={0,0,0,0,0}
 s.spare={0,0,0,0,0,0}
end
function M.clock(s)
 local minutes=math.min(1439,math.floor(s.elapsed*1440/M.dayLength+1e-7))
 return ("%02d:%02d"):format(math.floor(minutes/60),minutes%60)
end
function M.wage(s,seller) return M.eras[s.n][10]*(seller and 4 or 3) end
function M.salary(s) return s.seller*M.wage(s,true)+s.courier*M.wage(s,false) end
function M.upgradeCost(s)
 return M.eras[s.n][10]*({76,165,320,0})[s.level+1]
end
function M.earned(s) return s.gross-s.fees-s.wages-s.repairs end
function M.upgrade(s)
 local cost=M.upgradeCost(s)
 if s.level>=3 or s.lesson~=0 or s.cash<cost or M.earned(s)<cost then return false end
 s.cash=s.cash-cost s.level=s.level+1 return true
end
function M.loanSize(s) return M.eras[s.n][10]*25 end
function M.borrow(s)
 if s.lesson~=0 or s.debt>0 then return false end
 local loan=M.loanSize(s)
 s.cash=s.cash+loan
 s.instalment=math.ceil(loan*1.10/5-.00001)
 s.debt=s.instalment*5
 if s.cash>=0 then s.bankrupt=0 end
 return true
end
function M.repay(s)
 local cost=s.debt-s.reserve
 if s.debt==0 or s.cash<cost then return false end
 s.paid[3]=s.paid[3]+s.debt
 s.cash=s.cash-cost s.debt=0 s.instalment=0 s.reserve=0
 return true
end
function M.restructure(s)
 if s.bankrupt~=1 then return false end
 s.debt=s.debt-s.cash s.cash=0 s.instalment=0 s.reserve=0
 s.seller=0 s.courier=0 s.bankrupt=0 s.trip=nil s.delivery=0
 return true
end
local function closeDay(s)
 local wage=math.floor(s.payroll+.5)
 local due=math.min(s.instalment>0 and s.instalment or s.reserve,s.debt)
 s.cash=s.cash-wage-s.repairBill-(due-s.reserve)
 s.debt=s.debt-due
 if s.debt==0 then s.instalment=0 end
 s.wages=s.wages+wage s.repairs=s.repairs+s.repairBill
 s.last={s.today,s.todayCost,wage+s.paid[1],s.repairBill+s.paid[2],due+s.paid[3]}
 s.paid={0,0,0} s.closingCash=s.cash
 s.previous=s.activity s.activity=activity()
 s.day=s.day+1 s.elapsed=math.max(0,s.elapsed-M.dayLength)
 s.reserve=0 s.today=0 s.todayCost=0 s.payroll=0 s.repairBill=0
 if s.cash<0 then s.bankrupt=1 end
end
local function wear(s,c)
 if c.k>3 or s.lesson~=0 then return end
 c.wear=c.wear+1
 if c.wear>=100 then
  c.wear=0
  s.repairBill=s.repairBill+math.ceil(M.eras[s.n][10]*({1,1.25,1.5})[c.k])
 end
end
local function output(c) return c.k==3 and c.recipe or c.k end
local function cell(k,d) return {loads=k==4 and {} or nil,free=0,wear=0,recipe=3,k=k,d=d or 1,item=0,t=0,qty=0,entry=d or 1} end
function M.start(n,money,rep,time)
 local e=M.eras[n]
 local s={gross=0,fees=0,missed={0,0,0},n=n,cash=money or (n==1 and 0 or 320),rep=rep or 0,time=time or 0,sales=0,level=0,
 price={e[8],e[9],e[10]},stock={0,0,0},market={1,1,1},loyal={},grid={},log={},turn=0,listed={0,0,0},lesson=n==1 and 1 or 0,page=1,pos=58,active=1,bag={{item=0,qty=0}},shelf={0,0,0},courier=0,delivery=0,seller=0,wait=0,spot=49,slots={[2]=0,[3]=1},types={[2]={0,0,0},[3]={0,0,0}},x=2,y=5}
 init(s)
 for i=1,8 do s.loyal[i]=0 end
 return s
end
M.plan={{12,1},{13,4},{14,2},{15,4},{16,3},{17,4},{18,5,4},{18,5},{19,6}}
M.tutorialArm=M.plan[7][1]
M.tutorialBox=M.plan[9][1]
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
 if s.lesson~=0 and (s.lesson~=8 or i~=M.tutorialArm) then return false end
 a.d=(a.d-1+step)%4+1
 if s.lesson==8 and a.d==1 then s.lesson=9 end
 return true
end
function M.moveBuilding(s,from,to,dir)
 local a=s.grid[from]
 if s.page~=1 or s.lesson~=0 or not a or a.k>5 or to==66 or to<1 or to>66 then return false end
 if M.distance(s,to)<.88 or (s.grid[to] and to~=from) then return false end
 s.grid[from]=nil
 a.d=dir
 s.grid[to]=a
 return true
end
function M.place(s,i,k,d)
 if k==7 or k==8 then return false end
 if i<1 or i>66 or s.page~=1 or i==66 or i==s.pos then return false end
 local c=s.grid[i]
 if not c and M.distance(s,i)<.88 then return false end
 if s.lesson~=0 then
  local p=M.plan[s.lesson]
  if not p or s.lesson==8 or i~=p[1] or k~=p[2] or d~=(p[3] or 1) then return false end
 end
 if c and k==9 then
  if (c.k==6 and c.qty>0) or (c.k==4 and #c.loads>0) then return false end
  if c.free==1 then
   s.spare[c.k]=s.spare[c.k]+1
  else
   s.cash=s.cash+math.floor(M.cost[c.k]*.8)
  end
  if c.k<=3 then s.repairBill=s.repairBill+math.floor(c.wear*M.eras[s.n][10]*.01) end
  s.grid[i]=nil return true
 end
 if c and c.k==k then return M.rotate(s,i,1) end
 if c or k==9 or not M.cost[k] then return false end
 local free=s.lesson>0 or s.spare[k]>0
 if not free and s.cash<M.cost[k] then return false end
 local built=cell(k,d)
 if free then
  built.free=1
  if s.lesson==0 then s.spare[k]=s.spare[k]-1 end
 else s.cash=s.cash-M.cost[k] end
 built.recipe=s.recipe s.grid[i]=built
 if s.lesson>0 then s.lesson=s.lesson+1 end
 return true
end
M.boxSize=20
M.hand=5
M.bagCosts={120,300,600,1000,1500}
function M.upgradeBag(s)
 local cost=M.bagCosts[#s.bag]
 if not cost or s.lesson~=0 or s.cash<cost then return false end
 s.cash=s.cash-cost
 s.bag[#s.bag+1]={item=0,qty=0}
 return true
end
function M.selectSlot(s,i)
 if not s.bag[i] or s.lesson~=0 then return false end
 s.active=i
 return true
end
-- Prefer the active stack, then a partially filled stack before any empty one.
local function collect(s,item,available)
 local index=s.active
 local current=s.bag[index]
 if current.qty==M.hand or (current.qty>0 and current.item~=item) then
  index=nil
  for i,slot in ipairs(s.bag) do
   if slot.item==item and slot.qty<M.hand then index=i break end
   if slot.qty==0 and not index then index=i end
  end
 end
 if not index then return 0 end
 local slot=s.bag[index]
 local q=math.min(available,M.hand-slot.qty)
 slot.item=item slot.qty=slot.qty+q s.active=index
 return q
end
M.customer=49
M.warehouseCost=240
function M.purchaseWarehouse(s)
 if s.lesson~=0 or s.slots[2]>0 or s.cash<M.warehouseCost then return false end
 s.cash=s.cash-M.warehouseCost s.slots[2]=1
 return true
end
function M.xy(i) return (i-1)%11,math.floor((i-1)/11) end
function M.distance(s,i)
 local x,y=M.xy(i)
 return math.sqrt((s.x-x)^2+(s.y-y)^2)
end
function M.station(s,i)
 if s.page==1 then
  local a=s.grid[i]
  if a and (a.k==6 or (a.k==4 and s.lesson==0 and #a.loads>0)) then return i end
 else
  for j=1,s.slots[s.page] do if M.racks[j]==i then return j end end
 end
end
-- A small footprint at the feet lets the player slide along walls.
-- Shop sill ends at pixel 204. At y=.82 the highest point of the
-- walking sprite stays below the sill, even on the raised stride.
M.shopWall=.82
local function rackBlocks(page,x,y,i)
 local u,v=M.xy(i)
 return math.abs(x-u)<1.02 and y<v+.58 and (page~=3 or y>v-.99)
end
local function open(s,x,y)
 if x<-.28 or x>10.28 or y<-.28 or y>5.28 then return false end
 if s.page==1 then
  for i,a in pairs(s.grid) do
   local u,v=M.xy(i)
   if a.k~=4 and math.abs(x-u)<.62 and math.abs(y-v)<.58 then return false end
  end
 else
  if y<(s.page==3 and M.shopWall or 1.18) then return false end
  for j=1,s.slots[s.page] do
   if rackBlocks(s.page,x,y,M.racks[j]) then return false end
  end
 end
 return true
end
function M.move(s,dx,dy,dt)
 if s.lesson==15 or (dx==0 and dy==0) then return 0 end
 local amount=dt*4.15/math.sqrt(dx*dx+dy*dy)
 local steps=math.max(1,math.ceil(dt*4.15/.09))
 local x,y=s.x,s.y
 for _=1,steps do
  local u,v=s.x+dx*amount/steps,s.y+dy*amount/steps
  if open(s,u,s.y) then s.x=u end
  if s.page==3 then v=math.max(M.shopWall,v) end
  if open(s,s.x,v) then s.y=v end
 end
 s.pos=1+math.floor(s.x+.5)+11*math.floor(s.y+.5)
 return math.sqrt((x-s.x)^2+(y-s.y)^2)
end
function M.allowed(s,page)
 return page>=1 and page<=3 and page~=s.page and (s.lesson==0 or (s.lesson==12 and page==3)) and (page~=2 or s.slots[2]>0)
end
function M.visit(s,page)
 if not M.allowed(s,page) or M.distance(s,66)>1.18 then return false end
 s.page=page s.x=10 s.y=5 s.pos=66
 if s.lesson>0 then s.lesson=s.lesson+1 end
 return true
end
function M.buy(s,page)
 local cost=M.furniture(s,page)
 if s.lesson~=0 or s.page~=page or page==1 or s.slots[page]==0 or s.slots[page]>=3 or s.cash<cost then return false end
 local rack=M.racks[s.slots[page]+1]
 if M.distance(s,rack)<1.25 or rackBlocks(page,s.x,s.y,rack) then return false end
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
local function unload(slot,q)
 slot.qty=slot.qty-q
 if slot.qty==0 then slot.item=0 end
end
local function tutorialVisitor()
 return {id=3,r=3,want=3,budget=24,qty=1,age=0}
end
function M.use(s,i,take)
 if M.distance(s,i)>1.46 then return false end
 local j=M.station(s,i)
 if not j then return false end
 local l=s.lesson
 local slot=s.bag[s.active]
 if s.page==1 then
  if l~=0 and (l~=11 or i~=M.tutorialBox) then return false end
  local a=s.grid[i]
  if a.k==4 then
   if collect(s,a.loads[1].item,1)==0 then return false,"full" end
   table.remove(a.loads,1)
  elseif slot.qty>0 and not take then
   if a.qty>0 and a.item~=slot.item then return false end
   local q=math.min(M.boxSize-a.qty,slot.qty)
   if q<=0 then return false end
   a.item=slot.item a.qty=a.qty+q unload(slot,q)
  else
   if a.qty==0 then return false end
   local q=collect(s,a.item,a.qty)
   if q==0 then return false,"full" end
   a.qty=a.qty-q
   if a.qty==0 then a.item=0 end
  end
 else
  local shop=s.page==3
  if l~=0 and (j~=1 or not shop or l~=13 or take or slot.qty==0) then return false end
  local ids=s.types[s.page]
  local items=shop and s.shelf or s.stock
  if slot.qty>0 and not take then
   if items[j]>0 and ids[j]~=slot.item then return false end
   local q=math.min(slot.qty,(shop and 12 or M.capacity(s))-items[j])
   if q<=0 then return false end
   ids[j]=slot.item items[j]=items[j]+q
   unload(slot,q)
   if shop then s.listed[j]=1 end
   if l==13 then s.bot=tutorialVisitor() end
  elseif shop and not take then
   if ids[j]==0 then return false end
   s.listed[j]=1-s.listed[j]
  else
   if items[j]==0 then return false end
   local q=collect(s,ids[j],items[j])
   if q==0 then return false,"full" end
   items[j]=items[j]-q
   if shop and items[j]==0 then s.listed[j]=0 end
  end
 end
 if l>0 then s.lesson=l+1 end
 return true
end
function M.license(s) return M.eras[s.n][10]*({145,160,175,190,205,220})[s.n] end
function M.advanceCost(s)
 return M.license(s)+s.debt-s.reserve+s.repairBill+math.floor(s.payroll+.5)
end
function M.advance(s)
 if s.lesson==0 and s.n<6 and s.cash>=M.advanceCost(s) then
  local nextEra=M.start(s.n+1,s.cash-M.advanceCost(s)+320,s.rep,s.time)
  if s.slots[2]>0 then nextEra.slots[2]=1 end
  for i=2,#s.bag do nextEra.bag[i]={item=0,qty=0} end
  nextEra.day=s.day nextEra.elapsed=s.elapsed
  nextEra.today=s.today nextEra.todayCost=s.todayCost
  nextEra.activity=s.activity nextEra.previous=s.previous
  nextEra.last=s.last nextEra.closingCash=s.closingCash
  nextEra.paid={s.paid[1]+math.floor(s.payroll+.5),s.paid[2]+s.repairBill,s.paid[3]+s.debt}
  return nextEra
 end
 return s
end
-- One minute of heightened demand, rotating between finished goods,
-- materials and components. Larger orders keep basic goods viable.
function M.peak(s) return ({3,1,2})[math.floor(s.time/60)%3+1] end
function M.net(s,id,q) return (s.price[id]-M.unit(s,id))*q end
function M.staff(s,seller) return M.eras[s.n][10]*(seller and 7 or 8) end
function M.furniture(s,p) return math.floor(M.eras[s.n][10]*(p==2 and 2.5 or 4)+.5) end
function M.marketPrice(s,j)
 return math.floor(M.base(s,j)*s.market[j]+.5)
end
local function visitor(s)
 s.turn=s.turn+1
 local id=(s.turn-1)%8+1
 local r=(id-1)%4+1
 local want=({2,1,3,3})[r]
 local qty=({2,4,1,2})[r]+(M.peak(s)==want and 1 or 0)
 if want==3 then
  local goods={}
  for i=1,s.slots[3] do
   if s.listed[i]==1 and s.types[3][i]>=3 then goods[#goods+1]=s.types[3][i] end
  end
  if #goods>0 then want=goods[math.random(#goods)] end
 end
 local budget=math.ceil(M.marketPrice(s,want)*qty*(1.04+.28*math.random()))
 -- Keep the aisle by the exit free and avoid the previous stopping point.
 local spot=math.random(47,52)
 if spot>=s.spot and s.spot>=47 and s.spot<=53 then spot=spot+1 end
 s.spot=spot
 s.bot={id=id,r=r,want=want,budget=budget,qty=qty,age=0}
end
function M.available(s,j)
 local amount=0
 for i=1,s.slots[3] do
  if s.types[3][i]==j and s.listed[i]==1 then amount=amount+s.shelf[i] end
 end
 return amount
end
function M.offer(s)
 local b=s.bot
 if not b or b.age<1.6 then return end
 local j=b.want
 local p=s.price[j]
 local factor=({1.13,1.07,1.24,1.12})[b.r]+s.loyal[b.id]*.015+s.rep*.0007
 if p>M.marketPrice(s,j)*factor or p>b.budget then return end
 for i=1,s.slots[3] do
  if s.types[3][i]==j and s.listed[i]==1 and s.shelf[i]>0 then
   return i,math.min(b.qty,M.available(s,j),math.floor(b.budget/p)),j
  end
 end
end
function M.reason(s)
 if not s.bot or s.bot.age<1.6 or M.offer(s) then return end
 return M.available(s,s.bot.want)==0 and "Товар не найден" or "Слишком дорого"
end
local function finish(s)
 local slot,q,best=M.offer(s)
 local b=s.bot
 local msg=M.people[b.id].."  ·  "
 if best then
  local gross=s.price[best]*q
  local income=M.net(s,best,q)
  local left=q
  for i=slot,s.slots[3] do
   if s.listed[i]==1 and s.types[3][i]==best then
    local take=math.min(left,s.shelf[i])
    s.shelf[i]=s.shelf[i]-take left=left-take
   end
  end
  if s.lesson==14 then
   s.bot=nil s.lesson=15 s.chime=true
   return
  end
  s.gross=s.gross+gross s.fees=s.fees+gross-income
  local a=s.activity
  local id=(s.n-1)*15+best
  local row=a.rows[id] or {qty=0,total=0,cost=0}
  row.qty=row.qty+q row.total=row.total+gross row.cost=row.cost+gross-income
  a.rows[id]=row a.orders=a.orders+1 a.units=a.units+q
  s.today=s.today+gross s.todayCost=s.todayCost+gross-income
  local hold=math.min(income,s.debt-s.reserve,s.instalment>0 and s.instalment-s.reserve or math.ceil(income*.3))
  s.reserve=s.reserve+hold
  s.cash=s.cash+income-hold s.sales=s.sales+q
  s.rep=math.min(100,s.rep+1)
  s.loyal[b.id]=math.min(5,s.loyal[b.id]+1)
  s.market[best]=math.max(.80,s.market[best]-.036*q/({4,2,1.5})[math.min(best,3)])
  msg=msg..M.name(s,best).." ×"..q.."   +"..(income-hold)
  s.chime=true
 else
  local missing=M.available(s,b.want)==0
  local reason=missing and "missing" or "expensive"
  s.activity[reason]=s.activity[reason]+1
  if missing then
   s.missed[b.want]=s.missed[b.want]+1
   s.market[b.want]=math.min(1.32,s.market[b.want]+.035)
  else
   s.loyal[b.id]=math.max(-3,s.loyal[b.id]-1)
  end
  msg=msg..(missing and "нет товара" or "дорого")
 end
 table.insert(s.log,1,{msg,best~=nil}) s.log[5]=nil
 s.bot=nil s.wait=1+5*math.random()
 for j=1,15 do
  local target=M.peak(s)==math.min(j,3) and 1.17 or 1
  s.market[j]=s.market[j]+(target-s.market[j])*.18
 end
end
function M.serve(s)
 if s.page~=3 or M.distance(s,s.spot)>1.34 or not M.offer(s) then return false end
 finish(s)
 return true
end
function M.hireSeller(s)
 local fee=M.staff(s,true)
 if s.lesson~=0 or s.seller==1 or s.cash<fee then return false end
 s.seller=1 s.cash=s.cash-fee return true
end
function M.confirm(s)
 if s.lesson~=15 then return false end
 s.lesson=0 s.cash=0 s.time=0 s.bot=nil s.rep=0 s.wait=1+5*math.random()
 s.gross=0 s.fees=0 s.sales=0
 return true
end
M.beltCapacity=3
local gap=M.belt/M.beltCapacity
local function accepts(a,item)
 if not a then return false end
 if a.k==6 then return a.qty<M.boxSize and (a.qty==0 or a.item==item) end
 if a.k==4 then
  local tail=a.loads[#a.loads]
  return not tail or (#a.loads<M.beltCapacity and tail.t>=gap)
 end
 return a.item==0 and a.k<=3 and a.k==item+1
end
local function put(a,item,d)
 if a.k==4 then
  table.insert(a.loads,{item=item,t=0,entry=d})
  return
 end
 a.item=item a.moved=true a.entry=d
 if a.k==6 then a.qty=a.qty+1 end
end
-- Each cargo position is measured in seconds of belt travel. Leave half
-- a gap at a blocked end and enforce spacing across the next tile as well.
local function belts(g,dt)
 for i=1,66 do
  local a=g[i]
  if a and a.loads and a.loads[1] then
   local dst=g[nextid(i,a.d)]
   local limit=M.belt
   if not accepts(dst,a.loads[1].item) then
    limit=M.belt-gap/2
    if dst and dst.loads then
     limit=math.min(limit,M.belt+dst.loads[#dst.loads].t-gap)
    end
   end
   for _,load in ipairs(a.loads) do
    load.prev=load.t
    load.t=math.max(load.t,math.min(limit,load.t+dt))
    limit=load.t-gap
   end
  end
 end
 -- Commit after movement, so a transfer never advances twice in a tick.
 for i=1,66 do
  local a=g[i]
  local head=a and a.loads and a.loads[1]
  if head and head.t>=M.belt then
   local dst=g[nextid(i,a.d)]
   if accepts(dst,head.item) then
    put(dst,head.item,a.d)
    table.remove(a.loads,1)
   end
  end
 end
end
-- Give a ready arm first pick before the automatic forward output.
local function takeOutput(s,i,src)
 for d=1,4 do
  local j=nextid(i,d)
  local arm=s.grid[j]
  if arm and arm.k==5 and arm.d==d and arm.item==0 and arm.t==0
     and accepts(s.grid[nextid(j,d)],output(src)) then
   arm.item=output(src)
   wear(s,src) src.t=0 src.item=0
   return true
  end
 end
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
     local belt=src.loads and src.loads[1] and src.loads[1].t>=M.belt*.5
     local box=src.k==6 and src.qty>0
     local item=belt and src.loads[1].item or src.item
     if (belt or box) and accepts(dst,item) then
      c.item=item
      if box then src.qty=src.qty-1 end
      if belt then table.remove(src.loads,1)
      else
       if src.qty==0 then src.item=0 end
       src.t=0
      end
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
-- One collection and one dispatch per round. Recheck the source and
-- destination at handover so concurrent manual transfers cannot duplicate stock.
function M.route(s,outbound)
 local cycle=math.floor((s.time-s.delivery+.001)/4)
 if outbound then
  for step=0,s.slots[3]-1 do
   local j=(cycle+step)%s.slots[3]+1
   if s.listed[j]==1 and s.shelf[j]<12 then
    for k=1,s.slots[2] do
     if s.stock[k]>0 and s.types[2][k]==s.types[3][j] then
      return k,j,s.types[2][k]
     end
    end
   end
  end
 else
  local boxes={}
  for i=1,66 do
   if s.grid[i] and s.grid[i].k==6 then boxes[#boxes+1]=i end
  end
  -- Prefer a rack already assigned by the player. Use a fresh rack
  -- for goods on sale first, then for other incoming resources.
  local empty
  for j=1,s.slots[2] do
   if s.types[2][j]==0 and s.stock[j]==0 then empty=j break end
  end
  local fallback,priority
  for step=0,#boxes-1 do
   local i=boxes[(cycle+step)%#boxes+1]
   local a=s.grid[i]
   if a.qty>0 then
    for j=1,s.slots[2] do
     if s.types[2][j]==a.item and s.stock[j]<M.capacity(s) then return i,j,a.item end
    end
    if empty then
     fallback=fallback or i
     for j=1,s.slots[3] do
      if s.listed[j]==1 and s.types[3][j]==a.item then priority=priority or i end
     end
    end
   end
  end
  local i=priority or fallback
  if i then return i,empty,s.grid[i].item end
 end
end
function M.porterStatus(s)
 if s.trip then
  return s.delivery%2>=M.dropTime and "Возвращается к выходу" or
   (s.delivery>=2 and "В лавку · " or "На склад · ")..M.name(s,s.trip[3])
 end
 if M.route(s,true) or M.route(s,false) then return "Готовится к рейсу" end
 for _,a in pairs(s.grid) do
  if a.k==6 and a.qty>0 then return "Нужен стеллаж · "..M.name(s,a.item) end
 end
 for j=1,s.slots[2] do
  if s.stock[j]>0 then
   for k=1,s.slots[3] do
    if s.types[3][k]==s.types[2][j] and s.listed[k]==1 then return "Витрина заполнена" end
   end
   return "Откройте витрину · "..M.name(s,s.types[2][j])
  end
 end
 return "Ждёт товар в ящике"
end
function M.porterCost(s) return M.staff(s,false)*2 end
function M.trainPorter(s)
 local cost=M.porterCost(s)
 if s.lesson~=0 or s.courier~=1 or s.loadLimit~=1 or s.cash<cost then return false end
 s.cash=s.cash-cost s.loadLimit=5 return true
end
M.dropTime=1.35
local function deliver(s,trip,outbound)
 local i,j,id=unpack(trip)
 if outbound then
  if s.listed[j]~=1 or s.types[3][j]~=id or s.types[2][i]~=id then return end
  local q=math.min(s.loadLimit,s.stock[i],12-s.shelf[j])
  s.stock[i]=s.stock[i]-q s.shelf[j]=s.shelf[j]+q
 else
  local a=s.grid[i]
  if not a or a.k~=6 or a.item~=id or a.qty<=0 then return end
  if s.types[2][j]==0 and s.stock[j]==0 then s.types[2][j]=id end
  if s.types[2][j]~=id then return end
  local q=math.min(s.loadLimit,a.qty,M.capacity(s)-s.stock[j])
  s.stock[j]=s.stock[j]+q a.qty=a.qty-q
  if a.qty==0 then a.item=0 end
 end
end
local function courier(s,dt)
 if s.courier~=1 then return end
 -- Use integer microseconds. A saved position just before a phase
 -- boundary must not skip the next dispatch or repeat a handover.
 local pos=math.floor(s.delivery*1000000+.5)%4000000
 local remaining=math.floor(dt*1000000+.5)
 while remaining>0 do
  local t=pos%2000000
  local outbound=pos>=2000000
  local step=math.min(remaining,2000000-t)
  if not s.trip and t<650000 then
   local i,j,id=M.route(s,outbound)
   if i then s.trip={i,j,id} end
  end
  local drop=M.dropTime*1000000
  if s.trip and t<drop and t+step>=drop then deliver(s,s.trip,outbound) end
  if t+step==2000000 then s.trip=nil end
  pos=(pos+step)%4000000
  s.delivery=pos/1000000
  remaining=remaining-step
 end
end
function M.tick(s,dt)
 if s.lesson==15 or s.bankrupt==1 then return end
 if s.lesson==0 then
  s.elapsed=s.elapsed+dt
  s.payroll=s.payroll+M.salary(s)*dt/M.dayLength
  if s.elapsed+1e-7>=M.dayLength then closeDay(s) end
  if s.bankrupt==1 then return end
 end
 s.time=s.time+dt
 local g=s.grid
 for i=1,66 do
  local c=g[i]
  if c then c.moved=false end
 end
 arms(s,dt)
 belts(g,dt)
 for i=1,66 do
  local c=g[i]
  if c and c.k<=3 and not c.moved then
   local k=c.k
   if k==1 or c.item>0 then
    local duration=({4,2.6,3.2})[k]
    local speed=1+.25*s.level
    c.t=math.min(duration,c.t+dt*speed)
    if c.t>=duration then
     local a=g[nextid(i,c.d)]
     local item=output(c)
     if not takeOutput(s,i,c) and accepts(a,item) then
      wear(s,c) put(a,item,c.d) c.t=0 c.item=0
     end
    end
   end
  end
 end
 if s.lesson==10 and g[M.tutorialBox].qty>0 then s.lesson=11 end
 if s.lesson==14 then s.bot.age=math.min(5,s.bot.age+dt) end
 courier(s,dt)
 if s.lesson~=0 then return end
 if s.page~=3 and s.seller==0 then return end
 if not s.bot then
  s.wait=math.max(0,s.wait-dt)
  if s.wait>0 then return end
  visitor(s)
 end
 local duration=3.8-.008*s.rep
 s.bot.age=math.min(duration,s.bot.age+dt)
 if (s.seller==1 and s.bot.age>=2.6 and M.offer(s)) or (s.bot.age>=duration and not M.offer(s)) then finish(s) end
end
-- Numeric save format, never execute save file contents
local ledger={"day","elapsed","debt","instalment","reserve","bankrupt","today","todayCost","payroll","repairBill","wages","repairs","recipe"}
local fields={"n","cash","rep","time","sales","level","turn"}
function M.save(s)
 local v={8,s.wait,s.spot,s.gross,s.fees,s.missed[1],s.missed[2],s.missed[3],s.x,s.y,s.seller,s.slots[2],s.slots[3],s.types[2][1],s.types[2][2],s.types[2][3],s.types[3][1],s.types[3][2],s.types[3][3],s.pos,s.bag[1].item,s.bag[1].qty,s.courier,s.delivery,s.shelf[1],s.shelf[2],s.shelf[3],s.lesson,s.page,s.listed[1],s.listed[2],s.listed[3]}
 v[#v+1]=#s.bag v[#v+1]=s.active
 for i=2,#s.bag do
  v[#v+1]=s.bag[i].item v[#v+1]=s.bag[i].qty
 end
 for _,f in ipairs(ledger) do v[#v+1]=s[f] end
 for _,a in ipairs{s.last,s.spare,s.missed,s.unlocked} do for _,x in ipairs(a) do v[#v+1]=x end end
 for _,f in ipairs(fields) do v[#v+1]=s[f] end
 for _,a in ipairs{s.price,s.stock,s.market,s.loyal} do for _,x in ipairs(a) do v[#v+1]=x end end
 for i=1,66 do
  local c=s.grid[i] or cell(0)
  for _,x in ipairs{c.k,c.d,c.item,c.t,c.qty,c.entry,c.free or 0,c.wear or 0,c.recipe or 3} do v[#v+1]=x end
  if c.loads then
   v[#v+1]=#c.loads
   for _,load in ipairs(c.loads) do
    v[#v+1]=load.item v[#v+1]=load.t v[#v+1]=load.entry
   end
  end
 end
 -- Extension before the optional visitor. Old saves start with a positive visitor ID or EOF.
 v[#v+1]=-82
 for _,x in ipairs{s.loadLimit,s.closingCash,s.paid[1],s.paid[2],s.paid[3]} do v[#v+1]=x end
 for j=1,3 do v[#v+1]=s.trip and s.trip[j] or 0 end
 for _,a in ipairs{s.activity,s.previous} do
  for _,x in ipairs{a.orders,a.missing,a.expensive,a.units,a.partial} do v[#v+1]=x end
  for id=1,90 do
   local r=a.rows[id]
   if r then
    for _,x in ipairs{id,r.qty,r.total,r.cost} do v[#v+1]=x end
   end
  end
  v[#v+1]=0
 end
 local b=s.bot
 if b then for _,x in ipairs{b.id,b.r,b.want,b.budget,b.qty,b.age} do v[#v+1]=x end end
 return table.concat(v," ")
end
function M.restore(data)
 local read=data:gmatch("%S+")
 local function num()
  local n=assert(tonumber((read())))
  assert(n==n and math.abs(n)<1e15)
  return n
 end
 local version=num()
 assert(version>=1 and version<=8)
 local s=M.start(1)
 if version>=7 then s.wait=num() s.spot=num() end
 if version>=5 then s.gross=num() s.fees=num() s.missed[1]=num() s.missed[2]=num() s.missed[3]=num() end
 if version>=4 then
  s.x=num() s.y=num() s.seller=num() s.slots[2]=num() s.slots[3]=num()
  for p=2,3 do for j=1,3 do s.types[p][j]=num() end end
 end
 if version>=3 then
  s.pos=num() s.bag[1].item=num() s.bag[1].qty=num() s.courier=num() s.delivery=num()%4
  s.shelf={num(),num(),num()}
 end
 if version>=2 then
  s.lesson=num() s.page=num() s.listed={num(),num(),num()}
 else s.lesson=0 end
 if version>=8 then
  local size=num()
  assert(size>=1 and size<=#M.bagCosts+1 and size%1==0)
  s.active=num()
  for i=2,size do s.bag[i]={item=num(),qty=num()} end
  assert(s.bag[s.active])
 end
 if version>=6 then
  for _,f in ipairs(ledger) do s[f]=num() end
  for _,a in ipairs{s.last,s.spare,s.missed,s.unlocked} do for i=1,#a do a[i]=num() end end
 end
 for _,f in ipairs(fields) do s[f]=num() end
 assert(M.eras[s.n])
 for _,a in ipairs{s.price,s.stock,s.market,s.loyal} do
  for j=1,#a do
   if version<6 and j>3 and (a==s.price or a==s.market) then
    a[j]=a==s.price and M.base(s,j) or 1
   else a[j]=num() end
  end
 end
 if version<6 then
  for j=1,3 do s.price[j]=math.max(s.price[j],M.unit(s,j)+1) end
  if s.lesson>0 then s.cash=0 end
 end
 s.grid={}
 for i=1,66 do
  local k,d,it,t=num(),num(),num(),num()
  local qty,entry=0,d
  if version>=3 then qty=num() entry=num()
  elseif k==6 and it>0 then qty=1 end
  local free,wearValue,recipe=0,0,3
  if version>=6 then free=num() wearValue=num() recipe=num()
  elseif s.lesson>0 then free=1 end
  if k==7 or k==8 then s.cash=s.cash+M.cost[k]
  elseif k>0 then
   assert(M.cost[k] and M.dx[d])
   s.grid[i]={free=free,wear=wearValue,recipe=recipe,k=k,d=d,item=it,t=t,qty=qty,entry=entry}
   if k==4 then
    local belt=s.grid[i]
    belt.loads={}
    if version>=8 then
     local count=num()
     assert(count>=0 and count<=M.beltCapacity and count%1==0)
     for j=1,count do
      local load={item=num(),t=num(),entry=num()}
      assert(s.price[load.item] and M.dx[load.entry] and load.t>=0 and load.t<=M.belt)
      belt.loads[j]=load
     end
    elseif it>0 then
     belt.loads[1]={item=it,t=math.min(t,M.belt-gap/2),entry=entry}
    end
    belt.item=0 belt.t=0
   end
  end
 end
 local id=read()
 if id=="-82" then
  s.loadLimit=num() assert(s.loadLimit==1 or s.loadLimit==5)
  s.closingCash=num() s.paid={num(),num(),num()}
  local i,j,item=num(),num(),num()
  if i>0 then
   assert(i%1==0 and i<=(s.delivery>=2 and 3 or 66) and M.racks[j] and s.price[item])
   s.trip={i,j,item}
  end
  for _,a in ipairs{s.activity,s.previous} do
   a.orders=num() a.missing=num() a.expensive=num() a.units=num() a.partial=num()
   local key=num()
   while key~=0 do
    assert(key>=1 and key<=90 and key%1==0 and not a.rows[key])
    a.rows[key]={qty=num(),total=num(),cost=num()} key=num()
   end
  end
  id=read()
 else
  s.activity.partial=s.elapsed>0 and 1 or 0
  s.previous.partial=1
 end
 if id then
  local b={id=tonumber(id),r=num(),want=num(),budget=num(),qty=num(),age=num()}
  assert(M.people[b.id] and M.roles[b.r] and s.price[b.want] and b.qty>0 and b.age>=0)
  s.bot=b
 end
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
 if version<7 and s.lesson>0 then
  if s.lesson>=13 and s.lesson<=15 then
   if s.lesson==14 then
    s.bag[1].qty=s.stock[1] s.bag[1].item=s.types[2][1] s.stock[1]=0
   end
   s.page=3 s.lesson=13 s.x=10 s.y=5 s.pos=66
  elseif s.lesson>=16 then s.lesson=s.lesson-3 end
  s.slots[2]=0 s.types[2]={0,0,0}
 end
 assert(s.page==1 or s.page==2 or s.page==3)
 assert(s.lesson>=0 and s.lesson<=15 and s.lesson%1==0)
 assert(s.spot>=1 and s.spot<=66 and s.spot%1==0)
 assert(s.price[s.recipe])
 local first=s.bag[1]
 if version<8 and first.qty>M.hand then
  s.bag[2]={item=first.item,qty=first.qty-M.hand}
  first.qty=M.hand
 end
 for _,slot in ipairs(s.bag) do
  assert(slot.qty%1==0 and slot.qty>=0 and slot.qty<=M.hand)
  assert((slot.qty==0 and slot.item==0) or (slot.qty>0 and s.price[slot.item]))
 end
 for p=2,3 do
  assert(s.slots[p]>=0 and s.slots[p]<=3 and s.slots[p]%1==0)
  for j=1,3 do assert(s.types[p][j]==0 or s.price[s.types[p][j]]) end
 end
 for _,c in pairs(s.grid) do
  assert((c.item==0 or s.price[c.item]) and s.price[c.recipe] and M.dx[c.entry])
 end
 -- Only unfinished tutorials used the old elbow at cell 30.
 if s.lesson>=2 and s.lesson<=11 and s.grid[14] and s.grid[14].k==1 then
  for n,i in ipairs{14,15,16,17,18,19,30,41} do
   s.grid[11+n]=s.grid[i] s.grid[i]=nil
  end
  local arm=s.grid[M.tutorialArm]
  if arm then arm.d=s.lesson==8 and 4 or 1 end
  if not open(s,s.x,s.y) then s.pos=58 s.x,s.y=M.xy(s.pos) end
 end
 if s.lesson==10 or s.lesson==11 then assert(s.grid[M.tutorialBox] and s.grid[M.tutorialBox].k==6) end
 if s.lesson==14 and not s.bot then
  assert(s.page==3 and s.shelf[1]>0 and s.types[3][1]==3)
  s.bot=tutorialVisitor()
 end
 if s.page~=1 and not open(s,s.x,s.y) then
  s.y=math.max(s.y,1.2)
  if not open(s,s.x,s.y) then s.y=2.65 end
  s.pos=1+math.floor(s.x+.5)+11*math.floor(s.y+.5)
 end
 return s
end
return M

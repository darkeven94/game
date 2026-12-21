local M=require("sim")
math.randomseed(43)
local function run(s,seconds)
 for i=1,seconds*40 do M.tick(s,.025) end
end
local function at(s,i)
 s.pos=i s.x,s.y=M.xy(i)
end
local function reload(s)
 local data=M.save(s)
 local restored=M.restore(data)
 assert(M.save(restored)==data)
 return restored
end
local s=M.start(1)
assert(s.slots[2]==0 and s.slots[3]==1 and s.types[2][1]==0 and s.types[3][1]==0)
assert(not M.confirm(s) and not M.place(s,14,2,1))
for step,p in ipairs(M.plan) do
 assert(s.lesson==step)
 assert(not M.allowed(s,2) and not M.allowed(s,3))
 assert(not M.place(s,1,1,1))
 if step==8 then
  assert(not M.rotate(s,14,1))
  assert(M.rotate(s,M.tutorialArm,1))
 else assert(M.place(s,p[1],p[2],p[3] or 1)) end
 s=reload(s)
end
run(s,15)
assert(s.grid[M.tutorialArm].item==3 and s.lesson==10)
s=reload(s)
run(s,700)
assert(s.lesson==11 and s.grid[M.tutorialBox].qty==20)
assert(s.stock[1]==0 and s.shelf[1]==0 and not s.bot)
assert(not M.use(s,M.tutorialBox))
at(s,30)
assert(M.use(s,M.tutorialBox) and s.bag[1].qty==5 and s.grid[M.tutorialBox].qty==15)
assert(not M.visit(s,2))
at(s,66)
assert(not M.visit(s,2) and not M.purchaseWarehouse(s))
s=reload(s)
assert(M.visit(s,3) and not M.serve(s))
at(s,39)
assert(M.use(s,28) and s.shelf[1]==5 and s.bot.id==3)
s=reload(s)
assert(not M.serve(s))
run(s,20)
assert(s.sales==0 and s.lesson==14 and M.offer(s))
local cash=s.cash
at(s,50)
assert(M.serve(s) and s.cash==0 and cash==0 and s.shelf[1]==4)
s=reload(s)
local t=s.time
run(s,10)
assert(s.time==t and s.lesson==15 and not M.allowed(s,1))
assert(not M.serve(s) and M.confirm(s) and not M.confirm(s))
at(s,39)
assert(M.use(s,28) and s.listed[1]==0)
run(s,20)
assert(s.shelf[1]==4)
assert(M.use(s,28) and s.listed[1]==1)
s.price[3]=999
run(s,20)
assert(s.shelf[1]==4)
s.price[3]=24
run(s,90)
assert(M.offer(s) and s.shelf[1]==4 and s.sales==0)
at(s,66)
assert(not M.serve(s))
s=reload(s)
at(s,s.spot)
assert(M.serve(s) and not M.serve(s))
-- Inventory belongs to a physical slot. Empty slots can take a different item.
local a=M.start(2,1500)
assert(M.purchaseWarehouse(a))
a.page=2
assert(M.buy(a,2) and M.buy(a,2) and not M.buy(a,2))
at(a,36)
a.bag[1].item=2 a.bag[1].qty=5
assert(M.use(a,25) and a.stock[2]==5)
a.bag[1].item=3 a.bag[1].qty=5
assert(not M.use(a,25))
at(a,39)
assert(M.use(a,28) and M.total(a,2,3)==5)
at(a,36)
assert(M.use(a,25) and a.bag[1].item==2)
at(a,66)
assert(M.visit(a,3) and M.buy(a,3))
at(a,39)
assert(M.use(a,28) and a.types[3][1]==2)
assert(M.use(a,28,true) and a.bag[1].qty==5)
at(a,36)
assert(M.use(a,25) and a.types[3][2]==2)
a.bag[1].item=1 a.bag[1].qty=5
at(a,39)
assert(M.use(a,28) and a.types[3][1]==1 and M.total(a,3,1)==5)
a=reload(a)
assert(a.shelf[2]==5 and a.slots[2]==3)
local basic=M.start(2)
local diagonal=M.start(2)
assert(math.abs(M.move(basic,1,0,.4)-M.move(diagonal,1,-1,.4))<.0001)
assert(M.place(basic,61,1,1))
M.move(basic,1,0,.5)
assert(basic.x<=5-.62)
M.move(basic,1,-1,.3)
assert(basic.y<5)
-- Cross-belt pickup in all orientations, overflow passes a full destination.
for d=1,4 do
 local a=M.start(2)
 local belt=28
 local arm=M.nextid(belt,d)
 local box=M.nextid(arm,d)
 local forward=d%4+1
 local downstream=M.nextid(belt,forward)
 assert(M.place(a,belt,4,forward) and M.place(a,arm,5,d))
 assert(M.place(a,box,6,1) and M.place(a,downstream,4,forward))
 a.grid[belt].loads={{item=2,t=0,entry=d}}
 run(a,.8)
 assert(a.grid[belt].loads[1].item==2)
 run(a,.4)
 assert(a.grid[arm].item==2 and #a.grid[downstream].loads==0)
 run(a,1)
 assert(a.grid[box].qty==1 and a.grid[box].item==2)
 a.grid[box].qty=20
 a.grid[belt].loads={{item=2,t=0,entry=d}}
 run(a,2)
 assert(a.grid[downstream].loads[1].item==2 and a.grid[box].qty==20)
 assert(not M.place(a,box,9,1))
end
s.cash=M.warehouseCost-1
assert(not M.purchaseWarehouse(s) and not M.allowed(s,2))
s.cash=s.cash+1
assert(M.purchaseWarehouse(s) and s.cash==0 and not M.purchaseWarehouse(s))
s.types[2][1]=3
for n=1,6 do
 assert(s.slots[2]==1)
 if n>1 then
  assert(not next(s.grid))
  for i,k in ipairs{1,4,2,4,3,4,6} do assert(M.place(s,i,k,1)) end
  assert(not M.place(s,12,8,1) and not M.place(s,13,7,1))
  run(s,1)
  assert(not s.grid[12])
  s.listed[1]=1 s.types[2][1]=3 s.types[3][1]=3
 end
 s.courier=1
 s.cash=M.staff(s,true)
 assert(M.hireSeller(s) and s.cash==0 and not M.hireSeller(s))
 run(s,5400)
 assert(s.sales>0 and (n==6 and s.sales>=50 or s.cash>=M.license(s)))
 local a=reload(s)
 s=M.advance(a)
 if n<6 then assert(s.n==n+1 and s.rep==a.rep) end
end
print("PASS tutorial, 20-item limit, movement, trading, storage, saves and six eras")
-- An empty display must not despawn the customer. Distinguish price refusals.
local shop=M.start(1)
shop.lesson=0 shop.page=3
run(shop,2)
assert(shop.bot and M.reason(shop)=="Товар не найден")
local item=shop.bot.want
shop.types[3][1]=item shop.shelf[1]=1 shop.listed[1]=1
shop.price[item]=999
assert(M.reason(shop)=="Слишком дорого")
shop.price[item]=M.eras[1][item+7]
assert(M.offer(shop) and not M.reason(shop))
shop.listed[1]=0
run(shop,4)
assert(shop.missed[item]==1 and shop.sales==0)
shop=reload(shop)
assert(shop.missed[item]==1)
shop.seller=1 shop.courier=1
assert(M.net(shop,3,1)==10)
shop.slots[3]=2 shop.types[3]={1,1,0} shop.listed={1,1,0} shop.shelf={1,4,0}
shop.bot={id=2,r=2,want=1,age=2,budget=120,qty=4}
shop.price[1]=6
at(shop,M.customer)
assert(M.serve(shop) and shop.shelf[1]==0 and shop.shelf[2]==1)
assert(shop.gross==24 and shop.fees==8)
local moving=M.start(2)
assert(M.place(moving,14,1,1))
run(moving,1)
local balance=moving.cash
assert(not M.moveBuilding(moving,14,66,2) and moving.grid[14])
assert(M.moveBuilding(moving,14,15,2))
assert(moving.cash==balance and not moving.grid[14] and moving.grid[15].t>0 and moving.grid[15].d==2)
-- Starting kit cannot be converted into cash by demolition.
local f=M.start(1)
assert(f.cash==0 and M.place(f,12,1,1) and f.cash==0)
f.lesson=15 M.confirm(f)
assert(M.place(f,12,9,1) and f.cash==0 and f.spare[1]==1)
assert(M.place(f,12,1,1) and f.spare[1]==0 and f.cash==0)
run(f,599) assert(f.day==1)
run(f,1) assert(f.day==2 and f.elapsed<.001)
assert(M.borrow(f) and f.cash==600 and f.debt==660)
assert(not M.borrow(f) and not M.upgrade(f))
f.page=3 at(f,M.customer)
f.types[3][1]=3 f.listed[1]=1 f.shelf[1]=12
f.bot={id=3,r=3,want=3,qty=2,budget=80,age=2}
assert(M.serve(f) and f.reserve==20 and f.cash==600 and f.gross==48 and f.fees==28)
f=reload(f)
run(f,600)
assert(f.debt==528 and f.cash==488 and f.reserve==0 and f.last[5]==132)
f.cash=0
run(f,600)
assert(f.bankrupt==1 and f.cash==-132 and f.debt==396)
f=reload(f)
assert(M.restructure(f) and f.debt==528 and f.bankrupt==0 and f.cash==0)
f.bot={id=3,r=3,want=3,qty=1,budget=30,age=2}
assert(M.serve(f) and f.reserve==3 and f.cash==7)
run(f,600)
assert(f.debt==525 and f.cash==7)
f.cash=600
assert(M.repay(f) and f.debt==0 and f.cash==75)
local w=M.start(1)
w.lesson=0 w.seller=1 w.courier=1
run(w,600)
assert(w.wages==168 and w.bankrupt==1)
assert(M.borrow(w) and w.cash==432 and w.bankrupt==0)
local machine=M.start(2)
assert(M.place(machine,1,1,1) and M.place(machine,2,6,1))
machine.grid[1].wear=80
run(machine,600)
assert(machine.grid[2].qty==20 and machine.last[4]==38 and machine.repairs==38)
for n=1,6 do
 local v=M.start(n,1000000)
 v.lesson=0
 for i,k in ipairs{1,2,3,4,5,6} do assert(M.place(v,i,k,1)) end
 for id=4,15 do
  assert(not M.select(v,id))
  assert(M.permit(v,id) and not M.permit(v,id))
  assert(M.select(v,id) and v.grid[3].recipe==id)
  v=reload(v)
  assert(M.name(v,id) and v.unlocked[id]==1 and v.recipe==id)
  run(v,16)
  assert(v.grid[6].item==id and v.grid[6].qty>0)
  v.grid[6].item=0 v.grid[6].qty=0
  v.grid[4].loads={} v.grid[5].item=0 v.grid[5].t=0
 end
end
print("PASS calendar, salary, reserves, bankruptcy, recovery, maintenance and 72 permits")

local aisle=M.start(1)
aisle.lesson=0 aisle.page=3
M.move(aisle,0,-1,3)
assert(aisle.y==M.shopWall)
M.move(aisle,1,-1,.8)
assert(aisle.y==M.shopWall and aisle.x>2)
for n=1,35 do
 local prev=aisle.spot
 while not aisle.bot do M.tick(aisle,.025) end
 assert(aisle.spot>=47 and aisle.spot<=53 and aisle.spot~=prev)
 while aisle.bot do M.tick(aisle,.025) end
 assert(aisle.wait>=1 and aisle.wait<=6)
 aisle=reload(aisle)
 run(aisle,.95) assert(not aisle.bot)
end
local route=M.start(2,500)
assert(M.purchaseWarehouse(route) and M.place(route,1,6,1))
route.courier=1 route.grid[1].item=3 route.grid[1].qty=1
route.types[2][1]=3 route.types[3][1]=3 route.listed[1]=1
run(route,2.1)
assert(route.stock[1]==1 and route.grid[1].qty==0)
route=reload(route)
run(route,2)
assert(route.shelf[1]==1 and route.stock[1]==0)
print("PASS shop wall, warehouse, courier and random visitor positions and intervals")
local corner=M.start(2,500)
corner.page=3 corner.x=3 corner.y=1.2
assert(not M.buy(corner,3) and corner.cash==500)
M.move(corner,1e-12,0,.1)
assert(corner.x>3.4)
assert(M.buy(corner,3))

-- Back pressure, hand pickup, slot selection and save round trips.
local line=M.start(1,120)
line.lesson=0
for i,k in ipairs{1,4,4,4} do assert(M.place(line,22+i,k,1)) end
run(line,65)
line=reload(line)
for i=24,26 do
 local q=line.grid[i].loads
 assert(#q==3)
 for n=1,3 do assert(math.abs(q[n].t/M.belt-(3.5-n)/3)<.0001) end
end
assert(not M.use(line,26))
at(line,37)
assert(not M.place(line,26,9,1))
for i=1,5 do assert(M.use(line,26)) run(line,1) end
assert(line.bag[1].qty==5 and line.bag[1].item==1)
local before=M.save(line)
assert(not M.use(line,26) and M.save(line)==before)
assert(not M.upgradeBag(line))
line.cash=120
assert(M.upgradeBag(line) and line.cash==0 and not M.upgradeBag(line))
assert(M.use(line,26) and line.active==2 and line.bag[2].qty==1)
line=reload(line)
assert(line.active==2 and #line.bag==2 and M.selectSlot(line,1))
line.cash=M.cost[6]
assert(M.place(line,27,6,1))
run(line,7)
assert(line.grid[27].qty>0)
local sum=line.grid[27].qty+line.bag[1].qty+line.bag[2].qty
for i=24,26 do sum=sum+#line.grid[i].loads end
assert(sum==line.grid[23].wear)
line.cash=100000
for i=3,6 do assert(M.upgradeBag(line)) end
assert(#line.bag==6 and not M.upgradeBag(line))
local new=M.advance(line)
assert(#new.bag==6 and new.bag[1].qty==0)
local mixed=M.start(2)
assert(M.place(mixed,24,4,1) and M.upgradeBag(mixed))
mixed.grid[24].loads={{item=2,t=1.5,entry=1},{item=1,t=.8,entry=1},{item=3,t=0,entry=1}}
at(mixed,35)
assert(M.use(mixed,24) and M.use(mixed,24))
assert(mixed.bag[1].item==2 and mixed.bag[2].item==1)
assert(not M.use(mixed,24) and mixed.grid[24].loads[1].item==3)
assert(M.selectSlot(mixed,1))
mixed.page=3 at(mixed,39)
assert(M.use(mixed,28) and mixed.shelf[1]==1 and mixed.types[3][1]==2)
assert(mixed.bag[2].qty==1)
print("PASS compressed belts, bag limits, upgrades, mixed stacks and migration between eras")
-- Bent line with descending grid indices. A full output must not consume items.
local bend=M.start(2,500)
assert(M.place(bend,29,1,3) and M.place(bend,28,4,3) and M.place(bend,27,4,4))
assert(M.place(bend,16,4,4) and M.place(bend,5,6,1))
bend.grid[5].qty=20 bend.grid[5].item=1
run(bend,50)
assert(bend.grid[29].wear==9)
for _,i in ipairs{28,27,16} do assert(#bend.grid[i].loads==3) end
bend=reload(bend)
at(bend,6)
assert(M.use(bend,5) and bend.bag[1].qty==5)
assert(M.upgradeBag(bend) and M.use(bend,5,true) and bend.bag[2].qty==5)
run(bend,8)
local total=bend.grid[5].qty+10
for _,i in ipairs{28,27,16} do total=total+#bend.grid[i].loads end
assert(total==20+bend.grid[29].wear)
assert(bend.grid[5].qty>=19)
local fifo=M.start(2)
assert(M.place(fifo,1,4,1) and M.place(fifo,2,4,1))
fifo.grid[1].loads={{item=3,t=1.5,entry=1},{item=1,t=.8,entry=1},{item=2,t=.1,entry=1}}
run(fifo,5)
for j,id in ipairs{3,1,2} do assert(fifo.grid[2].loads[j].item==id) end
assert(M.rotate(fifo,2,1) and M.moveBuilding(fifo,2,4,1))
assert(#fifo.grid[4].loads==3)
print("PASS turns, full output, resumed flow, FIFO, moving a loaded belt")

-- Each shop window is accessible behind a full row of three displays.
local wall=M.start(1,1000)
wall.lesson=0 wall.page=3
assert(M.buy(wall,3) and M.buy(wall,3))
wall.x=3.5 wall.y=5
M.move(wall,0,-1,2)
assert(wall.y==M.shopWall)
for _,x in ipairs{2,5,8} do
 local delta=x-wall.x
 M.move(wall,delta,0,math.abs(delta)/4.15)
 assert(math.abs(wall.x-x)<.001)
 M.move(wall,0,-1,2)
 assert(wall.y==M.shopWall and 215+wall.y*76-71>204)
 wall=reload(wall)
 M.move(wall,0,1,1)
 assert(wall.y<=1.01)
 M.move(wall,0,-1,1)
end
M.move(wall,-1,0,1.5/4.15)
M.move(wall,0,1,1)
assert(wall.y>4)
wall.x=5
M.move(wall,0,-1,1)
assert(wall.y>=2.58)
-- Two complete lines, separately licensed and saved in all eras.
for era=1,6 do
 local both=M.start(era,50000)
 both.lesson=0
 for _,base in ipairs{12,34} do
  for j,k in ipairs{1,4,2,4,3,4,6} do assert(M.place(both,base+j-1,k,1)) end
 end
 assert(not M.select(both,4,38) and M.permit(both,4))
 assert(not M.select(both,4) and not M.select(both,4,12))
 assert(M.select(both,4,38))
 run(both,25)
 assert(both.grid[18].item==3 and both.grid[40].item==4)
 both=reload(both)
 local progress=both.grid[16].t
 local old=both.grid[18].qty
 assert(M.permit(both,5) and M.select(both,5,38))
 assert(both.grid[16].recipe==3 and both.grid[16].t==progress)
 run(both,25)
 assert(both.grid[18].qty>old and both.grid[40].item==4)
 assert(both.grid[39].loads[1].item==5)
end
print("PASS shop windows, collision, parallel output, independent recipes in six eras")

-- Direct pickups from all three buildings beat an open belt to the right.
for k=1,3 do
 for d=1,4 do
  local v=M.start(2,2000)
  local from=28
  local arm=M.nextid(from,d)
  local dst=M.nextid(arm,d)
  assert(M.place(v,from,k,1) and M.place(v,arm,5,d) and M.place(v,dst,6,1))
  if d~=1 then assert(M.place(v,29,4,1)) end
  v.grid[from].item=k-1
  if k==3 then assert(M.permit(v,4) and M.select(v,4,from)) end
  run(v,5.5)
  assert(v.grid[dst].qty==1 and v.grid[dst].item==(k==3 and 4 or k))
  assert(v.grid[from].wear==1 and v.grid[from].item==0)
  if d~=1 then assert(#v.grid[29].loads==0) end
 end
end
local p=M.start(2,4000)
assert(M.purchaseWarehouse(p) and M.place(p,1,6,1))
p.courier=1 p.types[2][1]=3 p.types[3][1]=3 p.listed[1]=1
local cost=M.porterCost(p)
p.cash=cost-1 assert(not M.trainPorter(p))
p.cash=cost assert(M.trainPorter(p) and p.cash==0 and not M.trainPorter(p))
p.grid[1].item=3 p.grid[1].qty=8
run(p,1) p=reload(p) run(p,.5)
assert(p.stock[1]==5 and p.grid[1].qty==3 and p.trip)
p=reload(p) p.shelf[1]=10 run(p,2)
assert(p.stock[1]==3 and p.shelf[1]==12 and p.trip)
run(p,2) assert(p.stock[1]==6 and p.grid[1].qty==0)
p.stock[1]=M.capacity(p)-1 p.grid[1].item=3 p.grid[1].qty=5
run(p,4) assert(p.stock[1]==M.capacity(p) and p.grid[1].qty==4)
p.stock[1]=0 run(p,3.5) p.types[2][1]=2 run(p,1)
assert(p.stock[1]==0 and p.grid[1].qty==4)
local r=M.start(1,0)
r.lesson=0 r.page=3 at(r,r.spot)
r.types[3][1]=3 r.listed[1]=1 r.shelf[1]=5
for j=1,2 do
 r.bot={id=1,r=3,want=3,budget=100,qty=j,age=2}
 r.price[3]=23+j assert(M.serve(r))
end
r.bot={id=1,r=3,want=1,budget=100,qty=1,age=4} M.tick(r,.025)
r.bot={id=1,r=3,want=3,budget=1,qty=1,age=4} M.tick(r,.025)
r=reload(r)
r.cash=10000 r.payroll=7 r.repairBill=3
r=M.advance(r) r.elapsed=599.99 M.tick(r,.025)
r=reload(r)
assert(r.previous.rows[3].total==74 and r.previous.rows[3].qty==3 and r.previous.rows[3].cost==42)
assert(r.previous.orders==2 and r.previous.expensive==1 and r.previous.missing==1)
assert(r.last[1]==74 and r.last[3]==7 and r.last[4]==3 and r.activity.units==0)
run(r,600) assert(r.previous.units==0 and not next(r.previous.rows))
print("PASS direct arms, porter capacity, handover, daily statement and migration to next era")
-- A save on the exact pickup/drop boundary must not change the phase.
local edge=M.start(2,500)
assert(M.purchaseWarehouse(edge) and M.place(edge,41,6,1))
edge.courier=1 edge.types[2][1]=3 edge.types[3][1]=3 edge.listed[1]=1
edge.grid[41].item=3 edge.grid[41].qty=9
for step=1,160 do
 M.tick(edge,.025)
 edge=reload(edge)
 assert(edge.stock[1]+edge.grid[41].qty+edge.shelf[1]==9)
end
assert(edge.shelf[1]==1 and edge.grid[41].qty==8 and edge.delivery==0)
local old=M.start(1) old.lesson=0 old.elapsed=59
old.bot={id=3,r=1,want=3,budget=100,qty=1,age=2}
local legacy=M.save(old):gsub(" %-82 .*$"," 3 1 3 100 1 2")
local migrated=M.restore(legacy)
assert(migrated.bot.id==3 and migrated.activity.partial==1 and migrated.loadLimit==1)
print("PASS courier save at each tick, previous save with active visitor")

-- A fresh warehouse should not require seeding by hand. Prefer listed goods.
for _,limit in ipairs{1,5} do
 for _,phase in ipairs{0,.0125,1.975,2.00001,3.999999} do
  local u=M.start(2,2000)
  assert(M.purchaseWarehouse(u) and M.place(u,1,6,1) and M.place(u,2,6,1))
  u.grid[1].item=1 u.grid[1].qty=10
  u.grid[2].item=3 u.grid[2].qty=10
  u.courier=1 u.loadLimit=limit u.delivery=phase
  u.types[3][1]=3 u.listed[1]=1
  for page=1,3 do
   u.page=page run(u,4) u=reload(u)
  end
  assert(u.types[2][1]==3 and u.shelf[1]>=limit and u.grid[1].qty==10)
  assert(u.shelf[1]+u.stock[1]+u.grid[2].qty==10)
 end
end
local empty=M.start(2,500)
assert(M.purchaseWarehouse(empty) and M.place(empty,1,6,1))
empty.grid[1].item=2 empty.grid[1].qty=5 empty.courier=1 empty.loadLimit=5
run(empty,5)
assert(empty.stock[1]==5 and empty.types[2][1]==2 and empty.shelf[1]==0 and empty.listed[1]==0)
assert(M.porterStatus(empty):find("Откройте"))
-- Old L-shaped tutorial saved mid-step, with finished goods.
local legacyLine=M.start(1)
for step,p in ipairs(M.plan) do
 if step==8 then assert(M.rotate(legacyLine,18,1))
 else assert(M.place(legacyLine,p[1],p[2],p[3] or 1)) end
end
run(legacyLine,40)
local count=legacyLine.grid[19].qty
local oldGrid=legacyLine.grid
legacyLine.grid={}
for j,i in ipairs{14,15,16,17,18,19,30,41} do legacyLine.grid[i]=oldGrid[j+11] end
legacyLine.grid[30].d=2
local straight=M.restore(M.save(legacyLine))
assert(straight.lesson==11 and straight.grid[19].qty==count and count>0)
for i=12,19 do assert(straight.grid[i].d==1) end
print("PASS automatic warehouse, listed priority, all pages, partial cycles, tutorial migration")

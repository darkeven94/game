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
  assert(M.rotate(s,30,1))
 else assert(M.place(s,p[1],p[2],1)) end
 s=reload(s)
end
run(s,15)
assert(s.grid[30].item==3 and s.lesson==10)
s=reload(s)
run(s,700)
assert(s.lesson==11 and s.grid[41].qty==20)
assert(s.stock[1]==0 and s.shelf[1]==0 and not s.bot)
assert(not M.use(s,41))
at(s,52)
assert(M.use(s,41) and s.count==10 and s.grid[41].qty==10)
assert(not M.visit(s,2))
at(s,66)
assert(not M.visit(s,2) and not M.purchaseWarehouse(s))
s=reload(s)
assert(M.visit(s,3) and not M.serve(s))
at(s,39)
assert(M.use(s,28) and s.shelf[1]==10 and s.bot.id==3)
s=reload(s)
assert(not M.serve(s))
run(s,20)
assert(s.sales==0 and s.lesson==14 and M.offer(s))
local cash=s.cash
at(s,50)
assert(M.serve(s) and s.cash==0 and cash==0 and s.shelf[1]==9)
s=reload(s)
local t=s.time
run(s,10)
assert(s.time==t and s.lesson==15 and not M.allowed(s,1))
assert(not M.serve(s) and M.confirm(s) and not M.confirm(s))
at(s,39)
assert(M.use(s,28) and s.listed[1]==0)
run(s,20)
assert(s.shelf[1]==9)
assert(M.use(s,28) and s.listed[1]==1)
s.price[3]=999
run(s,20)
assert(s.shelf[1]==9)
s.price[3]=24
run(s,90)
assert(M.offer(s) and s.shelf[1]==9 and s.sales==0)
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
a.cargo=2 a.count=10
assert(M.use(a,25) and a.stock[2]==10)
a.cargo=3 a.count=10
assert(not M.use(a,25))
at(a,39)
assert(M.use(a,28) and M.total(a,2,3)==10)
at(a,36)
assert(M.use(a,25) and a.cargo==2)
at(a,66)
assert(M.visit(a,3) and M.buy(a,3))
at(a,39)
assert(M.use(a,28) and a.types[3][1]==2)
assert(M.use(a,28,true) and a.count==10)
at(a,36)
assert(M.use(a,25) and a.types[3][2]==2)
a.cargo=1 a.count=5
at(a,39)
assert(M.use(a,28) and a.types[3][1]==1 and M.total(a,3,1)==5)
a=reload(a)
assert(a.shelf[2]==10 and a.slots[2]==3)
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
 a.grid[belt].item=2
 run(a,.8)
 assert(a.grid[belt].item==2)
 run(a,.4)
 assert(a.grid[arm].item==2 and a.grid[downstream].item==0)
 run(a,1)
 assert(a.grid[box].qty==1 and a.grid[box].item==2)
 a.grid[box].qty=20
 a.grid[belt].item=2
 run(a,2)
 assert(a.grid[downstream].item==2 and a.grid[box].qty==20)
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
assert(f.cash==0 and M.place(f,14,1,1) and f.cash==0)
f.lesson=15 M.confirm(f)
assert(M.place(f,14,9,1) and f.cash==0 and f.spare[1]==1)
assert(M.place(f,14,1,1) and f.spare[1]==0 and f.cash==0)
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
  v.grid[4].item=0 v.grid[4].t=0 v.grid[5].item=0 v.grid[5].t=0
 end
end
print("PASS calendar, salary, reserves, bankruptcy, recovery, maintenance and 72 permits")

local aisle=M.start(1)
aisle.lesson=0 aisle.page=3
M.move(aisle,0,-1,3)
assert(aisle.y>=1.18 and aisle.y<1.3)
M.move(aisle,1,-1,.8)
assert(aisle.y>=1.18 and aisle.x>2)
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

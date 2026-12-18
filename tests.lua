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
assert(s.slots[2]==1 and s.slots[3]==1 and s.types[2][1]==0 and s.types[3][1]==0)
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
assert(s.lesson==11 and s.grid[41].qty==100)
assert(s.stock[1]==0 and s.shelf[1]==0 and not s.bot)
assert(not M.use(s,41))
at(s,52)
assert(M.use(s,41) and s.count==10 and s.grid[41].qty==90)
assert(not M.visit(s,2))
at(s,66)
assert(not M.visit(s,3) and M.visit(s,2))
s=reload(s)
assert(not M.allowed(s,3))
at(s,39)
assert(M.use(s,28) and s.stock[1]==10 and s.types[2][1]==3 and s.count==0)
assert(not M.allowed(s,3))
assert(M.use(s,28) and s.count==10 and s.stock[1]==0)
at(s,66)
assert(M.visit(s,3) and not M.serve(s))
at(s,39)
assert(M.use(s,28) and s.shelf[1]==10 and s.bot.id==3)
s=reload(s)
assert(not M.serve(s))
run(s,20)
assert(s.sales==0 and s.lesson==17 and M.offer(s))
local cash=s.cash
at(s,50)
assert(M.serve(s) and s.cash==cash+24 and s.shelf[1]==9)
s=reload(s)
local t=s.time
run(s,10)
assert(s.time==t and s.lesson==18 and not M.allowed(s,1))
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
assert(M.offer(s) and s.shelf[1]==9 and s.sales==1)
at(s,66)
assert(not M.serve(s))
s=reload(s)
at(s,49)
assert(M.serve(s) and not M.serve(s))
-- Inventory belongs to a physical slot. Empty slots can take a different item.
local a=M.start(2,1500)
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
 a.grid[box].qty=100
 a.grid[belt].item=2
 run(a,2)
 assert(a.grid[downstream].item==2 and a.grid[box].qty==100)
 assert(not M.place(a,box,9,1))
end
for n=1,6 do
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
 run(s,600)
 assert(s.sales>0 and s.cash>=M.license(s))
 local a=reload(s)
 s=M.advance(a)
 if n<6 then assert(s.n==n+1 and s.rep==a.rep) end
end
print("PASS tutorial, 100-item limit, movement, trading, storage, saves and six eras")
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
assert(M.net(shop,100)==84)
shop.slots[3]=2 shop.types[3]={1,1,0} shop.listed={1,1,0} shop.shelf={1,4,0}
shop.bot={id=2,r=2,want=1,age=2,budget=120,qty=4}
shop.price[1]=6
at(shop,M.customer)
assert(M.serve(shop) and shop.shelf[1]==0 and shop.shelf[2]==1)
assert(shop.gross==24 and shop.fees==4)
local old=M.start(1)
old.grid[1]={k=7,d=1,item=0,t=0,qty=0,entry=1}
old.grid[2]={k=8,d=1,item=0,t=0,qty=0,entry=1}
local migrated=M.restore(M.save(old):gsub("^5 0 0 0 0 0 ","4 "))
assert(migrated.cash==387 and not next(migrated.grid))
assert(reload(migrated).cash==387)
print("PASS empty displays, price refusals, split stock, fees, legacy refunds")
local moving=M.start(2)
assert(M.place(moving,14,1,1))
run(moving,1)
local balance=moving.cash
assert(not M.moveBuilding(moving,14,66,2) and moving.grid[14])
assert(M.moveBuilding(moving,14,15,2))
assert(moving.cash==balance and not moving.grid[14] and moving.grid[15].t>0 and moving.grid[15].d==2)

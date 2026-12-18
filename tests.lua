local M=require("sim")
math.randomseed(43)
local function run(s,seconds)
 for i=1,seconds*40 do M.tick(s,.025) end
end
local function go(s,i)
 local r=assert(M.path(s,i,M.station(s,i)))
 for _,j in ipairs(r) do
  assert(M.pass(s,j))
  local valid=false
  for d=1,4 do if M.nextid(s.pos,d)==j then valid=true end end
  assert(valid)
  s.pos=j
 end
end
local function reload(s)
 local data=M.save(s)
 local restored=M.restore(data)
 assert(M.save(restored)==data)
 return restored
end
local s=M.start(1)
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
assert(s.lesson==10)
run(s,15)
assert(s.grid[30].item==3 and s.lesson==10)
s=reload(s)
run(s,30)
assert(s.lesson==11 and s.grid[41].qty==4)
assert(s.stock[3]==0 and s.shelf[3]==0 and not s.bot)
assert(not M.use(s,41))
go(s,41)
assert(M.use(s,41) and s.count==4)
assert(not M.visit(s,2))
go(s,66)
assert(not M.visit(s,3) and M.visit(s,2))
s=reload(s)
assert(not M.allowed(s,3))
go(s,31)
assert(M.use(s,31) and s.stock[3]==4 and s.count==0)
assert(not M.allowed(s,3))
assert(M.use(s,31) and s.count==4 and s.stock[3]==0)
go(s,66)
assert(M.visit(s,3) and not M.sellFirst(s))
go(s,31)
assert(M.use(s,31) and s.shelf[3]==4 and s.bot.id==3)
s=reload(s)
run(s,20)
assert(s.sales==0 and s.lesson==17)
local cash=s.cash
assert(M.sellFirst(s) and s.cash==cash+24 and s.shelf[3]==3)
s=reload(s)
local t=s.time
run(s,10)
assert(s.time==t and s.lesson==18 and not M.allowed(s,1))
assert(not M.sellFirst(s) and M.confirm(s) and not M.confirm(s))
assert(M.use(s,31) and s.listed[3]==0)
run(s,20)
assert(s.shelf[3]==3)
assert(M.use(s,31) and s.listed[3]==1)
s.price[3]=999
run(s,20)
assert(s.shelf[3]==3)
s.price[3]=24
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
 a.grid[box].qty=4
 a.grid[belt].item=2
 run(a,2)
 assert(a.grid[downstream].item==2 and a.grid[box].qty==4)
 assert(not M.place(a,box,9,1))
end
-- Exercise all eras, water boost, courier, and saves.
for n=1,6 do
 if n>1 then
  assert(not next(s.grid))
  for i,k in ipairs{1,4,2,4,3,4,6} do assert(M.place(s,i,k,1)) end
  assert(M.place(s,12,8,1) and M.place(s,13,7,1))
  run(s,1)
  assert(s.grid[1].boost)
  s.listed[3]=1
 end
 s.courier=1
 run(s,240)
 assert(s.sales>0 and s.cash>=M.license(s))
 local a=reload(s)
 s=M.advance(a)
 if n<6 then assert(s.n==n+1 and s.rep==a.rep) end
end
print("Tutorial, logistics, movement, trading, saves and all six eras passed")

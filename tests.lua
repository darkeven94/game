local M=require("sim")
math.randomseed(42)
local function run(s,t)
 for i=1,t*20 do M.tick(s,.05) end
end
local function line(s)
 assert(next(s.grid)==nil)
 for i,k in ipairs{1,4,2,4,3,4,6} do assert(M.place(s,24+i,k,1)) end
end
local s=M.start(1)
assert(M.advance(s)==s)
line(s)
assert(M.rotate(s,25,1) and s.grid[25].d==2)
run(s,20)
assert(s.stock[3]==0)
assert(M.rotate(s,25,-1))
run(s,120)
assert(s.sales==0 and not s.bot and s.stock[3]==12)
for i=1,3 do assert(M.crate(s,3,i)==4) end
M.list(s,3)
assert(s.listed[3]==0)
M.visit(s,2)
assert(s.lesson==2)
M.visit(s,3)
M.list(s,3)
assert(s.lesson==4 and s.bot.want==3)
s=M.restore(M.save(s))
run(s,60)
assert(s.sales==0)
local cash=s.cash
assert(M.sellFirst(s) and s.sales==1 and s.cash==cash+24)
assert(not M.sellFirst(s) and M.crate(s,3,3)==3)
for n=1,6 do
 assert(s.n==n)
 if n>1 then
  line(s)
  run(s,32)
  assert(s.sales==0 and s.stock[3]>0)
  M.visit(s,3)
  M.list(s,3)
 end
 run(s,180)
 assert(s.sales>0 and s.cash>=M.license(s))
 local a=M.restore(M.save(s))
 assert(M.save(a)==M.save(s))
 local b=M.advance(a)
 if n<6 then assert(b.cash==a.cash-M.license(a)+320 and b.rep==a.rep) end
 s=b
end
s=M.start(1,500)
M.skip(s)
line(s)
s.price={999,999,999}
run(s,120)
M.visit(s,3)
M.list(s,3)
run(s,40)
assert(s.sales==0 and s.stock[3]==12)
M.list(s,3)
s.price[3]=1
assert(M.place(s,1,1,1) and M.place(s,2,6,1))
assert(M.place(s,12,8,1) and M.place(s,13,7,1))
run(s,3)
assert(s.grid[1].boost and s.stock[1]==1)
assert(M.place(s,13,9,1))
run(s,1)
assert(not s.grid[1].boost)
s.price[1]=2
M.list(s,1)
run(s,45)
assert(s.sales>0 and s.stock[3]==12)
print("OK")

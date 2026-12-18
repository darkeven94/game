local M=require("sim")
math.randomseed(42)
local function run(s,t)
 for i=1,t*20 do M.tick(s,.05) end
end
local s=M.start(1)
assert(M.advance(s)==s)
for n=1,6 do
 assert(s.n==n)
 run(s,180)
 print(n,s.cash,s.sales)
 assert(s.sales>0 and s.cash>=M.license(s))
 local a=M.restore(M.save(s))
 assert(M.save(a)==M.save(s))
 local b=M.advance(a)
 if n<6 then assert(b.cash==a.cash-M.license(a) and b.rep==a.rep) end
 s=b
end
s=M.start(1)
s.price={999,999,999}
run(s,120)
assert(s.sales==0 and s.stock[3]==12)
assert(M.place(s,1,1,1) and M.place(s,2,6,1))
assert(M.place(s,12,8,1) and M.place(s,13,7,1))
run(s,3)
assert(s.grid[1].boost and s.stock[1]==1)
assert(M.place(s,13,9,1))
run(s,1)
assert(not s.grid[1].boost)
s.price[1]=2
run(s,45)
assert(s.sales>0)
print("OK")

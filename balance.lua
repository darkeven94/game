-- Identical stock supply, 10 minutes, 12 fixed seeds per scenario.
local M=require("sim")
for _,slots in ipairs{1,3} do
 for _,markup in ipairs{.8,1,1.10,1.25,1.55} do
  local net,units,miss=0,0,0
  for seed=1,12 do
   math.randomseed(seed)
   local s=M.start(1)
   s.lesson=0 s.page=3 s.seller=1 s.courier=1
   s.slots[3]=slots
   for j=1,3 do
    s.types[3][j]=4-j s.listed[j]=1
    s.price[j]=math.floor(s.price[j]*markup+.5)
   end
   for step=1,6000 do
    for j=1,slots do s.shelf[j]=12 end
    M.tick(s,.1)
   end
   net=net+s.gross-s.fees units=units+s.sales
   miss=miss+s.missed[1]+s.missed[2]+s.missed[3]
  end
  print(("slots %d price %.2f net %.1f units %.1f missed %.1f"):format(slots,markup,net/12,units/12,miss/12))
 end
end
for n=1,5 do
 local total=0
 for seed=1,12 do
  math.randomseed(seed)
  local s=M.start(n)
  s.lesson=0
  for i,k in ipairs{1,4,2,4,3,4,6} do assert(M.place(s,i,k,1)) end
  s.seller=1 s.courier=1 s.cash=0
  s.types[2][1]=3 s.types[3][1]=3 s.listed[1]=1
  while s.cash<M.license(s) and s.time<1200 do M.tick(s,.1) end
  assert(s.cash>=M.license(s))
  total=total+s.time
 end
 print(("era %d, mean seconds to license %.1f"):format(n,total/12))
end

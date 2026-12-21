-- Start at confirmation with the real teaching layout. Time estimates only.
local M=require("sim")
local function trial(seed,route,markup,hired)
 math.randomseed(seed)
 local s=M.start(1)
 for i,p in ipairs(M.plan) do
  if i==8 then M.rotate(s,M.tutorialArm,1) else assert(M.place(s,p[1],p[2],p[3] or 1)) end
 end
 s.lesson=15 M.confirm(s)
 s.page=3 s.x,s.y=M.xy(M.customer) s.pos=M.customer
 s.types[2][1]=3 s.types[3][1]=3 s.listed[1]=1
 s.slots[2]=hired s.seller=hired s.courier=hired
 s.price[3]=math.floor(24*markup+.5)
 local remaining=0
 for i=1,36000 do
  if hired==0 and s.shelf[1]==0 and remaining==0 then s.page=1 remaining=route*10 end
  if remaining>0 then
   remaining=remaining-1
   if remaining==0 then
    local c=s.grid[M.tutorialBox]
    local qty=math.min(c.qty,M.hand)
    c.qty=c.qty-qty
    if c.qty==0 then c.item=0 end
    s.shelf[1]=qty s.page=3
   end
  end
  M.tick(s,.1)
  if hired==0 and M.offer(s) and s.page==3 and s.bot.age>=2.5 then
   M.move(s,select(1,M.xy(s.spot))-s.x,0,.1)
   M.serve(s)
  end
  if s.bankrupt==1 then return 0 end
  if M.upgrade(s) then return i/600 end
 end
 return -1
end
for _,row in ipairs{{12,1,0},{25,1,0},{40,1,0},{25,1.1,0},{25,1.25,0},{0,1,1}} do
 local sum,min,max,n=0,100,0,0
 for seed=1,12 do
  local time=trial(seed,row[1],row[2],row[3])
  if time>0 then
   min=math.min(min,time) max=math.max(max,time) sum=sum+time n=n+1
  end
 end
 if n==0 then print("no upgrades within one hour",row[1],row[2],row[3])
 else print(("delivery %d s | price %.2f | staff %d | %d/12 | %.2f–%.2f avg %.2f min"):format(row[1],row[2],row[3],n,min,max,sum/n)) end
end

-- Concatenate to main.lua in a separate test installation.
local draw=love.draw
local sizes={{800,500},{1024,768},{1280,800},{1366,768},{1920,1080},{2560,1080},{1280,1024},{3440,1440}}
local scenes={"chest","storage","miss","price","sale","market","settings","tools","help","guide","catalog","bank","bankrupt","permit","upgrade","seller","hire","era","warehouse","newgame","backup","staff","porter","delivery","bag","queue","emptybag","parallel","machines","window","daily","exit","train","returning","overdrawn","rotate","preview","emptyrack"}
local index=0
local dimensions=g.getDimensions
local function render(w,h,scene)
 local fieldImage=g.newCanvas(w,h)
 g.getDimensions=function() return w,h end
 g.setCanvas(fieldImage)
 g.clear(0,0,0,1)
 mode=nil tool=0 dir=1 face=2 focusWorkshop=nil
 s=M.start(1)
 for step,p in ipairs(M.plan) do
  if step==8 then M.rotate(s,M.tutorialArm,1)
  else assert(M.place(s,p[1],p[2],p[3] or 1)) end
 end
 for n=1,680 do M.tick(s,.025) end
 assert(s.lesson==11)
 s.grid[M.tutorialBox].qty=20
 s.x=6 s.y=4
 if scene=="parallel" or scene=="machines" then
  s=M.start(1,2000) s.lesson=0
  for _,base in ipairs{12,34} do
   for j,k in ipairs{1,4,2,4,3,4,6} do assert(M.place(s,base+j-1,k,1)) end
  end
  assert(M.permit(s,4) and M.select(s,4,38))
  for i=1,1400 do M.tick(s,.025) end
  if scene=="machines" then mode="catalog" focusWorkshop=38 end
 elseif scene=="window" then
  s.lesson=0 s.page=3 s.slots[3]=3 s.x=5 s.y=M.shopWall s.pos=17 face=4
 elseif scene=="bag" or scene=="emptybag" then
  s.lesson=0 mode="bag"
  if scene=="bag" then
   s.cash=1100 s.active=2
   s.bag={{item=1,qty=5},{item=2,qty=4},{item=3,qty=2},{item=0,qty=0}}
  end
 elseif scene=="queue" then
  s=M.start(1,500) s.lesson=0
  for i=23,30 do assert(M.place(s,i,i==23 and 1 or 4,1)) end
  for i=1,4400 do M.tick(s,.025) end
  s.pos=41 s.x,s.y=M.xy(41)
 elseif scene=="emptyrack" then
  s.page=2 s.lesson=0 s.slots[2]=2 s.types[2][1]=3 s.courier=1
 elseif scene=="storage" then
  s.page=2 s.lesson=0 s.slots[2]=1 s.stock[1]=100 s.types[2][1]=3
 elseif scene=="porter" or scene=="delivery" then
  s.lesson=0 s.slots[2]=1 s.types[2][1]=3 s.courier=1 s.delivery=.45
  s.trip={M.tutorialBox,1,3}
  if scene=="delivery" then s.page=2 s.delivery=1.12 end
 elseif scene=="returning" then
  s.lesson=0 s.page=3 s.courier=1 s.slots[2]=1 s.delivery=3.64 s.trip={1,1,3}
  s.types[3][1]=3 s.shelf[1]=5 s.listed[1]=1
 elseif scene=="rotate" then
  s=M.start(1)
  for step=1,7 do
   local p=M.plan[step]
   assert(M.place(s,p[1],p[2],p[3] or 1))
  end
 elseif scene=="preview" then
  s.lesson=0 tool=4 dir=2
 elseif scene=="daily" or scene=="overdrawn" then
  s.lesson=0 s.day=2 s.closingCash=508 s.last={0,0,72,14,132}
  local a=s.previous
  a.orders=19 a.missing=5 a.expensive=2
  for j=1,12 do
   local q=1+j%4
   local r={qty=q,total=q*s.price[j],cost=q*M.unit(s,j)}
   a.rows[j]=r a.units=a.units+q s.last[1]=s.last[1]+r.total s.last[2]=s.last[2]+r.cost
  end
  mode="daily" reportPage=1 review=false
  if scene=="overdrawn" then
   s.bankrupt=1 s.closingCash=-184 s.cash=-184 s.last[4]=384 s.debt=528 s.instalment=132
  else s.cash=s.closingCash end
 elseif scene=="tools" then
  s.lesson=0 tool=1
 elseif scene=="guide" then
  s=M.start(1)
 elseif scene~="chest" then
  s.page=3 s.lesson=0 s.slots[3]=3 s.types[3]={3,1,2}
  s.listed={1,1,1} s.shelf={3,12,10}
  s.bot={id=3,r=3,want=3,budget=45,qty=1,age=3}
  if scene=="miss" then s.shelf[1]=0
  elseif scene=="price" then s.price[3]=90
  elseif scene=="staff" then
   s.slots[2]=1 s.seller=1 s.courier=1 s.types[2][1]=3 s.stock[1]=3 s.delivery=3.21 s.trip={1,1,3} s.spot=47
   s.x=1 s.y=3
  elseif scene~="sale" then mode=scene end
  if scene=="exit" then s.slots[2]=0 end
  if scene=="train" then s.cash=500 s.courier=1 end
  if scene=="bankrupt" then s.bankrupt=1 s.cash=-88 mode="bank" end
  if scene=="permit" then pending=4 s.cash=400 end
  if scene=="catalog" then s.cash=1100 end
 end
 draw()
 for i,b in ipairs(buttons) do
  assert(ox+b[1]*scale>=-.01 and oy+b[2]*sy>=-.01)
  assert(ox+(b[1]+b[3])*scale<=w+.01 and oy+(b[2]+b[4])*sy<=h+.01)
  for j=1,i-1 do
   local c=buttons[j]
   assert(b[1]>=c[1]+c[3] or c[1]>=b[1]+b[3] or b[2]>=c[2]+c[4] or c[2]>=b[2]+b[4],"button collision")
  end
 end
 g.setCanvas()
 g.getDimensions=dimensions
 local img=fieldImage:newImageData()
 for _,x in ipairs{0,w-1,math.floor(w/2)} do
  for _,y in ipairs{0,h-1,math.floor(h/2)} do
   local r,gc,b=img:getPixel(x,y)
   assert(r+gc+b>.03,"black edge")
  end
 end
 if not stretch and (w==1280 and h==800 or w==2560 or w==1024 or w==1366 or w==800) then
  img:encode("png",scene..w..".png")
 end
 img:release() fieldImage:release()
end
function love.update() end
function love.draw()
 index=index+1
 local n=math.floor((index-1)/#scenes)
 stretch=n>=#sizes
 local dims=sizes[n%#sizes+1]
 local scene=scenes[(index-1)%#scenes+1]
 local ok,err=pcall(render,dims[1],dims[2],scene)
 if not ok then
  g.setCanvas() print("FAIL",index,scene,dims[1],err) love.event.quit(1)
 elseif index==#sizes*#scenes*2 then print("UI PASS",index) love.event.quit() end
end

-- Append to a disposable copy of main.lua to drive the real input callbacks.
local draw,update=love.draw,love.update
local frame=0
local held={}
love.keyboard.isScancodeDown=function(k) return held[k] or false end
local function tick(n)
 for i=1,n do update(.01) end
end
local function move(keys,n)
 for k in keys:gmatch(".") do held[k]=true end
 tick(n) held={}
end
local function key(k) love.keypressed(k,k) end
local function click(x,y) love.mousepressed(ox+x*scale,oy+y*sy,1) end
local function snap(n) draw() g.captureScreenshot(n..".png") end
local function check(n)
 assert(s.lesson==n,"step "..s.lesson.." instead of "..n.." at "..s.x..","..s.y)
end
function love.update() end
local function test()
 frame=frame+1
 if frame==1 then
  s=M.start(1) volume=70 love.audio.setVolume(.7)
  draw()
  click(A.pos(55)) tick(60) assert(s.x==2 and s.y==5)
  move("wd",20)
  assert(math.abs(s.x-2-.83/math.sqrt(2))<.001 and s.y<5)
  move("as",20)
  for step,p in ipairs(M.plan) do
   check(step)
   if step==8 then draw() click(1105,400)
   else click(62+(p[2]-1)*131,720) click(A.pos(p[1])) end
  end
  tick(1600) check(11)
  move("d",120) move("w",72)
  click(A.pos(M.tutorialBox)) tick(10) assert(s.bag[1].qty==0)
  key("e") check(12) snap("production4")
 elseif frame==2 then
  move("s",72) move("d",72) key("e") check(13)
  assert(s.page==3 and s.slots[2]==0)
  move("a",120) move("w",48)
  click(A.pos(28)) tick(60) check(13)
  snap("shop-entry")
 elseif frame==3 then
  key("e") check(14)
  tick(800)
  check(14) assert(s.sales==0 and M.offer(s))
  snap("shop4")
 elseif frame==4 then
  move("as",25) key("e") check(15)
  draw() click(760,583) check(0) assert(s.cash==0 and s.day==1 and s.elapsed==0)
  key("f8") key("space") tick(10) draw()
  assert(s.elapsed>0 and timing.peak==.01)
  key("f8") assert(not timing)
  s.elapsed=0
  local fresh=s
  s=M.restore(M.save(fresh))
  key("f2") draw() tick(120) assert(mode=="market" and s.elapsed==0)
  key("escape") key("f4") draw() assert(mode=="bank")
  click(680,545) assert(s.cash==600 and s.debt==660)
  key("f3") draw() click(944,289) assert(mode=="permit")
  draw() click(770,586) assert(s.unlocked[4]==1 and s.cash==408)
  draw() click(944,289) assert(s.recipe==4 and not mode)
  draw() click(462,115) assert(mode=="warehouse")
  draw() click(770,586) assert(s.slots[2]==1 and s.cash==168)
  s=fresh save()
  key("escape") assert(mode=="settings")
  snap("menu4")
 elseif frame==5 then
  local time=s.time
  tick(100) assert(s.time==time and s.elapsed==0)
  click(610,426) assert(love.audio.getVolume()<=.61)
  local initial=stretch
  click(894,480) assert(stretch~=initial) draw()
  click(610,480) assert(stretch==initial) draw()
  selected=2 style=1
  click(475,535)
  assert(g.getWidth()==1024 and g.getHeight()==640,status)
  key("escape") snap("small4")
  local _,_,_,alpha=rooms[3]:newImageData():getPixel(500,500)
  assert(alpha>.95,"room lost after resize")
 elseif frame==6 then
  key("f11") assert(love.window.getFullscreen(),status)
  draw()
 elseif frame==7 then
  key("f11") assert(not love.window.getFullscreen())
  assert(display(2,2,1),status)
  assert(display(2,1,1),status)
  s.cash=900 s.lesson=0
  draw() click(1170+extraX,591) draw() click(725,590)
  assert(s.seller==1)
  s.shelf[1]=10
  tick(7400) assert(s.sales>1)
  snap("seller4")
 elseif frame==8 then
  for i=1,10 do save() end
  flushWriter()
  assert(errors:getCount()==0)
  local old=M.restore(love.filesystem.read("save-v8.txt"))
  assert(old.seller==1 and old.page==3 and old.sales==s.sales and old.cash==s.cash)
  startWriter()
  local regular=s
  s=M.start(2)
  draw()
  key("7") key("8") assert(tool==0)
  local X,Y=A.pos(14)
  local getx,gety=love.mouse.getX,love.mouse.getY
  love.mouse.getX=function() return ox+X*scale end
  love.mouse.getY=function() return oy+Y*sy end
  click(62,710) click(X,Y) key("q") key("m") assert(relocate==14)
  key("r") click(A.pos(15)) assert(s.grid[15].d==2 and not relocate)
  key("4") key("r") assert(dir==3)
  love.wheelmoved(0,-1) assert(dir==2)
  click(X,Y) key("r")
  assert(s.grid[14].d==2 and dir==3)
  love.wheelmoved(0,1) click(A.pos(16))
  assert(s.grid[16].d==4 and s.grid[14].d==2)
  key("q") key("r") assert(s.grid[14].d==3)
  dir=1
  love.mouse.getX,love.mouse.getY=getx,gety
  s=M.start(2,120)
  assert(M.place(s,47,4,1))
  s.cash=120 s.grid[47].loads={{item=1,t=1,entry=1}}
  draw() key("e")
  assert(s.bag[1].qty==1 and #s.grid[47].loads==0)
  key("tab") draw() assert(mode=="bag")
  click(733,620) assert(#s.bag==2 and s.cash==0)
  draw() click(610,265) assert(not mode and s.active==2)
  key("tab") key("1") assert(not mode and s.active==1)
  key("tab") key("tab") assert(not mode)
  s=M.start(2,2000)
  draw() key("1") click(X,Y)
  love.mousepressed(ox+X*scale,oy+Y*sy,2)
  assert(tool==0 and s.grid[14])
  key("4") love.mousepressed(ox,oy,2) assert(tool==0)
  love.mousepressed(ox+X*scale,oy+Y*sy,2) assert(not s.grid[14])
  s.slots[2]=1 s.courier=1
  draw() click(1000+extraX,591) assert(mode=="train")
  draw() click(720,584) assert(s.loadLimit==5)
  s.page=2 s.types[2][1]=3 s.stock[1]=0
  draw() click(233,745+extraY) assert(s.types[2][1]==0)
  s.page=1
  s.x=10 s.y=5 s.pos=66
  key("e") draw() assert(mode=="exit")
  click(490,415) assert(s.page==3 and not mode)
  key("e") draw() click(490,314) assert(s.page==1 and not mode)
  local person=A.person
  local poses={}
  A.person=function(x,y,phase,face,item) poses[#poses+1]={x,item} end
  for page=2,3 do
   local testState={page=page,trip={1,1,3},n=1,time=1}
   poses={}
   for _,t in ipairs{1.22,1.36,1.65,1.99} do
    testState.delivery=(page-2)*2+t
    A.porter(testState,M)
   end
   assert(#poses==4 and poses[1][2]==3 and poses[2][2]==0 and poses[4][2]==0)
   assert(poses[2][1]<poses[3][1] and poses[3][1]<poses[4][1] and poses[4][1]>840)
  end
  A.person=person
  s.elapsed=599.99 tick(5) draw() assert(mode=="daily")
  local paused=s.elapsed tick(30) assert(s.elapsed==paused)
  click(910,690) assert(not mode)
  key("f2") draw() click(526,115) assert(mode=="daily")
  key("escape")
  s.cash=0 s.repairBill=100 s.elapsed=599.99 tick(5) draw()
  assert(mode=="daily" and s.bankrupt==1)
  click(910,690) assert(mode=="bank")
  mode=nil
  for _,fps in ipairs{30,60,180,0} do
   s=M.start(2) clock=0
   for second=1,600 do
    if fps==0 then
     for _,dt in ipairs{.005,.375,.01,.61} do update(dt) end
    else
     for i=1,fps do update(1/fps) end
    end
    if second<600 then
     assert(not mode and math.abs(s.elapsed-second)<1e-6)
     assert(M.clock(s)==("%02d:%02d"):format(math.floor(second/25),math.floor(second*2.4)%60))
    end
   end
   assert(s.day==2 and mode=="daily" and s.elapsed<1e-6)
   key("escape")
  end
  print("CLOCK PASS 600 seconds at 30, 60, 180 FPS and irregular frames")
  s=regular
  key("f1") draw() click(410,492) assert(mode=="newgame")
  draw() click(780,584) assert(s.lesson==1 and s.slots[2]==0)
  key("f1") draw() click(752,497) assert(mode=="backup")
  draw() click(780,584) assert(s.seller==1 and s.page==3)
  print("SMOKE PASS",s.sales,volume)
  love.event.quit()
 end
end
function love.draw()
 local ok,err=pcall(test)
 if not ok then print("FAILED",frame,err) love.event.quit(1) end
end

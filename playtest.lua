-- Append to main.lua with identity Play81. Use the real clock and callbacks.
assert(love.filesystem.getIdentity()=="Play81")
local draw,update=love.draw,love.update
local held,shot,frames=nil,nil,0
love.keyboard.isScancodeDown=function(k) return k==held end
love.mouse.getX=function() return 0 end
love.mouse.getY=function() return 0 end
local yield=coroutine.yield
local function key(k) love.keypressed(k,k) yield() end
local function click(x,y) love.mousepressed(ox+x*scale,oy+y*sy,1) yield() end
local function snap(name) shot=name yield() end
local function go(axis,target)
 local delta=target-s[axis]
 local direction=delta>0 and 1 or -1
 held=axis=="x" and (direction>0 and "d" or "a") or (direction>0 and "s" or "w")
 local start=s.time
 while (target-s[axis])*direction>.11 do
  assert(s.time-start<5,"blocked on "..axis.." at "..s.x..","..s.y)
  yield()
 end
 held=nil yield()
end
local task=coroutine.create(function()
 s=M.start(1,2000) s.lesson=0
 math.randomseed(87)
 yield()
 for _,base in ipairs{12,34} do
  for j,k in ipairs{1,4,2,4,3,4,6} do
   key(tostring(k)) click(A.pos(base+j-1)) key("q")
  end
 end
 click(A.pos(38)) assert(focusWorkshop==38)
 click(950,289) click(761,580) click(950,289)
 assert(s.grid[16].recipe==3 and s.grid[38].recipe==4)
 click(1050,275) assert(focusWorkshop==16)
 click(587,115) assert(focusWorkshop==38)
 snap("recipes") key("escape")
 key("tab") click(695,625) key("tab")
 while s.time<36 do yield() end
 snap("two-lines")
 assert(s.grid[18].qty>=5 and s.grid[40].qty>=5)
 go("x",7) go("y",1) key("e") assert(s.bag[1].item==3)
 key("tab") key("2") go("y",3) key("e") assert(s.bag[2].item==4)
 go("y",5) go("x",10) key("e") key("3") assert(s.page==3)
 click(466,728) click(743,728) assert(s.slots[3]==3)
 go("x",2) go("y",3) key("e") assert(s.types[3][2]==4)
 key("tab") key("1") go("x",5) key("e") assert(s.types[3][1]==3)
 go("x",3.5) go("y",M.shopWall)
 held="w"
 while s.y>M.shopWall do yield() end
 held=nil
 for _,x in ipairs{2,5,8} do
  go("x",x) assert(s.y==M.shopWall)
  snap("window"..x)
 end
 go("x",6.5) go("y",4)
 while s.time<185 do
  if M.offer(s) then
   local x=M.xy(s.spot)
   go("x",x) key("e")
  else yield() end
 end
 assert(s.sales>0 and s.grid[18].qty==20 and s.grid[40].qty==20)
 assert(s.grid[18].item==3 and s.grid[40].item==4)
 snap("traded")
 print("PLAY PASS",s.time,frames,s.turn,s.sales,s.grid[18].qty,s.grid[40].qty)
 love.event.quit()
end)
function love.update(dt)
 update(dt)
 local ok,err=coroutine.resume(task)
 if not ok then print("PLAY FAIL",s.time,s.x,s.y,mode,err) love.event.quit(1) end
end
function love.draw()
 draw() frames=frames+1
 if shot then g.captureScreenshot(shot..".png") shot=nil end
end

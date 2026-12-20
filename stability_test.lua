-- Append to main.lua with a separate identity for each mode.
assert(love.filesystem.getIdentity():match("^Stability72"))
local drawScene,step=love.draw,love.update
function love.update() end
local updateFrame=step
step=function(dt)
 updateFrame(dt)
 if mode=="daily" then
  drawScene()
  love.keypressed("escape","escape")
  assert(not mode)
 end
end
local function test()
 assert(compatible==(love.filesystem.getIdentity()~="Stability72Normal"))
 assert(audioTest==(love.filesystem.getIdentity()=="Stability72Sound"))
 assert((writer==nil)==compatible)
 if compatible and not audioTest then assert(not love.audio and not sound)
 else assert(love.audio and sound) end
 local fs=love.filesystem
 local dims=g.getDimensions
 for _,d in ipairs{{1280,0},{0,800},{0,0},{1,1080},{3840,1}} do
  g.getDimensions=function() return d[1],d[2] end
  drawScene()
  assert(#buttons==0)
 end
 g.getDimensions=dims
 s=M.start(1) s.lesson=14 s.page=3 s.shelf[1]=1 s.types[3][1]=3 s.listed[1]=1
 s=M.restore(M.save(s))
 M.tick(s,2) assert(s.bot and M.offer(s))
 drawScene()
 s.pos=s.spot s.x,s.y=M.xy(s.spot)
 assert(M.serve(s) and M.confirm(s))
 step(.01) step(.075)
 writeReport()
 assert(metrics.slow==1 and fs.read("shop-"..profile..".txt"):find("frames_over_50ms=1"))
 assert(metrics.sounds==(sound and 1 or 0))
 s.cash=427
 save() flushWriter()
 assert(fs.write("save-v8.txt","7 0 49 12"))
 s=loadProgress()
 assert(s.cash==427 and s.page==3)
 save(true)
 logError("test marker")
 assert(fs.read("crash.txt"):find("test marker"))
 if not compatible then startWriter() end
 math.randomseed(51)
 s.seller=1 s.slots[3]=3 s.listed={1,1,1}
 local shown=0
 for v=1,1500 do
  local k=3+v%13
  s.types[3]={1,2,k} s.shelf={12,12,v%13}
  repeat step(.025) until s.bot
  if v%10==0 then drawScene() shown=shown+1 end
  for i=1,70 do step(.025) end
  if v%10==0 then drawScene() shown=shown+1 end
  repeat step(.025) until not s.bot
  if v%15==0 then save() step(1/180) end
 end
 flushWriter()
 local saved=loadProgress()
 assert(metrics.visits==1500 and s.turn==1500 and saved.sales==s.sales and s.sales>0)
 assert(fs.read("save-v8.txt")==fs.read("save-recovery-v8.txt"))
 print("PASS",love.filesystem.getIdentity(),s.turn,s.sales,shown,math.floor(g.getStats().texturememory/1024))
end
function love.draw()
 local ok,err=xpcall(test,debug.traceback)
 if not ok then print(err) end
 love.event.quit(ok and 0 or 1)
end

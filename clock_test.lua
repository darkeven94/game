-- Append to main.lua, isolate the save directory and run with the real LÖVE clock.
assert(love.filesystem.getIdentity()=="Clock83")
local start,delayed
local update=love.update
function love.update(dt)
 local now=love.timer.getTime()
 if not start then
  s=M.start(1,1000)
  for step,p in ipairs(M.plan) do
   if step==8 then assert(M.rotate(s,M.tutorialArm,1))
   else assert(M.place(s,p[1],p[2],p[3] or 1)) end
  end
  s.lesson=0
  assert(M.purchaseWarehouse(s))
  s.courier=1 s.listed[1]=1 s.types[3][1]=3
  s.grid[M.tutorialBox].item=3 s.grid[M.tutorialBox].qty=4
  s=M.restore(M.save(s))
  clock=0 start=now
  return
 end
 update(dt)
 local elapsed=now-start
 if not delayed and elapsed>=6 then
  delayed=true
  love.timer.sleep(.56)
 end
 if elapsed>=30 then
  local drift=math.abs(s.elapsed-elapsed)
  print("WALL CLOCK",elapsed,s.elapsed,drift,M.clock(s),"AUTO DELIVERY",s.shelf[1])
  love.event.quit(drift<.06 and s.shelf[1]>=6 and s.types[2][1]==3 and 0 or 1)
 end
end

-- Append to main.lua in an isolated test directory. Compare identical visits.
if love.filesystem.getIdentity()=="VekZaVekom" then error("Use an isolated benchmark identity in conf.lua") end
local drawGame,stepGame,loadGame=love.draw,love.update,love.load
local now=love.timer.getTime
local visits,stalls,states=0,0,{}
local section,start,drawStart,prevX
local fontCount,primitives,formatted=0,0,0
for _,name in ipairs{"newFont","rectangle","circle","ellipse","polygon","line","printf"} do
 local call=g[name]
 g[name]=function(...)
  if name=="newFont" then fontCount=fontCount+1
  elseif name=="printf" then formatted=formatted+1
  else primitives=primitives+1 end
  return call(...)
 end
end
function love.load()
 loadGame()
 math.randomseed(17)
 s=M.start(1) s.lesson=0 s.page=3 s.seller=1 s.cash=1000
 s.slots[3]=3 s.types[3]={1,2,3} s.listed={1,1,1} s.shelf={12,12,12}
 s.wait=.25
 print(g.getRendererInfo())
 fontCount=0
end
local function report()
 for _,name in ipairs{"arrival","walk","offer","idle"} do
  local r=states[name]
  table.sort(r)
  print(("%s n=%d median=%.3f p95=%.3f max=%.3f updateMax=%.3f drawAvg=%.3f shapes=%d printf=%d"):format(name,#r,r[math.ceil(#r*.5)],r[math.ceil(#r*.95)],r[#r],r.update,r.draw/#r,r.shapes/#r,r.text/#r))
 end
 print("visits",visits,"fonts",fontCount,"stationary walking frames",stalls,"sales",s.sales)
 assert(visits>=16 and s.sales>0)
 if A.prepareShop then assert(stalls<=visits and fontCount==0,"shop frame regression") end
 love.event.quit()
end
function love.update()
 start=now()
 local last=s.bot
 if not last then
  s.shelf={12,12,12}
  if visits>=16 then report() return end
  if visits>0 then s.wait=math.min(s.wait,.1) end
 end
 stepGame(1/60)
 if not last and s.bot then
  visits=visits+1 section="arrival"
 elseif not s.bot then section="idle"
 elseif s.bot.age<1.6 then section="walk"
 else section="offer" end
 states[section]=states[section] or {draw=0,update=0,shapes=0,text=0}
end
function love.draw()
 if visits>=16 and not s.bot then return end
 drawStart=now()
 primitives=0 formatted=0
 drawGame()
 local r=states[section]
 r[#r+1]=(now()-start)*1000
 r.update=math.max(r.update,(drawStart-start)*1000)
 r.draw=r.draw+(now()-drawStart)*1000
 r.shapes=r.shapes+primitives r.text=r.text+formatted
end
local person=A.person
A.person=function(x,y,p,f,c,n,who)
 if who==true then
  if section=="walk" and prevX==x then stalls=stalls+1 end
  prevX=x
 end
 return person(x,y,p,f,c,n,who)
end

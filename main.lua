local M,A=require("sim"),require("art")
local g=love.graphics
local box,col=A.box,A.color
local ink,panel,card,muted,white,gold,mint="101d29","192b38","253d4c","a7bfca","fff6df","ffca65","83e6b2"
local s,land,sound
local buttons,fonts={},{}
local speed,tool,dir,mode,clock,autosave=1,0,1,nil,0,0
local mx,my,scale,ox,oy=-1,-1,1,0,0
local msg,ttl="",0
local names={"","","","Конвейер","Захват","Лавка","Насос","Труба","Снос"}
local hints={"Добывает сырьё каждые 4 секунды.","Сырьё → полуфабрикат.","Полуфабрикат → изделие.","Передаёт предмет по стрелке.","Может перекинуть груз через пустую клетку.","Отправляет товары на общую витрину.","Подаёт воду в соседние трубы.","Ускоряет соседние цеха на 50% при подаче воды.","Возвращает стоимость здания. Груз теряется."}
local function notify(t) msg=t ttl=3 end
local function save()
 if not love.filesystem.write("save.txt",M.save(s)) then notify("Ошибка записи сохранения") end
end
function love.load()
 local ok,data=pcall(M.restore,love.filesystem.read("save.txt"))
 s=ok and data or M.start(1)
 land=g.newCanvas(942,680)
 g.setCanvas(land) A.ground() g.setCanvas()
 local wave=love.sound.newSoundData(8000,22050,16,1)
 for i=0,7999 do wave:setSample(i,.12*math.sin(i*(i<2400 and .19 or .28))*math.exp(-i/3400)) end
 sound=love.audio.newSource(wave,"static")
 if g.getWidth()>love.window.getDesktopDimensions() or g.getHeight()>select(2,love.window.getDesktopDimensions())-64 then love.window.maximize() end
 M.tick(s,0)
end
function love.quit() save() end
function love.focus(f) if not f and s then save() speed=0 end end
function love.update(dt)
 ttl=ttl-dt autosave=autosave+dt
 if autosave>8 then autosave=0 save() end
 if mode or speed==0 then return end
 clock=clock+math.min(.25,dt)*speed
 while clock>=.05 do M.tick(s,.05) clock=clock-.05 end
 if s.chime then s.chime=false sound:stop() sound:play() end
end
local function label(t,x,y,size,c,w,align,bold)
 local id=size+(bold and 100 or 0)
 if not fonts[id] then fonts[id]=g.newFont(bold and "DejaVuSans-Bold.ttf" or "DejaVuSans.ttf",size) end
 g.setFont(fonts[id]) col(c or white)
 g.printf(tostring(t),x,y,w or 400,align or "left")
end
local function inside(x,y,w,h) return mx>=x and my>=y and mx<x+w and my<y+h end
local function btn(x,y,w,h,t,fn,active,size)
 local hover=inside(x,y,w,h)
 box(active and gold or hover and "3c5968" or card,x,y,w,h,7)
 if t then label(t,x,y+math.floor((h-(size or 15)*1.2)/2),size or 15,active and ink or white,w,"center",true) end
 table.insert(buttons,{x,y,w,h,fn})
end
local function field()
 if inside(56,160,836,456) then return 1+math.floor((mx-56)/76)+11*math.floor((my-160)/76) end
end
local function build(i,k)
 if k==0 then
  local a=s.grid[i]
  if a then a.d=a.d%4+1 else notify("Выберите постройку внизу") end
 elseif not M.place(s,i,k,dir) and k~=9 then notify(s.grid[i] and "Клетка занята. ПКМ — снести" or "Не хватает монет") end
end
local function pause() speed=speed==0 and 1 or 0 end
function love.mousepressed(x,y,b)
 mx,my=(x-ox)/scale,(y-oy)/scale
 if b==1 then
  for _,v in ipairs(buttons) do if inside(v[1],v[2],v[3],v[4]) then v[5]() return end end
 end
 if mode then return end
 local i=field()
 if i then build(i,b==2 and 9 or tool) end
end
function love.keypressed(k)
 if k=="escape" then mode=nil tool=0 buttons={}
 elseif k=="f11" then love.window.setFullscreen(not love.window.getFullscreen())
 elseif not mode then
  if k=="space" then pause()
  elseif k=="r" then dir=dir%4+1
  elseif tonumber(k) then tool=tonumber(k)
  elseif k=="f1" then mode="help" end
 end
end
local arrows={"→","↓","←","↑"}
local function customer()
 local b=s.bot
 if not b then return end
 for i=1,66 do
  local a=s.grid[i]
  if a and a.k==6 then
   local x,y=A.pos(i)
   local f=math.min(1,b.age/1.7)
   local tx=x+24
   local ty=y+34
   local px=914+(tx-914)*f
   local py=613+(ty-613)*f
   local wobble=f<1 and math.sin(b.age*18)*3 or 0
   g.push() g.translate(px,py)
   box(ink,-9,5+wobble,7,11,2) box(ink,2,5-wobble,7,11,2)
   box(b.id%2==0 and "387f93" or "d37a47",-11,-6,22,15,4)
   g.translate(0,-13+math.abs(wobble)) g.scale(.52)
   A.face(b.id,0,0)
   g.pop()
   if f==1 then
    box(white,px+14,py-53,34,32,8)
    A.goods(b.want,s.n,px+31,py-37,.84)
   end
   return
  end
 end
end
local function map()
 col("ffffff") g.draw(land)
 for i=1,66 do
  local a=s.grid[i]
  local x,y=A.pos(i)
  if a then
   A.machine(a.k,s.n,x,y,1,a.d,s.time,a.wet)
   if a.item>0 and a.k>=4 then
    local dist=a.k==4 and (a.t/.55-.5)*62 or 0
    A.goods(a.item,s.n,x+M.dx[a.d]*dist,y+M.dy[a.d]*dist,1)
   end
   if a.k<=3 then
    box(ink,x-27,y+29,54,6,3)
    box(a.boost and "55dbff" or gold,x-26,y+30,52*a.t/({4,2.6,3.2})[a.k],4,2)
    box(ink,x+16,y-33,21,19,5)
    label(arrows[a.d],x+16,y-35,17,white,21,"center",true)
   end
  end
  if field()==i and not mode then
   if not a and tool>0 and tool<9 then A.machine(tool,s.n,x,y,.88,dir,s.time) end
   col(tool==9 and "ff8d70" or white) g.setLineWidth(3) g.rectangle("line",x-36,y-36,72,72,6)
  end
 end
 customer()
end
local function header(e)
 box(ink,0,0,1280,76)
 A.tree(40,61,.74,true)
 label("ВЕК ЗА ВЕКОМ",75,22,23,white,240,nil,true)
 box(card,309,16,2,44)
 label("ЭПОХА  "..s.n.." / 6",333,12,13,muted,250,nil,true)
 label(e[1],332,31,21,gold,280,nil,true)
 label("КАССА",630,12,13,muted,200,nil,true)
 label("● "..s.cash,629,30,22,gold,220,nil,true)
 label("РЕПУТАЦИЯ",824,12,13,muted,180,nil,true)
 label("★ "..s.rep,823,30,22,mint,160,nil,true)
 for i,v in ipairs{0,1,3} do
  btn(939+66*i,17,57,42,v==0 and "II" or v.."×",function() speed=v end,speed==v,18)
 end
 btn(1210,17,48,42,"?",function() mode="help" end,false,20)
 box(ink,47,91,850,42,10)
 label(e[5].."   →   "..e[6].."   →   "..e[7],65,100,18,white,470,nil,true)
 label(speed==0 and "ПАУЗА" or "Продано за эпоху  "..s.sales,552,101,16,speed==0 and gold or mint,324,"right",true)
end
local function shop(e)
 box(panel,942,76,338,724)
 label("Лавка",964,94,25,white,200,nil,true)
 label("Склад  / "..M.capacity(s),1110,102,14,muted,145,"right")
 label("ТОВАР",964,147,12,muted,112,nil,true)
 label("РЫНОК",1072,147,12,muted,70,nil,true)
 label("МОЯ ЦЕНА",1157,147,12,muted,102,"center",true)
 for j=1,3 do
  local y=170+(j-1)*68
  box(ink,958,y,306,62,8)
  A.goods(j,s.n,982,y+30,1)
  label(e[j+4],1002,y+9,13,white,83,nil,true)
  label(s.stock[j].." шт.",1005,y+32,14,mint,80)
  label(math.floor(e[j+7]*s.market[j]+.5),1082,y+20,16,muted,49,"center")
  for _,v in ipairs{-1,1} do
   btn(v<0 and 1141 or 1225,y+13,32,36,v<0 and "−" or "+",function()
    s.price[j]=math.max(1,math.min(999,s.price[j]+v*(love.keyboard.isDown("lshift","rshift") and 5 or 1)))
   end,false,18)
  end
  label(s.price[j],1173,y+20,16,gold,52,"center",true)
 end
 local b=s.bot
 if b then
  box(card,958,389,306,119,10)
  A.face(b.id,1000,438)
  label(M.people[b.id].." · "..M.roles[b.r],1039,403,15,white,227,nil,true)
  label(e[b.want+4].." ×"..b.qty,1039,429,16,gold,200,nil,true)
  label("Бюджет "..b.budget.." мон.",1039,454,15,white,220)
  box(ink,974,488,273,5,2) box(mint,974,488,273*(1-b.age/5),5,2)
 end
 label("ПОСЛЕДНИЕ ВИЗИТЫ",965,529,13,muted,300,nil,true)
 if #s.log==0 then label("Покупатель выбирает товар…",965,558,15,white) end
 for i,v in ipairs(s.log) do label(v[1],965,532+i*24,15,v[2] and mint or muted,308) end
 local cost=(s.level+1)*e[10]*5
 btn(958,667,306,45,s.level==3 and "Цеха улучшены полностью" or "Цеха и склад  ↑   "..cost.." ●",function()
  if s.level<3 then mode="upgrade" end
 end)
 btn(958,726,306,54,s.n==6 and "Космическая программа" or "Лицензия   ·   "..M.license(s).." ●",function() mode="era" end,true,16)
end
local function toolbar(e)
 box(ink,0,670,942,130)
 local hint=tool>0 and hints[tool] or "Выберите постройку   ·   R — поворот   ·   ПКМ — снос   ·   Esc — отмена"
 local i=field()
 if i and s.grid[i] then
  local a=s.grid[i]
  hint=names[a.k].."   ·   "..hints[a.k]..(a.boost and "   +50%" or "")
 end
 box(ink,47,632,850,34,8)
 label(ttl>0 and msg or hint,55,639,15,ttl>0 and gold or white,834,"center")
 for k=1,9 do
  local x=12+(k-1)*102
  btn(x,681,96,108,nil,function() tool=tool==k and 0 or k end,tool==k)
  local c=tool==k and ink or white
  label(k,x+7,686,12,c,20)
  if k~=9 then A.machine(k,s.n,x+48,714,.74,dir,s.time,true)
  else label("×",x,683,46,"fb8065",96,"center",true) end
  label(names[k],x,745,11,c,96,"center",true)
  label(k==9 and "возврат" or M.cost[k].." ●",x,765,13,tool==k and ink or gold,96,"center")
 end
end
local function dialog(e)
 buttons={}
 col("08111a",.78) g.rectangle("fill",0,0,1280,800)
 box(panel,290,155,700,490,18)
 local title,body,action,fn
 if mode=="help" then
  title="Как играть"
  body="Первая линия уже запущена. Следите за лавкой справа. Цены меняются кнопками − и +. С Shift шаг равен пяти монетам.\n\nЧтобы продавать сырьё или детали, направьте их прямо в лавку. Можно построить несколько линий. Все лавки делят один склад. Покупатели сравнивают цены с рынком и помнят прошлые сделки.\n\n1–9 — выбор, R — направление, щелчок по тому же зданию — поворот. ПКМ — снос с возвратом денег. Esc — отмена.\n\nПробел — пауза. F11 — полный экран. Прогресс сохраняется при выходе. В закрытой игре время стоит."
 elseif mode=="upgrade" then
  local cost=(s.level+1)*e[10]*5
  title="Развитие предприятия"
  body="Уровень "..s.level.." → "..(s.level+1).."\n\nСкорость добычи и обработки вырастет на 25% от базовой.\n\nВместимость склада для каждого товара вырастет с "..M.capacity(s).." до "..(M.capacity(s)+8).." единиц.\n\nУлучшения действуют до конца текущей эпохи."
  if s.cash>=cost then action="Улучшить за "..cost fn=function() s.cash=s.cash-cost s.level=s.level+1 end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 elseif s.n==6 then
  title="Космическая программа"
  body="Все лицензии получены. Финальная цель — продать 50 единиц товара за космическую эпоху.\n\nПродано "..s.sales.." из 50.\n\n"..(s.sales>=50 and "Цель достигнута! Можно продолжать торговлю." or "Улучшайте цеха и следите за ценами.")
 else
  local a=M.eras[s.n+1] local cost=M.license(s)
  title="Лицензия на производство"
  body=a[1].."\n\n"..a[5].."   →   "..a[6].."   →   "..a[7].."\n\nЗа "..cost.." монет вы получите новый участок с готовой линией. Репутация и остаток денег сохранятся.\n\nСтарые постройки, улучшения и запасы исчезнут. Вернуться в прошлую эпоху нельзя."
  if s.cash>=cost then action="Купить за "..cost fn=function() s=M.advance(s) M.tick(s,0) tool=0 end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 end
 label(title,328,190,27,gold,640,nil,true)
 label(body,328,250,17,white,616)
 btn(328,563,210,49,"Закрыть",function() mode=nil end)
 if action then btn(628,563,320,49,action,function() fn() save() mode=nil end,true) end
end
function love.draw()
 local w,h=g.getDimensions()
 scale=math.min(w/1280,h/800) ox=(w-1280*scale)/2 oy=(h-800*scale)/2
 mx,my=(love.mouse.getX()-ox)/scale,(love.mouse.getY()-oy)/scale
 g.push() g.translate(ox,oy) g.scale(scale)
 buttons={}
 local e=M.eras[s.n]
 for j=1,3 do names[j]=e[j+1] end
 map() header(e) shop(e) toolbar(e)
 if mode then dialog(e) end
 g.pop()
end

local M,A=require("sim"),require("art")
local g=love.graphics
local box,col=A.box,A.color
local ink,panel,card,muted,white,gold,mint="101d29","192b38","253d4c","a7bfca","fff6df","ffca65","83e6b2"
local s,land,sound
local buttons,fonts={},{}
local speed,tool,dir,mode,clock,autosave=1,0,1,nil,0,0
local mx,my,scale,ox,oy=-1,-1,1,0,0
local sy,extraX,extraY,dx,dy=1,0,0,0,0
local stretch=false
local relocate
local msg,ttl="",0
local rooms,scenery={},{}
local names={"","","","Конвейер","Манипулятор","Ящик",nil,nil,"Снос"}
local hints={"Добывает сырьё каждые 4 секунды.","Сырьё → полуфабрикат.","Полуфабрикат → изделие.","Передаёт предмет по стрелке.","Снимает груз с ленты позади себя и кладёт впереди.","Заберите партию вручную. Вмещает 100 предметов.",nil,nil,"Возвращает стоимость здания. Груз теряется."}
local function notify(t) msg=t ttl=3 end
local function save()
 if not love.filesystem.write("save-v5.txt",M.save(s)) then notify("Ошибка записи сохранения") end
end
local function rebuild()
 for i=1,2 do
  scenery[i]=g.newCanvas(440,680)
  g.setCanvas(scenery[i]) A.scenery(i==2) g.setCanvas()
 end
 land=g.newCanvas(942,680)
 g.setCanvas(land) A.ground() g.setCanvas()
 for p=2,3 do
  rooms[p]=g.newCanvas(942,680)
  g.setCanvas(rooms[p]) A.room(p==3) g.setCanvas()
 end
end
local loadSettings
function love.load()
 loadSettings()
 local file=love.filesystem.getInfo("save-v5.txt") and "save-v5.txt" or "save-v4.txt"
 local ok,data=pcall(M.restore,love.filesystem.read(file))
 s=ok and data or M.start(1)
 rebuild()
 local wave=love.sound.newSoundData(8000,22050,16,1)
 for i=0,7999 do wave:setSample(i,.12*math.sin(i*(i<2400 and .19 or .28))*math.exp(-i/3400)) end
 sound=love.audio.newSource(wave,"static")
 if not love.filesystem.getInfo("settings.txt") and (g.getWidth()>love.window.getDesktopDimensions() or g.getHeight()>select(2,love.window.getDesktopDimensions())-64) then love.window.maximize() end
 M.tick(s,0)
end
function love.quit() save() end
function love.focus(f) if not f and s then save() if not mode then speed=0 end end end
local function label(t,x,y,size,c,w,align,bold)
 local id=size+(bold and 100 or 0)
 if not fonts[id] then fonts[id]=g.newFont(bold and "DejaVuSans-Bold.ttf" or "DejaVuSans.ttf",size) end
 g.setFont(fonts[id]) col(c or white)
 g.printf(tostring(t),x,y,w or 400,align or "left")
end
local function inside(x,y,w,h) return mx>=x and my>=y and mx<x+w and my<y+h end
local function btn(x,y,w,h,t,fn,active,size)
 local hover=inside(x+dx,y+dy,w,h)
 box(active and gold or hover and "3c5968" or card,x,y,w,h,7)
 if t then label(t,x,y+math.floor((h-(size or 15)*1.2)/2),size or 15,active and ink or white,w,"center",true) end
 table.insert(buttons,{x+dx,y+dy,w,h,fn})
end
local arrows={"→","↓","←","↑"}
local resolutions={{800,500},{1024,640},{1280,720},{1280,800},{1366,768},{1600,900},{1920,1080},{2560,1440},{1024,768},{1280,1024},{1440,900},{1920,1200},{2560,1080},{3440,1440},{3840,2160}}
local windowModes={"Окно","Без рамки","Полный экран"}
local res,win,volume,vsync=4,1,70,1
local selected,style,sync=res,win,vsync
local status=""
local function persist()
 love.filesystem.write("settings.txt",table.concat({res,win,volume,vsync,stretch and 1 or 0}," "))
end
local function display(r,w,v,restore)
 local size=resolutions[r]
 local width,height=love.window.getDesktopDimensions()
 if w~=3 and (size[1]>width or size[2]>height) then
  if restore and r~=1 then return display(1,1,v) end
  status="Разрешение больше рабочего стола" return false
 end
 local ok,success=pcall(love.window.updateMode,w==3 and width or size[1],w==3 and height or size[2],
  {fullscreen=w==3,fullscreentype="desktop",borderless=w==2,resizable=w==1,vsync=v,centered=true})
 if ok and success then
  if land then rebuild() end
  res,win,vsync=r,w,v
  selected,style,sync=r,w,v
  status="Настройки сохранены" persist() return true
 end
 status="Этот режим недоступен" return false
end
loadSettings=function()
 local raw=love.filesystem.read("settings.txt") or ""
 local a,b,c,d,f=raw:match("^(%d+) (%d+) (%d+) (%d+) ?(%d*)$")
 stretch=f=="1"
 if resolutions[tonumber(a)] and windowModes[tonumber(b)] then
  volume=math.min(100,tonumber(c))
  display(tonumber(a),tonumber(b),math.min(1,tonumber(d)),true)
 end
 love.audio.setVolume(volume/100)
end
local function settings()
 buttons={}
 col("08111a",.83) g.rectangle("fill",-extraX,-extraY,1280+2*extraX,800+2*extraY)
 box(panel,319,90,642,620,18)
 label("Настройки",360,122,30,gold,400,nil,true)
 label("Игра на паузе",709,133,16,muted,210,"right")
 local function row(y,title,value,change)
  label(title,360,y+10,17,white,230,nil,true)
  btn(600,y,46,43,"−",function() change(-1) end,false,22)
  label(value,647,y+10,17,mint,220,"center",true)
  btn(870,y,46,43,"+",function() change(1) end,false,21)
 end
 row(202,"Режим экрана",windowModes[style],function(d) style=(style-1+d)%3+1 status="" end)
 local v=resolutions[selected]
 row(270,"Разрешение",style==3 and "Как у монитора" or v[1].." × "..v[2],function(d)
  if style~=3 then selected=(selected-1+d)%#resolutions+1 status="" else status="В полном экране используется размер монитора" end
 end)
 row(338,"Вертикальная синхр.",sync==1 and "Вкл." or "Выкл.",function() sync=1-sync status="" end)
 row(406,"Громкость",volume.." %",function(d)
  volume=math.max(0,math.min(100,volume+d*10))
  love.audio.setVolume(volume/100) persist() sound:stop() sound:play()
 end)
 row(461,"Масштаб",stretch and "Растянуть" or "Адаптивный",function()
  stretch=not stretch status="" persist()
 end)
 label(status,354,649,14,gold,570,"center")
 btn(360,516,268,50,"Применить экран",function() display(selected,style,sync) end,true)
 btn(648,516,268,50,"Продолжить",function() mode=nil buttons={} end)
 btn(360,590,268,50,"Управление",function() mode="help" buttons={} end)
 btn(648,590,268,50,"Сохранить и выйти",function() save() love.event.quit() end)
 label("Esc — вернуться   ·   F11 — полный экран",358,678,15,muted,565,"center")
end
local phase,face,moving=0,2,false
local function cursor()
 mx,my=(love.mouse.getX()-ox)/scale,(love.mouse.getY()-oy)/sy
end
local function field()
 if inside(56,160,836,456) then return 1+math.floor((mx-56)/76)+11*math.floor((my-160)/76) end
end
local function target()
 local p=M.plan[s.lesson]
 if p then return p[1] end
 if s.lesson==10 or s.lesson==11 then return 41 end
 if s.lesson==12 or s.lesson==15 then return 66 end
 if s.lesson==17 then return M.customer end
 if s.lesson>=13 and s.lesson<17 then return M.racks[1] end
end
local function visit(p)
 if M.visit(s,p) then
  tool=0 relocate=nil ttl=0 mode=nil buttons={} save()
 else notify("Подойдите к выходу справа внизу") end
end
local function nearby()
 local id,dist=nil,1.46
 for i=1,66 do
  if M.station(s,i) and M.distance(s,i)<=dist then id=i dist=M.distance(s,i) end
 end
 return id,dist
end
local function useNear(take)
 local i,d=nearby()
 local buyer=s.page==3 and M.offer(s) and M.distance(s,M.customer) or 99
 if buyer<=1.34 and (s.lesson==17 or (not take and s.count==0) or not i) and M.serve(s) then
  save() notify("Продано!") return
 end
 if M.distance(s,66)<=1.18 and (not i or M.distance(s,66)<d) then
  if s.lesson==12 then visit(2)
  elseif s.lesson==15 then visit(3)
  elseif s.lesson==0 then mode="exit" buttons={}
  else notify("Сначала выполните текущий шаг") end
  return
 end
 if i and M.use(s,i,take) then
  notify(s.count>0 and "В руках  ·  "..M.eras[s.n][s.cargo+4].." ×"..s.count or "Готово")
 elseif s.lesson>0 then notify("Подойдите к выделенному объекту и выполните подсказку")
 else notify(i and "Проверьте запасы, тип груза и свободное место" or "Подойдите ближе к объекту") end
end
local function motion(dt)
 local function key(scan,keyname)
  return (love.keyboard.isScancodeDown(scan) or love.keyboard.isDown(keyname)) and 1 or 0
 end
 local dx,dy=key("d","right")-key("a","left"),key("s","down")-key("w","up")
 local travel=M.move(s,dx,dy,dt)
 moving=travel>0
 if moving then
  face=dx==1 and 1 or dx==-1 and 3 or dy==1 and 2 or 4
  phase=phase+travel*3.85
 else phase=0 end
end
function love.update(dt)
 ttl=ttl-dt autosave=autosave+dt
 if autosave>8 then autosave=0 save() end
 if mode or speed==0 or s.lesson==18 then return end
 motion(math.min(dt,.08))
 clock=clock+math.min(.25,dt)*speed
 while clock>=.025 do M.tick(s,.025) clock=clock-.025 end
 if s.chime then s.chime=false sound:stop() sound:play() end
end
local function pause() speed=speed==0 and 1 or 0 end
local function choose(k)
 if k==7 or k==8 then return end
 local p=M.plan[s.lesson]
 if s.lesson~=0 and (not p or p[2]~=k or s.lesson==8) then notify("Выберите подсвеченный инструмент") return end
 relocate=nil
 tool=tool==k and 0 or k

end
function love.mousepressed(x,y,b)
 mx,my=(x-ox)/scale,(y-oy)/sy
 if b==1 then
  for _,v in ipairs(buttons) do if inside(v[1],v[2],v[3],v[4]) then v[5]() return end end
 end
 if mode or s.lesson==18 then return end
 local i=field()
 if not i then return end
 if s.page==1 and ((b==1 and tool~=0) or b==2) then
  if relocate then
   if b==2 then tool=0 relocate=nil
   elseif M.moveBuilding(s,relocate,i,dir) then
    tool=0 relocate=nil notify("Постройка перемещена")
   else notify("Нужна свободная клетка вдали от выхода и героя") end
   return
  end
  if s.pos==i then notify("Сначала отойдите с клетки строительства") return end
  if M.place(s,i,b==2 and 9 or tool,dir) then
   if s.lesson>0 then tool=0 end
   ttl=0
  else notify(s.lesson>0 and "Ставьте по подсказке на золотую клетку" or "Проверьте клетку, содержимое ящика и баланс") end
 end
end
function love.keypressed(k,scan)
 if s.lesson==18 then return end
 if scan=="r" or scan=="e" or scan=="q" or scan=="m" then k=scan end
 if k=="escape" then
  if mode then mode=nil
  else mode="settings" selected,style,sync=res,win,vsync status="" end
  tool=0 relocate=nil buttons={}
 elseif k=="f11" then display(res,win==3 and 1 or 3,vsync,true)
 elseif mode=="exit" and tonumber(k) then visit(tonumber(k))
 elseif not mode then
  if k=="space" then pause()
  elseif k=="q" then tool=0 relocate=nil
  elseif k=="m" and s.lesson==0 and s.page==1 then
   cursor()
   local i=field()
   local a=s.grid[i]
   if a and a.k<=5 then
    relocate=i tool=a.k dir=a.d notify("ЛКМ — поставить   ·   R — повернуть   ·   Q — отменить")
   else notify("Наведите курсор на станок, ленту или манипулятор") end
  elseif k=="e" then useNear(love.keyboard.isDown("lshift","rshift"))
  elseif k=="r" and s.page==1 then
   local delta=love.keyboard.isDown("lshift","rshift") and -1 or 1
   cursor()
   local i=field()
   if relocate then dir=(dir-1+delta)%4+1
   elseif i and s.grid[i] then
    if not M.rotate(s,i,delta) then notify("Сейчас этот объект не вращается") end
   elseif s.lesson==0 then dir=(dir-1+delta)%4+1 end
  elseif tonumber(k) and s.page==1 then choose(tonumber(k))
  elseif k=="f2" and s.lesson==0 then mode="market"
  elseif k=="f1" then mode="help" end
 end
end
local steps={
 {"Добыча","Выберите «Лесоруб» внизу, затем нажмите на золотую клетку. За 4 секунды лесоруб добудет бревно."},
 {"Первая лента","Выберите конвейер и поставьте справа от лесоруба. Стрелки показывают, куда поедет груз."},
 {"Распил","Поставьте лесопилку у конца ленты. Она превратит бревно в доску."},
 {"Доставка досок","Поставьте вторую ленту. Проследите за доской до следующего станка."},
 {"Сборка","Поставьте столяра. Он принимает доски и собирает из них столы."},
 {"Выходная лента","Добавьте конвейер справа от столяра. Здесь манипулятор будет снимать готовые столы."},
 {"Захват сбоку","Поставьте манипулятор под последней лентой. Он берёт груз с одной стороны и кладёт с другой."},
 {"Поверните захват","Наведите курсор на манипулятор и нажмите R один раз. Стрелка должна смотреть вниз, от ленты к будущему ящику."},
 {"Ящик для выдачи","Поставьте ящик под манипулятором. Он вмещает 100 предметов одного вида."},
 {"Следите за грузом","Дождитесь, пока манипулятор переложит первый стол с ленты в ящик."},
 {"Заберите стол","Подойдите к ящику с помощью WASD или стрелок. Нажмите E, чтобы взять до 10 предметов."},
 {"Путь на склад","Идите к выходу внизу справа и нажмите E, чтобы попасть на склад."},
 {"Уложите груз","Подойдите к пустому стеллажу и нажмите E. В свободной игре вы сами выбираете, какой товар здесь хранить."},
 {"Заберите со склада","Нажмите E у того же стеллажа с пустыми руками, чтобы забрать партию для продажи."},
 {"Путь в лавку","Идите к выходу внизу справа и нажмите E. Отнесите столы в торговый зал."},
 {"Откройте продажу","Подойдите к стеклянной витрине и нажмите E. Столы появятся за стеклом по цене 24 монеты."},
 {"Продайте стол","Дождитесь монетки над Таей. Подойдите к покупательнице и нажмите E, чтобы принять оплату."}
}
local function guide(e)
 box(panel,942,76,338,724)
 local step=steps[s.lesson]
 if step then
  label("ОБУЧЕНИЕ     "..s.lesson.." / 17",966,102,15,mint,288,nil,true)
  for i=1,17 do box(i<s.lesson and mint or i==s.lesson and gold or card,949+i*17,134,13,5,2) end
  label(step[1],965,163,21,gold,300,nil,true)
  label(step[2],965,212,17,white,289)
  if s.lesson==8 then
   btn(965,378,290,45,"Повернуть вниз  ↓",function() M.rotate(s,30,1) end,true)
  elseif s.lesson==17 then
   label(M.offer(s) and "●   Покупатель готов  ·  24" or "Тая выбирает товар…",965,378,16,gold,290,nil,true)
  end
 else
  label(({"Мастерская","Хранилище","Моя лавка"})[s.page],965,103,24,gold,298,nil,true)
  local tip=({"Ставьте манипулятор между лентой и ящиком. Стрелка смотрит на ящик. R меняет направление.",
  "Подойдите к стеллажу и нажмите E. Пустой стеллаж примет любой товар.",
  "Монетка над покупателем означает готовность купить. Подойдите и нажмите E."})[s.page]
  label(tip,965,154,16,white,287)
  if s.page==3 and s.bot then
   local b=s.bot
   A.face(b.id,995,296)
   label(M.people[b.id].." · "..M.roles[b.r],1033,265,15,white,230,nil,true)
   label(e[b.want+4].." ×"..b.qty.."   ·   "..b.budget.." ●",1033,293,15,gold,225)
   local slot,q,item=M.offer(s)
   if slot then label("●  "..e[item+4].." ×"..q.."   +"..M.net(s,s.price[item]*q),965,323,15,gold,298,nil,true)
   else box(mint,966,335,286*math.max(0,1-b.age/5.5),4,2) end
   for i,v in ipairs(s.log) do if i<=3 then label(v[1],964,330+i*25,14,v[2] and mint or muted,304) end end
  else
   for j=1,3 do
    A.goods(j,s.n,986,271+j*42,1)
    label(e[j+4],1014,260+j*42,16,white,129)
    label(M.total(s,2,j).."  /  "..M.total(s,3,j),1146,260+j*42,16,mint,103,"right",true)
   end
   label("ТОВАР",969,249,13,muted,130,nil,true) label("СКЛАД / ЛАВКА",1109,249,13,muted,140,"right",true)
  end
 end
 box(ink,961,447,300,71,10)
 label("В РУКАХ",979,458,12,muted,250,nil,true)
 label(s.count>0 and e[s.cargo+4].." ×"..s.count or "Пусто",979,478,19,white,222,nil,true)
 if s.count>0 then A.goods(s.cargo,s.n,1221,482,1.4) end
 label(speed==0 and "Пауза  ·  Пробел для продолжения" or "WASD / стрелки — идти\nE — действие рядом с объектом",966,537,15,muted,291)
 if s.lesson==0 then
  btn(960,593,145,49,s.courier==1 and "Носильщик ✓" or "Носильщик",function()
   if s.courier==0 then mode="hire" end
  end,false,14)
  btn(1114,593,147,49,s.seller==1 and "Продавец ✓" or "Продавец",function()
   if s.seller==0 then mode="seller" end
  end,false,14)
  btn(960,662,301,46,s.level==3 and "Цеха улучшены" or "Цеха и склад  ↑  "..((s.level+1)*e[10]*5).." ●",function() if s.level<3 then mode="upgrade" end end)
  btn(960,722,301,52,s.n==6 and "Космическая программа" or "Лицензия   ·   "..M.license(s).." ●",function() mode="era" end,true)
 else
  label("МАРШРУТ ГРУЗА",966,629,13,muted,277,nil,true)
  for i,name in ipairs{"Участок","Склад","Лавка"} do
   label((i<s.page and "✓  " or i==s.page and "●  " or "○  ")..name,966,627+i*34,18,i==s.page and gold or i<s.page and mint or muted,280,nil,true)
  end
 end
end
local function tag(x,y,w,text,c)
 box(ink,x-w/2,y,w,26,6)
 label(text,x-w/2,y+4,14,c or white,w,"center",true)
end
local function backdrop(s)
 local bg=scenery[s.page==1 and 1 or 2]
 col("ffffff")
 for side=1,2 do
  local x=side==1 and 0 or 942
  for i=0,math.ceil(extraX/440)-1 do
   g.draw(bg,x+(side==1 and -i or i)*440,0,0,side==1 and -1 or 1,1)
  end
 end
end
local function world(e)
 col("ffffff") g.draw(s.page==1 and land or rooms[s.page])
 if s.page==1 then
  for i=1,66 do
   local a=s.grid[i]
   local x,y=A.pos(i)
   if a then
    if a.k==6 then
     A.crate(x,y-5,.94,0)
     if a.qty>0 then A.badge(a.item,s.n,x,y-11,19) end
     local px,py=94+s.x*76,198+s.y*76
     local cover=math.abs(px-x)<57 and py>y and py<y+86
     local cx,cy=x,y+11
     if cover and target()==i then cx=x+79 cy=y-9 end
     box(ink,cx-32,cy,64,20,5)
     label(a.qty.."/100",cx-32,cy+2,12,mint,64,"center",true)
    else A.machine(a.k,s.n,x,y,1,a.d,s.time) end
    if a.k==4 and a.item>0 then
     local u=a.t/M.belt
     local d=u<.5 and a.entry or a.d
     A.goods(a.item,s.n,x+M.dx[d]*(u-.5)*76,y+M.dy[d]*(u-.5)*76,1)
    elseif a.k<=3 then
     if a.t>0 and a.t<({4,2.6,3.2})[a.k] then A.working(a,x,y,s.time) end
     box(ink,x-27,y+29,54,6,3)
     box(gold,x-26,y+30,52*a.t/({4,2.6,3.2})[a.k],4,2)
     tag(x+23,y-36,24,arrows[a.d])
    end
   end
  end
  for i,a in pairs(s.grid) do
   if a.k==5 then
    local x,y=A.pos(i)
    A.arm(x,y,a,s.n)
    tag(x+24,y-31,24,arrows[a.d],gold)
   end
  end
 else
  for j=1,s.slots[s.page] do
   local x,y=A.pos(M.racks[j])
   local shop=s.page==3
   local qty=shop and s.shelf[j] or s.stock[j]
   local item=s.types[s.page][j]
   A.stall(x,y,shop,item,s.n,qty,s.listed[j]==1,s.time)
   local name=item>0 and e[item+4] or "Пусто"
   tag(x,y-93,208,name.."   "..qty.." / "..(shop and 12 or M.capacity(s)),gold)
  end
  if s.page==3 and s.bot then
   local b=s.bot
   local x,y=A.pos(M.customer)
   local p=math.min(1,b.age/1.6)
   local bx,by=115+(x-115)*p,561+(y+19-561)*p
   A.person(bx,by,p<1 and s.time*14 or 0,p<1 and 1 or 2,0,s.n,true)
   tag(bx,by+13,126,M.people[b.id].."  ·  "..b.budget.." ●",gold)

  end
 end
 local gx,gy=A.pos(66)
 box("604636",gx-34,gy-32,68,65,6)
 for a=-2,2 do box("b47548",gx-28,gy+a*11-4,56,9) end
 tag(gx,gy-16,71,"Выход",white)
 local f=field()
 if relocate then local x,y=A.pos(relocate) A.corners(x,y,35,35,s.time) end
 if f and not mode and s.page==1 and tool>=1 and tool<=6 then
  local x,y=A.pos(f)
  if s.page==1 and not s.grid[f] and tool>0 and tool<9 then
   A.machine(tool,s.n,x,y,.87,dir,s.time)
   if tool<=5 then tag(x+22,y-34,24,arrows[dir],gold) end
  end
  col(white,.75) g.setLineWidth(2) g.rectangle("line",x-36,y-36,72,72,7)
 end

 local t=target()
 if t then
  local x,y=A.pos(t)
  if t==M.racks[1] and s.page>1 then
   A.corners(x,y-10,74,50,s.time)
  elseif t~=M.customer then A.corners(x,y,36,36,s.time) end
  if M.plan[s.lesson] then tag(x,s.lesson>=7 and y+42 or y-77,166,s.lesson==8 and "R  ·  Повернуть" or names[M.plan[s.lesson][2]],gold) end
 end
 local x,y=94+s.x*76,198+s.y*76
 if moving then
  for k=1,3 do
   local p=(s.time*2+k/3)%1
   col("ffdea1",.32*(1-p))
   g.circle("fill",x+math.sin(k*31)*9,y+18-p*15,2+p*4)
  end
 end
 A.person(x,y+17,phase,face,s.cargo,s.n)
 if s.count>0 then tag(x+39,y-18,44,"×"..s.count,mint) end
 if s.page==3 and s.bot and s.bot.age>=1.6 then
  local bx,by=A.pos(M.customer)
  if M.offer(s) then A.coin(bx,by-72,s.time)
  else
   local cx=bx-69
   if math.abs(y-by)<112 and x<bx then cx=bx+69 end
   box("311f2b",cx-111,by-96,222,39,9)
   col("311f2b") g.polygon("fill",bx-8,by-59,bx+8,by-59,bx,by-50)
   A.goods(s.bot.want,s.n,cx-86,by-77,.94)
   label(M.reason(s),cx-61,by-87,16,"ffb090",168,"center",true)
  end
 end
end
local function header(e)
 box(ink,0,0,1280,76)
 A.tree(40,61,.74,true)
 label("ВЕК ЗА ВЕКОМ",75,22,23,white,240,nil,true)
 box(card,309,16,2,44)
 label("ЭПОХА  "..s.n.." / 6",333,12,13,muted,250,nil,true)
 label(e[1],332,31,21,gold,280,nil,true)
 if s.lesson==0 then btn(613,6,177,64,nil,function() mode="market" end) end
 label(s.lesson==0 and "КАССА    ·    F2" or "КАССА",630,12,13,muted,170,nil,true)
 label("● "..s.cash,629,30,22,gold,162,nil,true)
 label("РЕПУТАЦИЯ",824,12,13,muted,180,nil,true)
 label("★ "..s.rep,823,30,22,mint,160,nil,true)
 for i,v in ipairs{0,1,3} do
  btn(939+66*i,17,57,42,v==0 and "II" or v.."×",function() speed=v end,speed==v,18)
 end
 btn(1210,17,48,42,"?",function() mode="help" end,false,20)
 box(ink,47,87,850,53,10)
 for i,title in ipairs{"Производство","Склад","Лавка"} do
  local x=52+(i-1)*282
  if i==s.page or not M.allowed(s,i) then
   box(i==s.page and card or ink,x,92,276,43,7)
   label(title,x,102,17,i==s.page and white or "708697",276,"center",true)
  else
   btn(x,92,276,43,"→  "..title,function() visit(i) end,s.lesson~=0,17)
  end
 end
end
local function toolbar(e)
 box(ink,0,670,942,130)
 local hint="Выберите постройку   ·   M — перенос   ·   R — поворот   ·   ПКМ — снос   ·   Q — отмена"
 local i=field()
 if s.page==1 then
  if tool>0 then hint=hints[tool] end
  if i and s.grid[i] then local a=s.grid[i] hint=names[a.k].."   ·   "..hints[a.k] end
 elseif s.page==2 then hint="E — положить или забрать    ·    Пустой стеллаж принимает любой товар"
 else hint="E — выложить или открыть / закрыть продажу    ·    Shift + E — забрать товар" end
 if M.distance(s,66)<=1.18 then hint="E  ·  Выход в другую локацию"
 elseif s.page==3 and M.offer(s) and M.distance(s,M.customer)<=1.34 and (s.lesson==17 or s.count==0 or not nearby()) then hint="E  ·  Принять оплату"
 elseif relocate then hint="Перенос   ·   ЛКМ — поставить   ·   R — повернуть   ·   Q — отменить"
 elseif nearby() and s.page==1 then hint="E  ·  Забрать партию или положить груз в ящик" end
 box(ink,47,632,850,34,8)
 label(ttl>0 and msg or hint,55,639,15,ttl>0 and gold or white,834,"center")
 if s.page>1 then
  local shop=s.page==3
  for j=1,3 do
   local x=42+(j-1)*290
   box(panel,x,681,276,105,10)
   if j<=s.slots[s.page] then
    local id=s.types[s.page][j]
    local qty=shop and s.shelf[j] or s.stock[j]
    label((shop and "Витрина " or "Стеллаж ")..j,x+16,693,15,muted,130,nil,true)
    label(qty.." / "..(shop and 12 or M.capacity(s)),x+152,693,15,mint,105,"right",true)
    if id>0 then
     A.goods(id,s.n,x+34,748,1)
     label(e[id+4],x+58,729,14,white,105,nil,true)
     if shop then
      label(s.listed[j]==1 and ("Рынок "..math.floor(e[id+7]*s.market[id]+.5)) or "Закрыто",x+58,751,13,muted,100)
      if s.lesson==0 then
       for _,v in ipairs{-1,1} do
        btn(x+(v==-1 and 148 or 234),729,33,42,v==-1 and "−" or "+",function()
         s.price[id]=math.max(1,math.min(999,s.price[id]+v*(love.keyboard.isDown("lshift","rshift") and 5 or 1)))
        end,false,18)
       end
      end
      label(s.price[id],x+180,740,16,gold,55,"center",true)
     else
      label(qty==0 and "Можно сменить товар" or "На хранении",x+58,752,14,muted,210)
     end
    else label("Поднесите любой товар",x+16,737,16,white,250) end
   elseif j==s.slots[s.page]+1 and s.lesson==0 then
    btn(x+10,706,256,53,(shop and "+ Витрина    " or "+ Стеллаж    ")..M.furniture(s,s.page).." ●",function()
     if not M.buy(s,s.page) then notify("Проверьте баланс и освободите место у стены") end
    end)
   else label("Свободное место",x,722,16,muted,276,"center") end
  end
  return
 end
 for slot,k in ipairs{1,2,3,4,5,6,9} do
  local x=14+(slot-1)*131
  local chosen=tool==k
  btn(x,680,123,110,nil,function() choose(k) end,chosen)
  local hot=M.plan[s.lesson] and s.lesson~=8 and M.plan[s.lesson][2]==k
  local c=chosen and ink or white
  if hot then col(gold) g.setLineWidth(3) g.rectangle("line",x,680,123,110,7) end
  box(ink,x+6,686,19,19,4)
  label(k,x+6,688,12,white,19,"center",true)
  if k~=9 then A.machine(k,s.n,x+62,714,.88,dir,s.time)
  else A.demolish(x+62,713) end
  label(names[k],x,745,13,c,123,"center",true)
  label(k==9 and "Возврат" or M.cost[k].." ●",x,766,14,chosen and ink or gold,123,"center")
 end
end
local function dialog(e)
 if mode=="settings" then settings() return end
 buttons={}
 col("08111a",.78) g.rectangle("fill",-extraX,-extraY,1280+2*extraX,800+2*extraY)
 box(panel,290,155,700,490,18)
 local title,body,action,fn
 if s.lesson==18 then
  title="Обучение пройдено!"
  body="Вы собрали линию, повернули манипулятор и вручную доставили первый товар через склад в лавку. Тая купила стол за 24 монеты.\n\nПосле подтверждения откроется свободная игра. Можно перестраивать участок, назначать цены и нанять носильщика. Принимайте оплату у покупателей с монеткой или наймите продавца."
  action="Понятно, продолжить"
  fn=function() M.confirm(s) end
 elseif mode=="exit" then
  label("Куда пойти?",344,202,28,gold,500,nil,true)
  for p,t in ipairs{"Производство","Склад","Лавка"} do
   if p~=s.page then btn(350,233+p*76,580,55,p.."   ·   "..t,function() visit(p) end) end
  end
  btn(350,560,580,50,"Остаться",function() mode=nil buttons={} end)
  return
 elseif mode=="market" then
  label("Торговля за эпоху",331,184,26,white,562,nil,true)
  label("Повышенный спрос  ·  "..e[4+M.peak(s)].."   ·   "..math.ceil(60-s.time%60).." с",331,232,17,gold,602,nil,true)
  for j,title in ipairs{"Товар","Рынок","Цена","Нет в продаже"} do
   label(title,({332,533,665,777})[j],285,15,muted,180,nil,true)
  end
  for j=1,3 do
   local y=278+j*42
   A.goods(j,s.n,353,y+12,1)
   label(e[j+4],385,y,17,white,141,nil,true)
   label(M.marketPrice(s,j),542,y,17,mint)
   label(s.price[j],667,y,17,gold)
   label(s.missed[j].." виз.",782,y,17,white)
  end
  label("Выручка   "..s.gross.."     •     Сотрудники   −"..s.fees.."     •     Остаток   "..(s.gross-s.fees),331,472,16,mint,620,nil,true)
  label("Доля сотрудников от продаж   "..M.rate(s).."%     ·     Продано   "..s.sales.." шт.",331,513,16,white,630)
  btn(331,563,210,49,"Закрыть",function() mode=nil buttons={} end)
  return
 elseif mode=="seller" then
  local fee=M.staff(s,true)
  title="Продавец"
  body="Продавец принимает оплату от покупателей, даже когда вы на участке или на складе. Пополняйте витрины вручную или наймите носильщика.\n\nНаём до конца эпохи стоит "..fee.." монет и 10% от продаж."
  if s.cash>=fee then action="Нанять" fn=function() M.hireSeller(s) end
  else body=body.."\n\nНе хватает "..(fee-s.cash).." мон." end
 elseif mode=="help" then
  title="Управление"
  body="WASD или стрелки — ходьба. E рядом с объектом — взять, положить или продать. Для перехода встаньте у выхода и нажмите E.\n\n1–6 — стройка. M — перенос. F2 — торговля. Q — убрать инструмент. R — повернуть. ПКМ — снос. Пробел — пауза. Esc — настройки.\n\nВ лавке Shift + E возвращает товар с витрины. Без груза E открывает или закрывает продажи. Для оплаты подойдите к покупателю с монеткой и нажмите E."
  local file
  for _,name in ipairs{"save-v4.txt","save-v3.txt","save-v2.txt","save.txt"} do
   if love.filesystem.getInfo(name) then file=name break end
  end
  if file then action="Импорт старой игры" fn=function() mode="legacy" end end
 elseif mode=="legacy" then
  title="Импорт старой игры"
  body="Импорт заменит текущую игру 0.5 и откроет свободный режим. Сначала выбирается версия 0.4, затем более ранние. За насосы и трубы вернутся монеты. Для имеющихся товаров будут открыты дополнительные стеллажи и витрины. Старый файл сохранится."
  action="Заменить прогресс"
  fn=function()
   for _,name in ipairs{"save-v4.txt","save-v3.txt","save-v2.txt","save.txt"} do
    if love.filesystem.getInfo(name) then
     local ok,old=pcall(M.restore,love.filesystem.read(name))
     if ok then s=old tool=0 relocate=nil else notify("Ошибка импорта") end
     break
    end
   end
  end
 elseif mode=="hire" then
  local fee=M.staff(s,false)
  title="Носильщик"
  body="Раз в 4 секунды работник переносит товары из ящиков на назначенные стеллажи и пополняет открытые витрины. Сначала сами положите нужный товар на стеллаж и витрину.\n\nНаём до конца эпохи стоит "..fee.." монет и 6% от продаж."
  if s.cash>=fee then action="Нанять" fn=function() s.cash=s.cash-fee s.courier=1 end
  else body=body.."\n\nНе хватает "..(fee-s.cash).." мон." end
 elseif mode=="upgrade" then
  local cost=(s.level+1)*e[10]*5
  title="Развитие предприятия"
  body="Уровень "..s.level.." → "..(s.level+1).."\n\nСкорость добычи и обработки вырастет на 25% от базовой.\n\nВместимость каждого стеллажа вырастет с "..M.capacity(s).." до "..(M.capacity(s)+50).." единиц.\n\nУлучшения действуют до конца текущей эпохи."
  if s.lesson~=0 then body=body.."\n\nЗавершите или пропустите обучение."
  elseif s.cash>=cost then action="Улучшить за "..cost fn=function() s.cash=s.cash-cost s.level=s.level+1 end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 elseif s.n==6 then
  title="Космическая программа"
  body="Все лицензии получены. Финальная цель — продать 50 единиц товара за космическую эпоху.\n\nПродано "..s.sales.." из 50.\n\n"..(s.sales>=50 and "Цель достигнута! Можно продолжать торговлю." or "Улучшайте цеха и следите за ценами.")
 else
  local a=M.eras[s.n+1] local cost=M.license(s)
  title="Лицензия на производство"
  body=a[1].."\n\n"..a[5].."   →   "..a[6].."   →   "..a[7].."\n\nЗа "..cost.." монет вы получите пустой участок и 320 монет на стройку. Репутация и остаток денег сохранятся.\n\nСтарые постройки, улучшения и запасы исчезнут. Вернуться в прошлую эпоху нельзя."
  if s.cash>=cost then action="Купить за "..cost fn=function() s=M.advance(s) M.tick(s,0) tool=0 relocate=nil end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 end
 label(title,328,190,27,gold,640,nil,true)
 label(body,328,250,17,white,616)
 if s.lesson~=18 then btn(328,563,210,49,"Закрыть",function() mode=nil end) end
 if action then btn(628,563,320,49,action,function() mode=nil buttons={} fn() save() end,true) end
end
local function shifted(x,y,fn,e)
 dx,dy=x,y
 g.push() g.translate(dx,dy) fn(e) g.pop()
 dx,dy=0,0
end
function love.draw()
 local w,h=g.getDimensions()
 scale=stretch and w/1280 or math.min(w/1280,h/800)
 sy=stretch and h/800 or scale
 ox=(w-1280*scale)/2 oy=(h-800*sy)/2
 extraX,extraY=ox/scale,oy/sy
 cursor()
 g.push() g.translate(ox,oy) g.scale(scale,sy)
 buttons={}
 local e=M.eras[s.n]
 for j=1,3 do names[j]=e[j+1] end
 box(ink,-extraX-1,-extraY-1,1282+2*extraX,802+2*extraY)
 col("ffffff")
 local bg=scenery[s.page==1 and 1 or 2]
 if extraY>0 then
  for i=-math.ceil(extraX/440),math.ceil((942+extraX)/440) do
   for j=-math.ceil(extraY/680),math.ceil(extraY/680) do
    g.draw(bg,i*440,j*680)
   end
  end
 end
 backdrop(s)
 world(e)
 box(ink,-extraX-1,670+extraY,943+2*extraX,132)
 shifted(0,extraY,toolbar,e)
 box(ink,-extraX-1,-extraY-1,1282+2*extraX,77)
 shifted(0,-extraY,header,e)
 box(panel,942+extraX,76-extraY,340,726+2*extraY)
 shifted(extraX,0,guide,e)
 if mode or s.lesson==18 then dialog(e) end
 g.pop()
end

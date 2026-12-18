local M,A=require("sim"),require("art")
local g=love.graphics
local box,col=A.box,A.color
local ink,panel,card,muted,white,gold,mint="101d29","192b38","253d4c","a7bfca","fff6df","ffca65","83e6b2"
local s,land,sound
local buttons,fonts={},{}
local speed,tool,dir,mode,clock,autosave=1,0,1,nil,0,0
local mx,my,scale,ox,oy=-1,-1,1,0,0
local msg,ttl="",0
local rooms={}
local names={"","","","Конвейер","Манипулятор","Ящик","Насос","Труба","Снос"}
local hints={"Добывает сырьё каждые 4 секунды.","Сырьё → полуфабрикат.","Полуфабрикат → изделие.","Передаёт предмет по стрелке.","Снимает груз с ленты позади себя и кладёт впереди.","Заберите партию вручную. Вмещает 4 предмета.","Подаёт воду в соседние трубы.","Ускоряет соседние цеха на 50% при подаче воды.","Возвращает стоимость здания. Груз теряется."}
local function notify(t) msg=t ttl=3 end
local function save()
 if not love.filesystem.write("save-v3.txt",M.save(s)) then notify("Ошибка записи сохранения") end
end
function love.load()
 local ok,data=pcall(M.restore,love.filesystem.read("save-v3.txt"))
 s=ok and data or M.start(1)
 land=g.newCanvas(942,680)
 g.setCanvas(land) A.ground() g.setCanvas()
 for p=2,3 do
  rooms[p]=g.newCanvas(942,680)
  g.setCanvas(rooms[p]) A.room(p==3) g.setCanvas()
 end
 local wave=love.sound.newSoundData(8000,22050,16,1)
 for i=0,7999 do wave:setSample(i,.12*math.sin(i*(i<2400 and .19 or .28))*math.exp(-i/3400)) end
 sound=love.audio.newSource(wave,"static")
 if g.getWidth()>love.window.getDesktopDimensions() or g.getHeight()>select(2,love.window.getDesktopDimensions())-64 then love.window.maximize() end
 M.tick(s,0)
end
function love.quit() save() end
function love.focus(f) if not f and s then save() speed=0 end end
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
local arrows={"→","↓","←","↑"}
local route,goal,door,progress,phase,face={},nil,nil,0,0,2
local function stop()
 route={} goal=nil door=nil
end
local function cursor()
 mx,my=(love.mouse.getX()-ox)/scale,(love.mouse.getY()-oy)/scale
end
local function field()
 if s.page~=1 then
  for _,i in ipairs(M.racks) do
   local x,y=A.pos(i)
   if inside(x-68,y-95,136,134) then return i end
  end
 end
 if inside(56,160,836,456) then return 1+math.floor((mx-56)/76)+11*math.floor((my-160)/76) end
end
local function target()
 local p=M.plan[s.lesson]
 if p then return p[1] end
 if s.lesson==10 or s.lesson==11 then return 41 end
 if s.lesson==12 or s.lesson==15 then return 66 end
 if s.lesson>=13 and s.lesson<18 then return 31 end
end
local function interact(i,take)
 if s.lesson==17 and i==31 then
  if M.sellFirst(s) then stop() save() sound:stop() sound:play() s.chime=false end
 elseif M.use(s,i,take) then
  notify(s.count>0 and "В руках  ·  "..M.eras[s.n][s.cargo+4].." ×"..s.count or "Готово")
 else notify(s.lesson>0 and "Выполните выделенный шаг" or "Проверьте товар в руках и свободные места") end
end
local function walk(i,p)
 if not i then return end
 local station=M.station(s,i)
 if s.lesson>0 and station and (i~=target() or s.lesson<11) then notify("Следуйте подсказке справа") return end
 local path=M.path(s,i,station,s.dest)
 if not path then notify("Нет прохода. Освободите путь") return end
 stop() route=path door=p goal=station and i or nil tool=0
 if speed==0 then speed=1 end
end
local function visit(p)
 if not M.allowed(s,p) then notify("Сначала выполните текущий шаг") return end
 walk(66,p)
end
local function useNear(take)
 for d=1,4 do
  local i=M.nextid(s.pos,d)
  if i and M.station(s,i) then stop() interact(i,take) return end
 end
 notify("Подойдите вплотную к ящику или прилавку")
end
local function motion(dt)
 local input
 for d,k in ipairs{"d","s","a","w"} do
  if love.keyboard.isScancodeDown(k) or love.keyboard.isDown(({"right","down","left","up"})[d]) then input=d break end
 end
 if input then stop() end
 if not s.dest then
  local nextStep
  if input then nextStep=M.nextid(s.pos,input)
  elseif #route>0 then nextStep=table.remove(route,1)
  elseif door then
   local p=door stop()
   if M.visit(s,p) then ttl=0 face=3 save() end
  elseif goal then
   local i=goal stop() interact(i,false)
  end
  if M.pass(s,nextStep) then
   s.dest=nextStep
   for d=1,4 do if M.nextid(s.pos,d)==nextStep then face=d end end
  elseif nextStep then stop() end
 end
 if s.dest then
  progress=math.min(1,progress+dt*4.25)
  phase=phase+dt*15
  if progress>=1 then
   s.pos=s.dest s.dest=nil progress=0
  end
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
 local p=M.plan[s.lesson]
 if s.lesson~=0 and (not p or p[2]~=k or s.lesson==8) then notify("Выберите подсвеченный инструмент") return end
 tool=tool==k and 0 or k
 if tool~=0 then stop() end
end
function love.mousepressed(x,y,b)
 mx,my=(x-ox)/scale,(y-oy)/scale
 if b==1 then
  for _,v in ipairs(buttons) do if inside(v[1],v[2],v[3],v[4]) then v[5]() return end end
 end
 if mode or s.lesson==18 then return end
 local i=field()
 if not i then return end
 if s.page==1 and (tool~=0 or b==2) then
  if s.pos==i or s.dest==i then notify("Сначала отойдите с клетки строительства") return end
  if M.place(s,i,b==2 and 9 or tool,dir) then
   if s.lesson>0 then tool=0 end
   ttl=0
  else notify(s.lesson>0 and "Ставьте по подсказке на золотую клетку" or "Проверьте клетку, содержимое ящика и баланс") end
 elseif b==1 then
  if i==66 and s.lesson==12 then visit(2)
  elseif i==66 and s.lesson==15 then visit(3)
  else walk(i) end
 end
end
function love.keypressed(k,scan)
 if s.lesson==18 then return end
 if scan=="r" or scan=="e" then k=scan end
 if k=="escape" then mode=nil tool=0 stop() buttons={}
 elseif k=="f11" then love.window.setFullscreen(not love.window.getFullscreen())
 elseif not mode then
  if k=="space" then pause()
  elseif k=="e" then useNear(love.keyboard.isDown("lshift","rshift"))
  elseif k=="r" and s.page==1 then
   local delta=love.keyboard.isDown("lshift","rshift") and -1 or 1
   cursor()
   local i=field()
   if i and s.grid[i] then
    if not M.rotate(s,i,delta) then notify("Сейчас этот объект не вращается") end
   elseif s.lesson==0 then dir=(dir-1+delta)%4+1 end
  elseif tonumber(k) and s.page==1 then choose(tonumber(k))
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
 {"Ящик для выдачи","Поставьте ящик под манипулятором. Он вмещает четыре предмета одного вида."},
 {"Следите за грузом","Дождитесь стола. Захват снимет его поперёк движения ленты и опустит в ящик."},
 {"Заберите стол","Нажмите на выделенный ящик. Герой подойдёт и заберёт груз. Можно подойти с помощью WASD и нажать E."},
 {"Путь на склад","Нажмите «Склад» сверху. Герой пройдёт к выходу справа внизу и перенесёт груз в руках."},
 {"Уложите груз","Нажмите на правый стеллаж «Стол». Герой подойдёт и положит груз на хранение."},
 {"Заберите со склада","Теперь нажмите на тот же стеллаж ещё раз. Герой заберёт партию для витрины."},
 {"Путь в лавку","Нажмите «Лавка» сверху. Отнесите столы покупателям."},
 {"Откройте продажу","Нажмите на правый прилавок. Герой положит туда столы и выставит их по 24 монеты."},
 {"Продайте стол","Тая хочет купить стол. Нажмите на выделенный прилавок ещё раз или нажмите E рядом с ним."}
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
   btn(965,378,290,45,"Продать за 24 ●",function() walk(31) end,true)
  end
 else
  label(({"Мастерская","Хранилище","Моя лавка"})[s.page],965,103,24,gold,298,nil,true)
  local tip=({"Ставьте манипулятор между лентой и ящиком. Стрелка смотрит на ящик. R меняет направление.",
  "Нажмите на стеллаж, чтобы положить груз или взять до четырёх предметов.",
  "Нажмите на прилавок с грузом для выкладки. Без груза — открыть или закрыть продажу."})[s.page]
  label(tip,965,154,16,white,287)
  if s.page==3 and s.bot then
   local b=s.bot
   A.face(b.id,995,296)
   label(M.people[b.id].." · "..M.roles[b.r],1033,265,15,white,230,nil,true)
   label(e[b.want+4].." ×"..b.qty.."   ·   "..b.budget.." ●",1033,293,15,gold,225)
   box(mint,966,335,286*(1-b.age/5),4,2)
   for i,v in ipairs(s.log) do if i<=3 then label(v[1],964,330+i*25,14,v[2] and mint or muted,304) end end
  else
   for j=1,3 do
    A.goods(j,s.n,986,271+j*42,1)
    label(e[j+4],1014,260+j*42,16,white,129)
    label(s.stock[j].."  /  "..s.shelf[j],1146,260+j*42,16,mint,103,"right",true)
   end
   label("ТОВАР                  СКЛАД / ЛАВКА",969,249,13,muted,290,nil,true)
  end
 end
 box(ink,961,447,300,71,10)
 label("В РУКАХ",979,458,12,muted,250,nil,true)
 label(s.count>0 and e[s.cargo+4].." ×"..s.count or "Пусто",979,478,19,white,222,nil,true)
 if s.count>0 then A.goods(s.cargo,s.n,1221,482,1.4) end
 label(speed==0 and "Пауза  ·  Пробел для продолжения" or "WASD или щелчок — идти\nE — действие рядом с объектом",966,537,15,muted,291)
 if s.lesson==0 then
  local fee=e[10]*12
  btn(960,603,301,46,s.courier==1 and "Носильщик нанят" or "Нанять носильщика  "..fee.." ●",function()
   if s.courier==0 then mode="hire" end
  end)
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
local function world(e)
 col("ffffff") g.draw(s.page==1 and land or rooms[s.page])
 if s.page==1 then
  for i=1,66 do
   local a=s.grid[i]
   local x,y=A.pos(i)
   if a then
    if a.k==6 then
     A.crate(x,y,1,a.qty)
     if a.qty>0 then A.goods(a.item,s.n,x,y-4,1) end
    else A.machine(a.k,s.n,x,y,1,a.d,s.time,a.wet) end
    if a.k==4 and a.item>0 then
     local u=a.t/M.belt
     local d=u<.5 and a.entry or a.d
     A.goods(a.item,s.n,x+M.dx[d]*(u-.5)*76,y+M.dy[d]*(u-.5)*76,1)
    elseif a.k<=3 then
     if a.t>0 and a.t<({4,2.6,3.2})[a.k] then A.working(a,x,y,s.time) end
     box(ink,x-27,y+29,54,6,3)
     box(a.boost and "55dbff" or gold,x-26,y+30,52*a.t/({4,2.6,3.2})[a.k],4,2)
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
  for j,i in ipairs(M.racks) do
   local x,y=A.pos(i)
   local shop=s.page==3
   local qty=shop and s.shelf[j] or s.stock[j]
   A.stall(x,y,shop,j,s.n,qty,s.listed[j]==1,s.time)
   tag(x,y-93,184,e[j+4].."    "..qty.." / "..(shop and 12 or M.capacity(s)),gold)

  end
  if s.page==3 and s.bot then
   local b=s.bot
   local x=A.pos(M.racks[b.want])
   local p=math.min(1,b.age/1.6)
   local bx,by=120+(x-212)*p,565-89*p
   A.person(bx,by,p<1 and s.time*14 or 0,p<1 and 1 or 2,0,s.n,true)
   tag(bx,by+13,128,M.people[b.id].."  ·  "..b.budget.." ●",gold)
  end
 end
 local gx,gy=A.pos(66)
 box("604636",gx-34,gy-32,68,65,6)
 for a=-2,2 do box("b47548",gx-28,gy+a*11-4,56,9) end
 tag(gx,gy-16,71,"Выход",white)
 local f=field()
 if f and not mode then
  local x,y=A.pos(f)
  if s.page==1 and not s.grid[f] and tool>0 and tool<9 then
   A.machine(tool,s.n,x,y,.87,dir,s.time)
   if tool<=5 then tag(x+22,y-34,24,arrows[dir],gold) end
  end
  col(white,.75) g.setLineWidth(2) g.rectangle("line",x-36,y-36,72,72,7)
 end
 for _,i in ipairs(route) do local x,y=A.pos(i) box("fff2bd",x-3,y-3,6,6,3) end
 local t=target()
 if t then
  local x,y=A.pos(t)
  local w=(s.page>1 and t~=66) and 68 or 36
  col(gold,.85+.15*math.sin(s.time*5)) g.setLineWidth(4)
  g.rectangle("line",x-w,y-37,2*w,74,7)
  if M.plan[s.lesson] then tag(x,s.lesson>=7 and y+42 or y-77,166,s.lesson==8 and "R  ·  Повернуть" or names[M.plan[s.lesson][2]],gold) end
 end
 local x,y=A.pos(s.pos)
 if s.dest then
  for k=1,3 do
   local p=(s.time*2+k/3)%1
   col("ffdea1",.32*(1-p))
   g.circle("fill",x+math.sin(k*31)*9,y+18-p*15,2+p*4)
  end
  local u,v=A.pos(s.dest)
  x=x+(u-x)*progress y=y+(v-y)*progress
 end
 A.person(x,y+17,phase,face,s.cargo,s.n)
 if s.count>0 then tag(x+39,y-18,44,"×"..s.count,mint) end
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
 local hint="Выберите постройку   ·   R — поворот   ·   ПКМ — снос   ·   Esc — отмена"
 local i=field()
 if s.page==1 then
  if tool>0 then hint=hints[tool] end
  if i and s.grid[i] then local a=s.grid[i] hint=names[a.k].."   ·   "..hints[a.k] end
 elseif s.page==2 then hint="С грузом — положить в ящик    ·    С пустыми руками — забрать партию"
 else hint="E — выложить или открыть / закрыть продажу    ·    Shift + E — забрать товар" end
 box(ink,47,632,850,34,8)
 label(ttl>0 and msg or hint,55,639,15,ttl>0 and gold or white,834,"center")
 if s.page>1 then
  for j=1,3 do
   local x=42+(j-1)*290
   box(panel,x,681,276,105,10)
   A.goods(j,s.n,x+32,709,1)
   label(e[j+4],x+58,697,17,white,200,nil,true)
   if s.page==2 then
    for a=1,M.capacity(s)/4 do
     local q=M.crate(s,j,a)
     box(card,x+16+(a-1)*27,741,24,29,4)
     label(q,x+16+(a-1)*27,746,15,q>0 and mint or muted,24,"center",true)
    end
   else
    label(s.listed[j]==1 and "В продаже" or "Закрыто",x+162,699,14,s.listed[j]==1 and mint or muted,104,"right",true)
    label("Рынок "..math.floor(e[j+7]*s.market[j]+.5),x+14,743,15,muted,106)
    if s.lesson==0 then
     for _,v in ipairs{-1,1} do
      btn(x+(v==-1 and 126 or 225),732,38,40,v==-1 and "−" or "+",function()
       s.price[j]=math.max(1,math.min(999,s.price[j]+v*(love.keyboard.isDown("lshift","rshift") and 5 or 1)))
      end,false,20)
     end
    end
    label(s.price[j],x+164,742,17,gold,61,"center",true)
   end
  end
  return
 end
 for k=1,9 do
  local x=12+(k-1)*102
  btn(x,681,96,108,nil,function() choose(k) end,tool==k)
  if M.plan[s.lesson] and s.lesson~=8 and M.plan[s.lesson][2]==k then
   col(gold) g.setLineWidth(2) g.rectangle("line",x,681,96,108,7)
  end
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
 if s.lesson==18 then
  title="Обучение пройдено!"
  body="Вы собрали линию, повернули манипулятор и вручную доставили первый товар через склад в лавку. Тая купила стол за 24 монеты.\n\nПосле подтверждения откроется свободная игра. Можно перестраивать участок, назначать цены и нанять носильщика. Покупатели сами оплачивают выставленные товары."
  action="Понятно, продолжить"
  fn=function() M.confirm(s) end
 elseif mode=="help" then
  title="Как играть"
  body="WASD, стрелки или щелчок — идти. Щёлкните по ящику, стеллажу или прилавку, чтобы подойти и выполнить действие. Либо встаньте рядом и нажмите E. Для перехода нажмите название места наверху.\n\n1–9 — выбор. Esc — отмена. R — повернуть под курсором. Манипулятор берёт сзади и кладёт впереди. ПКМ — разбор.\n\nПробел — пауза. F11 — полный экран. В лавке Shift + E возвращает партию в руки. Смена цены с Shift идёт по 5."
  if love.filesystem.getInfo("save-v2.txt") or love.filesystem.getInfo("save.txt") then
   action="Импорт старой игры"
   fn=function() mode="legacy" end
  end
 elseif mode=="legacy" then
  title="Импорт старой игры"
  body="Заменить прогресс 0.3 сохранением 0.2 или, если его нет, 0.1? Импорт откроет свободную игру. Старый файл останется без изменений.\n\nПриёмники станут ящиками. Нижняя правая клетка освобождается под выход с возвратом стоимости. Запасы остаются на складе. Заново наполните витрины."
  action="Заменить прогресс"
  fn=function()
   local ok,old=pcall(M.restore,love.filesystem.read(love.filesystem.getInfo("save-v2.txt") and "save-v2.txt" or "save.txt"))
   if ok then s=old tool=0 stop() progress=0 else notify("Не удалось загрузить игру") end
  end
 elseif mode=="hire" then
  local fee=e[10]*12
  title="Носильщик"
  body="Раз в 4 секунды работник переносит по предмету из каждого ящика на склад и пополняет открытые прилавки со склада. Нажмите на прилавок без груза, чтобы открыть продажи.\n\nНаём до конца эпохи стоит "..fee.." монет."
  if s.cash>=fee then action="Нанять" fn=function() s.cash=s.cash-fee s.courier=1 end
  else body=body.."\n\nНе хватает "..(fee-s.cash).." мон." end
 elseif mode=="upgrade" then
  local cost=(s.level+1)*e[10]*5
  title="Развитие предприятия"
  body="Уровень "..s.level.." → "..(s.level+1).."\n\nСкорость добычи и обработки вырастет на 25% от базовой.\n\nВместимость склада для каждого товара вырастет с "..M.capacity(s).." до "..(M.capacity(s)+8).." единиц.\n\nУлучшения действуют до конца текущей эпохи."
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
  if s.cash>=cost then action="Купить за "..cost fn=function() stop() progress=0 s=M.advance(s) M.tick(s,0) tool=0 end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 end
 label(title,328,190,27,gold,640,nil,true)
 label(body,328,250,17,white,616)
 if s.lesson~=18 then btn(328,563,210,49,"Закрыть",function() mode=nil end) end
 if action then btn(628,563,320,49,action,function() mode=nil fn() save() end,true) end
end
function love.draw()
 local w,h=g.getDimensions()
 scale=math.min(w/1280,h/800) ox=(w-1280*scale)/2 oy=(h-800*scale)/2
 mx,my=(love.mouse.getX()-ox)/scale,(love.mouse.getY()-oy)/scale
 g.push() g.translate(ox,oy) g.scale(scale)
 buttons={}
 local e=M.eras[s.n]
 for j=1,3 do names[j]=e[j+1] end
 box(ink,0,0,1280,800)
 world(e) toolbar(e)
 header(e) guide(e)
 if mode or s.lesson==18 then dialog(e) end
 g.pop()
end

local M,A=require("sim"),require("art")
local g=love.graphics
local box,col=A.box,A.color
local ink,panel,card,muted,white,gold,mint="101d29","192b38","253d4c","a7bfca","fff6df","ffca65","83e6b2"
local s,land,sound
local buttons,fonts={},{}
local speed,tool,dir,mode,clock,autosave=1,0,1,nil,0,0
local mx,my,scale,ox,oy=-1,-1,1,0,0
local msg,ttl="",0
local firstSale=0
local names={"","","","Конвейер","Захват","Приёмник","Насос","Труба","Снос"}
local hints={"Добывает сырьё каждые 4 секунды.","Сырьё → полуфабрикат.","Полуфабрикат → изделие.","Передаёт предмет по стрелке.","Может перекинуть груз через пустую клетку.","Переносит груз в ящик на складе.","Подаёт воду в соседние трубы.","Ускоряет соседние цеха на 50% при подаче воды.","Возвращает стоимость здания. Груз теряется."}
local function notify(t) msg=t ttl=3 end
local function save()
 if not love.filesystem.write("save-v2.txt",M.save(s)) then notify("Ошибка записи сохранения") end
end
function love.load()
 local ok,data=pcall(M.restore,love.filesystem.read("save-v2.txt"))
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
 firstSale=math.max(0,firstSale-dt)
 ttl=ttl-dt autosave=autosave+dt
 if autosave>8 then autosave=0 save() end
 if s.lesson==1 and s.page==2 and s.stock[3]>0 then M.visit(s,2) end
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
 if s.page==1 and inside(56,160,836,456) then return 1+math.floor((mx-56)/76)+11*math.floor((my-160)/76) end
end
local function build(i,k)
 if k==0 then
  local a=s.grid[i]
  if a then M.rotate(s,i,1) else notify("Выберите постройку внизу") end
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
function love.keypressed(k,scan)
 if scan=="r" then k="r" end
 if k=="escape" then mode=nil tool=0 buttons={}
 elseif k=="f11" then love.window.setFullscreen(not love.window.getFullscreen())
 elseif not mode then
  if k=="space" then pause()
  elseif k=="r" and s.page==1 then
   local delta=love.keyboard.isDown("lshift","rshift") and -1 or 1
   mx,my=(love.mouse.getX()-ox)/scale,(love.mouse.getY()-oy)/scale
   local i=field()
   if i and s.grid[i] then
    if not M.rotate(s,i,delta) then notify("У этой постройки нет направления") end
   else dir=(dir-1+delta)%4+1 end
  elseif tonumber(k) then tool=tonumber(k)
  elseif k=="f1" then mode="help" end
 end
end
local arrows={"→","↓","←","↑"}
local plan={1,4,2,4,3,4,6}
local instructions={
 "Лесоруб добывает бревно каждые 4 секунды. Выберите его внизу и щёлкните по золотой клетке.",
 "Конвейер несёт бревно по стрелке. Поставьте его справа от лесоруба, выходом вправо.",
 "Лесопилка принимает бревно с ленты и распиливает его на доску. Поставьте её у выхода.",
 "Продлите линию вправо. Эта лента доставит доску к следующему станку.",
 "Столяр превращает доску в стол. Любой станок отдаёт товар соседу со стороны стрелки.",
 "Протяните последнюю ленту от столяра к месту приёмки.",
 "Поставьте приёмник в конце ленты. Он отправляет любой поступивший товар в ящики на складе."
}
local function target()
 if s.lesson~=1 or s.stock[3]>0 then return end
 for j,k in ipairs(plan) do
  local a=s.grid[24+j]
  if not a or a.k~=k or (k~=6 and a.d~=1) then return j,a end
 end
end
local function visit(page)
 M.visit(s,page) tool=0 ttl=0 buttons={}
end
local function guide(e)
 box(panel,942,76,338,724)
 local title,body,go,dest
 local step,a=target()
 if s.lesson==1 and s.stock[3]==0 then
  if step then
   title=names[plan[step]]
   body=instructions[step]
   if a then
    body=a.k==plan[step] and "Наведите мышь на выделенную постройку. Нажимайте R, пока выход не будет направлен вправо." or "Здесь нужна другая постройка. Щёлкните по клетке правой кнопкой, чтобы вернуть монеты."
   elseif s.cash<M.cost[plan[step]] then
    body="Не хватает монет. Уберите лишнюю постройку правой кнопкой мыши. Её стоимость вернётся в кассу."
   end
  else
   title="Линия собрана"
   body="Дождитесь первого стола. Золотая полоса показывает ход обработки. Когда стол попадёт в приёмник, он появится на складе."
  end
  if s.page~=1 then go="К производству" dest=1 end
 elseif s.lesson==1 then
  title="Стол на складе"
  body="Приёмник отправил готовый стол в ящик. Откройте склад, чтобы проверить запасы."
  go="Открыть склад" dest=2
 elseif s.lesson==2 then
  title="Хранение"
  body="В каждом ящике четыре места. Зелёные деления показывают заполнение. Посмотрите на ряд «Стол». Товар останется здесь до продажи."
  go="Перейти в лавку" dest=3
 elseif s.lesson==3 then
  title="Первая витрина"
  body="Выберите «Выставить» под столом. Первый покупатель придёт сразу. Для знакомства начнём с рыночной цены."
  if s.page~=3 then go="Перейти в лавку" dest=3 end
 elseif s.lesson==4 then
  title="Первая сделка"
  body="Тая хочет купить один стол. Нажмите «Продать», чтобы получить деньги. Дальше продавец сам обслужит посетителей по вашим ценам."
  if s.page~=3 then go="Перейти в лавку" dest=3 end
 else
  title=({"Участок","Запасы","Торговля"})[s.page]
  body=({
   "Направьте выход добытчика или станка в приёмник. Так можно отправить на склад сырьё, детали или изделия.",
   "Заполненные ящики остановят подачу этого товара. Освободите место продажами или улучшите склад.",
   "На витрине остаются выбранные виды товаров. Продавец берёт их со склада при покупке. Снимите товар, чтобы прекратить продажи."
  })[s.page]
 end
 if firstSale>0 then
  title="Первая продажа!"
  body="Вы заработали 24 монеты. Обучение завершено. Попробуйте построить вторую линию для продажи досок или брёвен."
 end
 label(s.lesson>0 and "ОБУЧЕНИЕ   /   "..(step and "ЛИНИЯ  "..step.." ИЗ 7" or "ПЕРВАЯ ПРОДАЖА") or "ПРЕДПРИЯТИЕ",964,105,13,mint,305,nil,true)
 label(title,964,139,23,gold,303,nil,true)
 label(body,964,188,17,white,290)
 if go then btn(963,367,296,48,go,function() visit(dest) end,true) end
 if s.lesson>0 then
  btn(963,430,296,42,"Пропустить обучение",function() M.skip(s) end)
 else
  label("Продано за эпоху   "..s.sales,964,390,17,mint,293,nil,true)
 end
 box(card,962,496,298,2)
 local tip=({"R над зданием — поворот.\nShift + R — в обратную сторону.\nПКМ — разобрать и вернуть деньги.","Один ряд для каждого товара.\nУлучшение даёт ещё два ящика на каждый вид.","Кнопки − и + меняют цену.\nС Shift шаг равен 5 монетам.\nПокупатели учитывают рынок."})[s.page]
 label(speed==0 and "Игра на паузе. Нажмите пробел." or tip,964,520,15,muted,292)
 label(e[5].." → "..e[6].." → "..e[7],964,616,14,white,293,nil,true)
 local cost=(s.level+1)*e[10]*5
 btn(958,667,306,45,s.level==3 and "Цеха улучшены полностью" or "Цеха и склад  ↑   "..cost.." ●",function()
  if s.level<3 then mode="upgrade" end
 end)
 btn(958,726,306,54,s.n==6 and "Космическая программа" or "Лицензия   ·   "..M.license(s).." ●",function() mode="era" end,s.lesson==0,16)
end
local function warehouse(e)
 label("Склад",50,160,31,white,380,nil,true)
 label("4 места в каждом ящике",475,171,17,muted,415,"right")
 for j=1,3 do
  local y=224+(j-1)*175
  box(panel,46,y,850,155,12)
  A.goods(j,s.n,90,y+58,1.55)
  label(e[j+4],127,y+41,19,white,140,nil,true)
  label(s.stock[j].." / "..M.capacity(s).." шт.",128,y+75,16,s.stock[j]==M.capacity(s) and gold or mint)
  box("563b31",247,y+112,625,13,4)
  box("d49a5a",247,y+109,625,6,2)
  for i=1,M.capacity(s)/4 do
   local q=M.crate(s,j,i)
   local x=289+(i-1)*68
   A.crate(x,y+82,.94,q)
   if q>0 then A.goods(j,s.n,x,y+78,1)
   else col(panel,.66) g.rectangle("fill",x-32,y+50,64,60,4)
    label("0 / 4",x-30,y+24,14,muted,60,"center") end
   if q>0 then label(q.." / 4",x-32,y+24,15,mint,64,"center",true) end
  end
 end
end
local function shop(e)
 label("Моя лавка",48,158,30,white,500,nil,true)
 label("Цены в монетах за штуку",489,170,16,muted,405,"right")
 for j=1,3 do
  local x=47+(j-1)*288
  local on=s.listed[j]==1
  box(panel,x,220,270,320,12)
  box("553a31",x+14,238,242,97,8)
  for i=0,10 do
   box(i%2==0 and "de674a" or "ffe5b2",x+14+i*22,232,22,26,5)
  end
  box("e3a35f",x+12,322,246,9,4)
  if on then A.goods(j,s.n,x+135,290,2.1)
  else label("Пустая полка",x,280,16,"eccbaa",270,"center") end
  A.goods(j,s.n,x+35,362,1)
  label(e[4+j],x+59,349,19,white,140,nil,true)
  label(s.stock[j].." шт.",x+174,350,16,mint,76,"right")
  label("Рынок  "..math.floor(e[j+7]*s.market[j]+.5),x+19,408,15,muted,120)
  for _,v in ipairs{-1,1} do
   btn(x+(v<0 and 122 or 214),398,38,40,v<0 and "−" or "+",function()
    if s.lesson==0 then s.price[j]=math.max(1,math.min(999,s.price[j]+v*(love.keyboard.isDown("lshift","rshift") and 5 or 1))) end
   end,false,20)
  end
  label(s.price[j],x+160,407,17,gold,54,"center",true)
  local ready=s.stock[j]>0 and (s.lesson==0 or (s.lesson==3 and j==3))
  btn(x+16,464,238,53,on and (s.lesson==4 and "На витрине" or "Снять с витрины") or (s.stock[j]>0 and "Выставить" or "Нет на складе"),function() M.list(s,j) end,ready and not on)
 end
 box(panel,47,565,480,196,12)
 local b=s.bot
 if b then
  A.face(b.id,106,629)
  label(M.people[b.id].." · "..M.roles[b.r],158,594,20,white,350,nil,true)
  label(e[b.want+4].." ×"..b.qty.."   ·   Бюджет "..b.budget,158,634,17,gold,353)
  if s.lesson==4 then
   btn(69,686,435,52,"Продать за "..s.price[3].." ●",function() if M.sellFirst(s) then firstSale=7 save() end end,true,19)
  else
   label("Выбирает товар…",71,684,15,muted)
   box(ink,71,721,430,6) box(mint,71,721,430*(1-b.age/5),6)
  end
 else
  A.machine(6,s.n,104,653,1.15,1,0)
  label(s.sales>0 and "Продано за эпоху  "..s.sales or "Выставьте первый товар",164,634,18,white,350,nil,true)
  label("Товар поступает со склада",164,672,15,muted,330)
 end
 box(panel,544,565,349,196,12)
 label("История визитов",565,586,18,white,305,nil,true)
 if #s.log==0 then label("Пока нет записей",565,629,16,muted) end
 for i,v in ipairs(s.log) do label(v[1],565,600+i*29,16,v[2] and mint or muted,312) end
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
   if not a and tool>0 and tool<9 then
    A.machine(tool,s.n,x,y,.88,dir,s.time)
    if tool<=5 then
     box(ink,x+12,y-35,24,21,4)
     label(arrows[dir],x+12,y-37,18,gold,24,"center",true)
    end
   end
   col(tool==9 and "ff8d70" or white) g.setLineWidth(3) g.rectangle("line",x-36,y-36,72,72,6)
  end
 end
 local step=target()
 if step then
  local x,y=A.pos(24+step)
  col(gold) g.setLineWidth(4) g.rectangle("line",x-36,y-36,72,72,6)
  box(ink,x-68,y-83,136,36,7)
  label(names[plan[step]].." →",x-68,y-75,15,gold,136,"center",true)
  col(gold) g.polygon("fill",x-8,y-47,x+8,y-47,x,y-38)
 end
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
  btn(52+(i-1)*282,92,276,43,title,function() visit(i) end,s.page==i,17)
 end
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
  if plan[target()] == k then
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
 if mode=="help" then
  title="Как играть"
  body="Поставьте добытчик на свободной клетке. Направьте его в приёмник напрямую или соедините со станками конвейерами. Захват переносит груз через одну пустую клетку. Насос и трубы ускоряют соседние цеха.\n\nR — вращение под курсором. Shift + R — обратно. ПКМ — снос. Esc — отмена. Пробел — пауза. F11 — полный экран.\n\nПроверьте ящики на складе. В лавке выберите ассортимент и цены. После первой учебной сделки продажи автоматические."
  if love.filesystem.getInfo("save.txt") then
   action="Загрузить игру 0.1"
   fn=function() mode="legacy" end
  end
 elseif mode=="legacy" then
  title="Импорт из версии 0.1"
  body="Текущий прогресс версии 0.2 будет заменён. Старое сохранение останется в отдельном файле. Лавки на участке станут приёмниками. Выставьте товары заново в лавке."
  action="Заменить прогресс"
  fn=function()
   local ok,old=pcall(M.restore,love.filesystem.read("save.txt"))
   if ok then s=old s.bot=nil tool=0 else notify("Не удалось загрузить игру") end
  end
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
  if s.cash>=cost then action="Купить за "..cost fn=function() s=M.advance(s) M.tick(s,0) tool=0 end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 end
 label(title,328,190,27,gold,640,nil,true)
 label(body,328,250,17,white,616)
 btn(328,563,210,49,"Закрыть",function() mode=nil end)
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
 if s.page==1 then map() toolbar(e)
 elseif s.page==2 then warehouse(e)
 else shop(e) end
 header(e) guide(e)
 if mode then dialog(e) end
 g.pop()
end

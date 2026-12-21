local M,A=require("sim"),require("art")
local g=love.graphics
local box,col=A.box,A.color
local ink,panel,card,muted,white,gold,mint="101d29","192b38","253d4c","a7bfca","fff6df","ffca65","83e6b2"
local s,land,sound
local compatible=not love.audio or love.filesystem.getInfo("compatibility.flag")~=nil
local audioTest=compatible and love.filesystem.getInfo("sound-test.flag")~=nil
local profile=audioTest and "safe-sound" or compatible and "safe" or "normal"
local metrics={seconds=0,frames=0,peak=0,slow=0,visits=0,sounds=0,active=false}
local function writeReport()
 if metrics.frames==0 then return end
 local _,_,flags=love.window.getMode()
 local report=("0.8.3 mode=%s shop_seconds=%.1f visits=%d sounds_started=%d frames=%d peak_ms=%.1f frames_over_50ms=%d vsync=%s refresh_hz=%s"):format(
  profile,metrics.seconds,metrics.visits,metrics.sounds,metrics.frames,1000*metrics.peak,
  metrics.slow,tostring(flags.vsync),tostring(flags.refreshrate))
 love.filesystem.write("shop-"..profile..".txt",report)
end
local normalError=love.errorhandler
local function logError(reason)
 local where=s and ("page=%s step=%s day=%s visitor=%s"):format(s.page,s.lesson,s.day,s.bot and s.bot.id or "-") or "loading"
 love.filesystem.write("crash.txt",os.date("%Y-%m-%d %H:%M:%S").." 0.8.3 mode="..profile.." "..where.."\n"..debug.traceback(tostring(reason),2))
end
function love.errorhandler(reason)
 pcall(logError,reason)
 pcall(writeReport)
 return normalError(reason)
end
local buttons,fonts={},{}
local tool,dir,mode,clock,autosave=0,1,nil,0,0
local mx,my,scale,ox,oy=-1,-1,1,0,0
local sy,extraX,extraY,dx,dy=1,0,0,0,0
local stretch=false
local relocate
local msg,ttl="",0
local reportPage,review=1,false
local focusWorkshop,pending
local rooms,scenery={},{}
local names={"","","","Конвейер","Манипулятор","Ящик",nil,nil,"Снос"}
local hints={"Добывает сырьё каждые 4 секунды.","Сырьё → полуфабрикат.","Полуфабрикат → изделие.","До 3 предметов на клетку. E снимает груз.","Берёт со станка, ленты или из ящика позади и кладёт впереди.","Заберите партию вручную. Вмещает 20 предметов.",nil,nil,"Возвращает стоимость здания. Груз теряется."}
local function notify(t) msg=t ttl=3 end
-- Only immutable snapshots cross the thread boundary. A single writer
-- keeps sales and autosaves ordered. Flush before synchronous checkpoints.
local writer,inbox,errors
local function startWriter()
 inbox,errors=love.thread.newChannel(),love.thread.newChannel()
 writer=love.thread.newThread([[
  local fs=require("love.filesystem")
  local queue,failed=...
  while true do
   local data=queue:demand()
   if data==false then return end
   if not fs.write("save-v8.txt",data) or not fs.write("save-recovery-v8.txt",data) then failed:push(true) end
  end
 ]])
 writer:start(inbox,errors)
end
local function flushWriter()
 if writer then
  inbox:push(false)
  writer:wait()
  writer=nil
 end
end
function love.threaderror(thread,reason)
 if thread~=writer then error(reason) end
 writer=nil
 pcall(logError,reason)
 notify("Фоновая запись недоступна. Сохраняем напрямую")
end
local function save(sync)
 if not s then return end
 local data=M.save(s)
 if not sync and writer then
  inbox:clear() -- A newer complete snapshot supersedes pending writes.
  inbox:push(data)
  return
 end
 flushWriter()
 if not love.filesystem.write("save-v8.txt",data) or not love.filesystem.write("save-recovery-v8.txt",data) then notify("Ошибка записи сохранения") end
end
local function fontFor(size,bold)
 local id=size+(bold and 100 or 0)
 if not fonts[id] then fonts[id]=g.newFont(bold and "DejaVuSans-Bold.ttf" or "DejaVuSans.ttf",size) end
 return fonts[id]
end
local function rebuild()
 if not compatible then A.prepareShop() end
 -- Prime Cyrillic glyphs before the first visit, including trade history.
 local chars="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя 0123456789×●★…·+−/.,—↑✓EFTQMRSWAD"
 for _,size in ipairs{13,14,15,16,17,18,20,21,22,23} do
  g.newText(fontFor(size,true),chars):release()
 end
 for _,size in ipairs{13,14,15,16} do
  g.newText(fontFor(size,false),chars):release()
 end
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
local function loadProgress()
 local fs=love.filesystem
 local primary="save-v8.txt"
 local invalid=false
 for _,name in ipairs{primary,"save-recovery-v8.txt","save-v7.txt","save-recovery.txt","save-v6.txt"} do
  if fs.getInfo(name) then
   local raw=assert(fs.read(name))
   local ok,state=pcall(M.restore,raw)
   if ok then
    if name==primary and not fs.getInfo("save-recovery-v8.txt") then fs.write("save-recovery-v8.txt",raw) end
    if invalid or name=="save-recovery-v8.txt" then notify("Загружена резервная копия") end
    return state
   end
   -- Preserve damaged data even when no other checkpoint exists.
   local path=name..".damaged-"..os.time()
   assert(fs.write(path,raw),"Не удалось сохранить повреждённый файл")
   invalid=true
  end
 end
 if invalid then notify("Сохранение повреждено. Исходный файл скопирован") end
 return M.start(1)
end
local function setupAudio()
 local wave=love.sound.newSoundData(8000,22050,16,1)
 for i=0,7999 do wave:setSample(i,.12*math.sin(i*(i<2400 and .19 or .28))*math.exp(-i/3400)) end
 sound=love.audio.newSource(wave,"static")
end
local function chime()
 if not sound or love.audio.getVolume()==0 then return end
 local ok,started=pcall(function() sound:stop() return sound:play() end)
 if not ok then sound=nil end
 return ok and started
end
function love.load()
 if not compatible then loadSettings() end
 s=loadProgress()
 if not compatible then
  local ok=pcall(startWriter)
  if not ok then writer=nil end
 end
 rebuild()
 if audioTest and love.audio then love.audio.setVolume(.7) end
 if love.audio then pcall(setupAudio) end
 if audioTest and not sound then notify("Звук не запустился. Проверка недоступна") end
 if not love.filesystem.getInfo("settings.txt") and (g.getWidth()>love.window.getDesktopDimensions() or g.getHeight()>select(2,love.window.getDesktopDimensions())-64) then love.window.maximize() end
 M.tick(s,0)
end
function love.quit() save(true) pcall(writeReport) end
local function openSettings()
 mode="settings" selected,style,sync=res,win,vsync status="" buttons={}
end
function love.focus(f)
 if not f and s then
  save()
  if not mode and s.lesson~=15 and s.bankrupt==0 then openSettings() end
 end
end
local function label(t,x,y,size,c,w,align,bold)
 g.setFont(fontFor(size,bold)) col(c or white)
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
 if compatible then return end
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
 row(406,"Громкость",not sound and "Отключена" or volume.." %",function(d)
  if not sound then return end
  volume=math.max(0,math.min(100,volume+d*10))
  love.audio.setVolume(volume/100) persist() chime()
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
 if s.lesson==10 or s.lesson==11 then return M.tutorialBox end
 if s.lesson==12 then return 66 end
 if s.lesson==14 then return s.spot end
 if s.lesson==13 then return M.racks[1] end
end
local function visit(p)
 if p==2 and s.slots[2]==0 and s.lesson==0 then mode="warehouse" buttons={} return end
 if M.visit(s,p) then
  tool=0 relocate=nil ttl=0 mode=nil buttons={} save()
 else notify("Подойдите к выходу справа внизу") end
end
local function nearby()
 if s.page==1 and s.lesson==0 then
  local i=field()
  if i and M.station(s,i) and M.distance(s,i)<=1.46 then return i,M.distance(s,i) end
 end
 local id,dist=nil,1.46
 for i=1,66 do
  if M.station(s,i) and M.distance(s,i)<=dist then id=i dist=M.distance(s,i) end
 end
 return id,dist
end
local function useNear(take)
 local i,d=nearby()
 local buyer=s.page==3 and M.offer(s) and M.distance(s,s.spot) or 99
 if buyer<=1.34 and (s.lesson==14 or (not take and s.bag[s.active].qty==0) or not i) and M.serve(s) then
  save() notify("Продано!") return
 end
 if M.distance(s,66)<=1.18 and (not i or M.distance(s,66)<d) then
  if s.lesson==12 then visit(3)
  elseif s.lesson==0 then mode="exit" buttons={}
  else notify("Сначала выполните текущий шаг") end
  return
 end
 local ok,reason
 if i then ok,reason=M.use(s,i,take) end
 local held=s.bag[s.active]
 if reason=="full" then notify("Нет места для этого товара   ·   Tab — сумка")
 elseif ok then
  notify(held.qty>0 and "Сумка  ·  "..M.name(s,held.item).." ×"..held.qty or "Готово")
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
-- Optional frame time indicator uses real frame intervals, including present.
local timing
function love.update(dt)
 if timing then
  timing.age=timing.age+dt
  if dt>timing.peak or timing.age>=10 then
   timing.age=0 timing.peak=dt
  end
 end
 ttl=ttl-dt autosave=autosave+dt
 if errors and errors:pop() then notify("Ошибка записи сохранения") end
 if autosave>8 then autosave=0 save() end
 local active=s.page==3 and not mode and s.bankrupt==0 and s.lesson~=15
 if active and metrics.active then
  metrics.seconds=metrics.seconds+dt
  metrics.frames=metrics.frames+1
  metrics.peak=math.max(metrics.peak,dt)
  if dt>.05 then metrics.slow=metrics.slow+1 end
 end
 metrics.active=active
 if mode or s.bankrupt==1 or s.lesson==15 then return end
 local before=s.bot
 local oldDay=s.day
 motion(math.min(dt,.08))
 -- Keep the fractional remainder and any delayed frames. Limit work per
 -- render without discarding time on a slow frame.
 clock=clock+dt
 for i=1,math.min(40,math.floor((clock+1e-9)/.025)) do
  M.tick(s,.025) clock=math.max(0,clock-.025)
  if s.day~=oldDay then break end
 end
 if oldDay~=s.day then
  reportPage=1 review=false mode="daily" buttons={} ttl=0
  save()
 end
 if active and s.bot and before~=s.bot then metrics.visits=metrics.visits+1 end
 if s.chime then
  s.chime=false
  if chime() and s.page==3 then metrics.sounds=metrics.sounds+1 end
 end
end
local function choose(k)
 if k==7 or k==8 then return end
 local p=M.plan[s.lesson]
 if s.lesson~=0 and (not p or p[2]~=k or s.lesson==8) then notify("Выберите подсвеченный инструмент") return end
 relocate=nil
 tool=tool==k and 0 or k
 if p then dir=p[3] or 1 end

end
local function openCatalog(i)
 local a=s.page==1 and i and s.grid[i]
 focusWorkshop=a and a.k==3 and i or M.workshops(s)[1]
 mode="catalog" buttons={}
end
function love.mousepressed(x,y,b)
 mx,my=(x-ox)/scale,(y-oy)/sy
 if b==1 then
  for _,v in ipairs(buttons) do if inside(v[1],v[2],v[3],v[4]) then v[5]() return end end
 end
 if mode or s.lesson==15 or s.bankrupt==1 then return end
 if b==2 and tool~=0 then tool=0 relocate=nil ttl=0 return end
 local i=field()
 if not i then return end
 if s.page==1 and s.lesson==0 and b==1 and tool==0 and s.grid[i] and s.grid[i].k==3 then
  openCatalog(i) return
 end
 if s.page==1 and ((b==1 and tool~=0) or b==2) then
  if relocate then
   if M.moveBuilding(s,relocate,i,dir) then
    tool=0 relocate=nil notify("Постройка перемещена")
   else notify("Нужна свободная клетка вдали от выхода и героя") end
   return
  end
  if s.pos==i then notify("Сначала отойдите с клетки строительства") return end
  if M.place(s,i,b==2 and 9 or tool,dir) then
   if s.lesson>0 then tool=0 dir=1 end
   ttl=0
  else notify(s.lesson>0 and "Ставьте по подсказке на золотую клетку" or "Освободите ящик или ленту и проверьте клетку и баланс") end
 end
end
local function turnPreview(delta)
 if s.lesson==0 and tool>=1 and tool<=5 then
  dir=(dir-1+delta)%4+1 ttl=0
  return true
 end
end
function love.wheelmoved(_,y)
 if y~=0 and s.page==1 and not mode and s.bankrupt==0 then turnPreview(y>0 and 1 or -1) end
end
function love.keypressed(k,scan)
 if k=="f8" then
  if timing then timing=nil else timing={age=0,peak=0} end
  return
 end
 if s.lesson==15 or s.bankrupt==1 then return end
 if scan=="r" or scan=="e" or scan=="q" or scan=="m" then k=scan end
 if k=="tab" and (not mode or mode=="bag") then
  if mode then mode=nil else mode="bag" end
  buttons={} return
 elseif mode=="bag" and tonumber(k) then
  if M.selectSlot(s,tonumber(k)) then mode=nil buttons={} end
  return
 elseif k=="escape" then
  if mode then mode=nil
  else openSettings() end
  tool=0 relocate=nil buttons={}
 elseif k=="f11" then display(res,win==3 and 1 or 3,vsync,true)
 elseif mode=="exit" and tonumber(k) then visit(tonumber(k))
 elseif not mode then
  if k=="q" then tool=0 relocate=nil
  elseif k=="m" and s.lesson==0 and s.page==1 then
   cursor()
   local i=field()
   local a=s.grid[i]
   if a and a.k<=5 then
    relocate=i tool=a.k dir=a.d notify("ЛКМ — поставить   ·   R — повернуть   ·   Q — отменить")
   else notify("Наведите курсор на станок, ленту или манипулятор") end
  elseif k=="e" then cursor() useNear(love.keyboard.isDown("lshift","rshift"))
  elseif k=="r" and s.page==1 then
   local delta=love.keyboard.isDown("lshift","rshift") and -1 or 1
   cursor()
   local i=field()
   if turnPreview(delta) or tool~=0 then return
   elseif i and s.grid[i] then
    if not M.rotate(s,i,delta) then notify("Сейчас этот объект не вращается") end
   end
  elseif tonumber(k) and s.page==1 then choose(tonumber(k))
  elseif k=="f2" and s.lesson==0 then mode="market"
  elseif k=="f3" and s.lesson==0 then
   cursor()
   openCatalog(field())
  elseif k=="f4" and s.lesson==0 then mode="bank"
  elseif k=="f1" then mode="help" end
 end
end
local steps={
 {"Добыча","Выберите «Лесоруб» и поставьте его на крайнюю левую клетку в золотой рамке. Учебная линия бесплатна."},
 {"Первая лента","Выберите конвейер и поставьте справа от лесоруба. Стрелки показывают, куда поедет груз."},
 {"Распил","Поставьте лесопилку у конца ленты. Она превратит бревно в доску."},
 {"Доставка досок","Поставьте вторую ленту. Проследите за доской до следующего станка."},
 {"Сборка","Поставьте столяра. Он принимает доски и собирает из них столы."},
 {"Выходная лента","Добавьте конвейер справа от столяра. Здесь манипулятор будет снимать готовые столы."},
 {"Захват с ленты","Поставьте манипулятор справа от последней ленты. На следующем шаге направим его к ящику."},
 {"Поверните захват","Наведите курсор на манипулятор и нажмите R, чтобы направить его вправо. После обучения R и колесо мыши поворачивают постройку и до установки."},
 {"Ящик для выдачи","Поставьте ящик справа от манипулятора. Он вмещает 20 предметов одного вида."},
 {"Следите за грузом","Дождитесь, пока манипулятор переложит первый стол с ленты в ящик."},
 {"Заберите стол","Подойдите к ящику с помощью WASD или стрелок. Нажмите E, чтобы взять до 5 предметов. Tab открывает сумку."},
 {"Путь в лавку","Идите к выходу внизу справа и нажмите E. Несите стол прямо в лавку. Склад можно купить позже."},
 {"Откройте продажу","Подойдите к стеклянной витрине и нажмите E. Столы появятся за стеклом по цене 24 монеты."},
 {"Продайте стол","Дождитесь монетки над Таей. Подойдите к покупательнице и нажмите E, чтобы принять оплату."}
}
local function guide(e)
 local held=s.bag[s.active]
 box(panel,942,76,338,724)
 local step=steps[s.lesson]
 if step then
  label("ОБУЧЕНИЕ     "..s.lesson.." / 14",966,102,15,mint,288,nil,true)
  for i=1,14 do box(i<s.lesson and mint or i==s.lesson and gold or card,946+i*21,134,16,5,2) end
  label(step[1],965,163,21,gold,300,nil,true)
  label(step[2],965,212,17,white,289)
  if s.lesson==8 then
   btn(965,378,290,45,"Повернуть вправо  →",function() M.rotate(s,M.tutorialArm,1-s.grid[M.tutorialArm].d) end,true)
  elseif s.lesson==14 then
   label(M.offer(s) and "●   Покупатель готов  ·  24" or "Тая выбирает товар…",965,378,16,gold,290,nil,true)
  end
  box(ink,961,447,300,61,10)
  label("СУМКА    ·    TAB",977,457,12,muted,240,nil,true)
  label(held.qty>0 and M.name(s,held.item).." ×"..held.qty or "Пусто",977,477,16,white,222,nil,true)
  if held.qty>0 then A.goods(held.item,s.n,1220,478,1.3) end
  label("WASD / стрелки — идти\nE — действие рядом с объектом",966,537,15,muted,291)
  label("МАРШРУТ ГРУЗА",966,635,13,muted,277,nil,true)
  label("Цех   →   Лавка",966,663,19,gold,277,nil,true)
  label("Склад откроется после покупки",966,704,15,muted,284)
  return
 end
 label(({"Производство","Склад","Лавка"})[s.page],963,100,22,white,294,nil,true)
 btn(960,145,302,61,nil,function() mode="bag" buttons={} end)
 A.bag(991,175,.87)
 label("TAB    СУМКА   ·   "..s.active.." / "..#s.bag,1022,153,13,muted,206,nil,true)
 label(held.qty>0 and M.name(s,held.item).."  "..held.qty.." / 5" or "Пустая ячейка",1022,175,15,white,206,nil,true)
 if held.qty>0 then A.goods(held.item,s.n,1232,175,1.1) end
 if s.page==3 then
  local b=s.bot
  if b then
   A.face(b.id,994,248)
   label(M.people[b.id].." · "..M.roles[b.r],1032,218,15,white,228,nil,true)
   label(M.name(s,b.want).." ×"..b.qty.."   ·   "..b.budget.." ●",1032,245,15,gold,225)
   local slot,q,item=M.offer(s)
   label(slot and ("Продажа ×"..q.."   +"..M.net(s,item,q).." ●") or M.reason(s) or "Выбирает товар…",964,290,16,slot and mint or muted,300,nil,true)
  else
   label("Следующий покупатель",965,233,16,muted,295)
   label("через "..math.ceil(s.wait).." с",965,264,21,gold,291,nil,true)
  end
  label("ПОСЛЕДНИЕ ВИЗИТЫ",965,346,13,muted,290,nil,true)
  if #s.log==0 then label("Пока нет записей",965,382,15,muted,292) end
  for i,v in ipairs(s.log) do if i<=3 then label(v[1],965,351+i*29,14,v[2] and mint or muted,296) end end
 elseif s.page==1 and #M.workshops(s)>0 then
  local list=M.workshops(s)
  label("СТАНКИ    ·    "..#list,965,224,13,muted,160,nil,true)
  label("Сменить рецепт",1100,224,13,mint,155,"right")
  for row=1,math.min(3,#list) do
   local i=list[row]
   local c=s.grid[i]
   local y=253+50*(row-1)
   btn(960,y,301,43,nil,function() openCatalog(i) end)
   A.goods(c.recipe,s.n,985,y+21,.92)
   label("№"..i,1011,y+12,14,muted,55,nil,true)
   label(M.name(s,c.recipe),1066,y+11,15,white,150,nil,true)
   label("›",1226,y+6,21,gold,22,"center",true)
  end
  label(#list>3 and "Все станки доступны в F3" or "ЛКМ по станку — его рецепт",965,413,15,muted,298)
 else
  label("ТОВАР",965,228,13,muted,124,nil,true)
  label(s.slots[2]>0 and "СКЛАД / ЛАВКА" or "ЛАВКА",1108,228,13,muted,145,"right",true)
  for row=1,3 do
   local j=row==3 and s.recipe or row
   A.goods(j,s.n,985,235+row*44,1)
   label(M.name(s,j),1014,225+row*44,16,white,144)
   local stock=s.slots[2]>0 and M.total(s,2,j).."  /  " or ""
   label(stock..M.total(s,3,j),1153,225+row*44,16,mint,100,"right",true)
  end
  label(s.page==1 and "R — повернуть   ·   M — перенести" or "E — взять или положить товар",966,414,15,muted,300)
 end
 box(card,962,464,298,2)
 if s.courier==1 then label(M.porterStatus(s),965,485,14,mint,294,nil,true)
 else label("ПРЕДПРИЯТИЕ",965,490,13,muted,290,nil,true) end
 btn(960,521,145,40,"F3  Рецепты",function() openCatalog() end,false,14)
 btn(1114,521,147,40,"F4  Банк",function() mode="bank" end,false,14)
 if s.courier==1 then btn(960,571,145,40,"Носильщик "..(s.loadLimit==1 and "↑" or "×5"),function() mode="train" end,false,14)
 else btn(960,571,145,40,"Носильщик",function() mode=s.slots[2]==0 and "warehouse" or "hire" end,false,14) end
 if s.seller==1 then label("✓ Продавец",1114,582,14,mint,147,"center",true)
 else btn(1114,571,147,40,"Продавец",function() mode="seller" end,false,14) end
 if s.level==3 then label("Цеха улучшены",960,634,15,mint,301,"center")
 else btn(960,621,301,41,"Улучшение   ·   "..M.upgradeCost(s).." ●",function() mode="upgrade" end) end
 btn(960,672,301,43,s.n==6 and "Космическая программа" or "Следующая эпоха   ·   "..M.license(s).." ●",function() mode="era" end,true)
 label("Esc   ·   Пауза и настройки",961,749,14,muted,300,"center")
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
 local held=s.bag[s.active]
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
     label(a.qty>M.boxSize and ("×"..a.qty) or a.qty.."/"..M.boxSize,cx-32,cy+2,12,mint,64,"center",true)
    else A.machine(a.k,s.n,x,y,1,a.d,s.time,a.recipe) end
    if a.k==3 and s.lesson==0 then tag(x-21,y-36,37,"№"..i,mint) end
    if a.k<=3 then
     if a.t>0 and a.t<({4,2.6,3.2})[a.k] then A.working(a,x,y,s.time) end
     box(ink,x-27,y+29,54,6,3)
     box(gold,x-26,y+30,52*a.t/({4,2.6,3.2})[a.k],4,2)
     tag(x+23,y-36,24,arrows[a.d])
    end
   end
  end
  -- Paint cargo after the entire track, including items crossing tile edges.
  for i,a in pairs(s.grid) do
   if a.loads then
    local x,y=A.pos(i)
    for _,load in ipairs(a.loads) do
     local prev=load.prev or load.t
     local u=(prev+(load.t-prev)*math.min(1,clock/.025))/M.belt
     local d=u<.5 and load.entry or a.d
     A.goods(load.item,s.n,x+M.dx[d]*(u-.5)*76,y+M.dy[d]*(u-.5)*76,.68)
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
   A.stall(x,y,shop,item,s.n,qty,s.listed[j]==1,j)
   local name=item>0 and M.name(s,item) or "Пусто"
   if not (shop and s.y<1.82 and math.abs(94+s.x*76-x)<148) then
    tag(x,y-93,208,name.."   "..qty.." / "..(shop and 12 or M.capacity(s)),gold)
   end
  end
  if s.page==3 and s.seller==1 then
   A.person(789,459+math.sin((s.time+clock)*3)*1.4,0,s.bot and 3 or 2,0,s.n,"seller")
   tag(789,469,110,"Продавец",mint)
  end
  if s.page==3 and s.bot then
   local b=s.bot
   local x,y=A.pos(s.spot)
   local p=math.min(1,(b.age+clock)/1.6)
   local bx,by=115+(x-115)*p,561+(y+19-561)*p
   A.person(bx,by,p<1 and (s.time+clock)*14 or 0,p<1 and 1 or 2,0,s.n,true)
   tag(bx,by+13,126,M.people[b.id].."  ·  "..b.budget.." ●",gold)

  end
 end
 if s.courier==1 then A.porter(s,M) end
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
  elseif t~=s.spot then A.corners(x,y,36,36,s.time) end
  if M.plan[s.lesson] then tag(math.max(140,x),s.lesson>=7 and y+42 or y-77,166,s.lesson==8 and "R  ·  Повернуть" or names[M.plan[s.lesson][2]],gold) end
 end
 local x,y=94+s.x*76,198+s.y*76
 if moving then
  for k=1,3 do
   local p=(s.time*2+k/3)%1
   col("ffdea1",.32*(1-p))
   g.circle("fill",x+math.sin(k*31)*9,y+18-p*15,2+p*4)
  end
 end
 A.person(x,y+17,phase,face,held.item,s.n)
 if held.qty>0 then tag(x+39,y-18,44,"×"..held.qty,mint) end
 if s.page==3 and s.bot and s.bot.age>=1.6 then
  local bx,by=A.pos(s.spot)
  if M.offer(s) then A.coin(bx,by-72,s.time+clock)
  else
   local cx=bx-69
   if math.abs(y-by)<112 and x<bx then cx=bx+69 end
   cx=math.max(164,math.min(777,cx))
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
 if timing then
  label(love.timer.getFPS().." FPS",75,13,18,mint,218,nil,true)
  label("Пик кадра  "..math.floor(timing.peak*1000+.5).." мс",75,39,15,white,225,nil,true)
 else label("ВЕК ЗА ВЕКОМ",75,22,23,white,240,nil,true) end
 box(card,309,16,2,44)
 label("ЭПОХА  "..s.n.." / 6",333,12,13,muted,250,nil,true)
 label(e[1],332,31,21,gold,280,nil,true)
 if s.lesson==0 then btn(613,6,177,64,nil,function() mode="market" end) end
 label(s.lesson==0 and "КАССА    ·    F2" or "КАССА",630,12,13,muted,170,nil,true)
 label("● "..s.cash,629,30,22,gold,162,nil,true)
 label("РЕПУТАЦИЯ",824,12,13,muted,180,nil,true)
 label("★ "..s.rep,823,30,22,mint,160,nil,true)
 label(s.lesson>0 and "ОБУЧЕНИЕ" or "ДЕНЬ  "..s.day,985,12,13,muted,144,nil,true)
 A.watch(1001,45,s.elapsed/M.dayLength)
 label(s.lesson>0 and "—" or M.clock(s),1027,30,22,white,130,nil,true)
 btn(1210,17,48,42,"?",function() mode="help" end,false,20)
 box(ink,47,87,850,53,10)
 for i,title in ipairs{"Производство","Склад","Лавка"} do
  local x=52+(i-1)*282
  if i==2 and s.slots[2]==0 and s.lesson==0 then
   btn(x,92,276,43,"Склад   ·   "..M.warehouseCost.." ●",function() visit(2) end,false,16)
  elseif i==s.page or not M.allowed(s,i) then
   box(i==s.page and card or ink,x,92,276,43,7)
   label(title,x,102,17,i==s.page and white or "708697",276,"center",true)
  else
   btn(x,92,276,43,title,function() visit(i) end,s.lesson~=0,17)
  end
  A.location(i,x+37,113)
 end
end
local function toolbar(e)
 box(ink,0,670,942,130)
 local hint="Выберите постройку   ·   M — перенос   ·   R — поворот   ·   ПКМ — снос   ·   Q — отмена"
 local i=field()
 if s.page==1 then
  if tool>0 then hint=hints[tool] end
  if i and s.grid[i] then
   local a=s.grid[i]
   hint=names[a.k].."   ·   "..hints[a.k]
   if a.k<=3 then hint=names[a.k].."   ·   Износ "..a.wear.."%   ·   "..(a.k==3 and (M.name(s,a.recipe).."   ·   ЛКМ или F3 — рецепт станка") or hints[a.k]) end
  end
 elseif s.page==2 then hint="E — положить или забрать    ·    Пустой стеллаж принимает любой товар"
 else hint="E — выложить или открыть / закрыть продажу    ·    Shift + E — забрать товар" end
 if M.distance(s,66)<=1.18 then hint="E  ·  Выход в другую локацию"
 elseif s.page==3 and M.offer(s) and M.distance(s,s.spot)<=1.34 and (s.lesson==14 or s.bag[s.active].qty==0 or not nearby()) then hint="E  ·  Принять оплату"
 elseif relocate then hint="Перенос   ·   ЛКМ — поставить   ·   R — повернуть   ·   Q — отменить"
 elseif s.page==1 then
  local n=nearby()
  if n and s.grid[n].loads then
   hint="E  ·  Снять с ленты   ·   "..M.name(s,s.grid[n].loads[1].item).." ×1     /     Tab — сумка"
  elseif n then hint="E — взять или положить стопку   ·   Shift + E — взять ещё   ·   Tab — сумка" end
 end
 if s.page==1 and tool~=0 then
  hint=hints[tool].."   ·   ПКМ — отменить"
  if s.lesson==0 and tool<=5 then
   hint=names[tool].."   "..arrows[dir].."    ·    R / колесо — повернуть    ·    ЛКМ — поставить    ·    ПКМ — отменить"
  end
 end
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
     label(M.name(s,id),x+58,729,14,white,105,nil,true)
     if shop then
      label(s.listed[j]==1 and ("Рынок "..M.marketPrice(s,id)) or "Закрыто",x+58,751,13,muted,100)
      if s.lesson==0 then
       for _,v in ipairs{-1,1} do
        btn(x+(v==-1 and 148 or 234),729,33,42,v==-1 and "−" or "+",function()
         s.price[id]=math.max(M.unit(s,id)+1,math.min(999,s.price[id]+v*(love.keyboard.isDown("lshift","rshift") and 5 or 1)))
        end,false,18)
       end
      end
      label(s.price[id],x+180,740,16,gold,55,"center",true)
     elseif qty==0 and s.courier==1 then
      btn(x+163,727,101,40,"Автовыбор",function()
       if s.stock[j]==0 then s.types[2][j]=0 notify("Носильщик выберет товар для пустого стеллажа") end
      end,false,13)
     else
      label(qty==0 and "Можно сменить товар" or "На хранении",x+58,752,14,muted,210)
     end
    else label(not shop and s.courier==1 and "Автовыбор носильщика" or "Поднесите любой товар",x+16,737,16,white,250) end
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
  label(k==9 and "Разобрать" or s.lesson>0 and "Бесплатно" or s.spare[k]>0 and ("Запас ×"..s.spare[k]) or M.cost[k].." ●",x,766,14,chosen and ink or gold,123,"center")
 end
end
local function close()
 mode=nil buttons={} save()
end
local function dailyReport()
 local a,v=s.previous,s.last
 local profit=v[1]-v[2]-v[3]-v[4]
 local red="ff9981"
 box(panel,115,50,1050,700,18)
 label("Итоги дня "..(s.day-1),156,83,29,white,420,nil,true)
 label("Касса на конец дня   "..(a.partial==1 and s.closingCash==0 and "—" or s.closingCash),570,91,19,s.closingCash<0 and red or gold,520,"right",true)
 A.money(1112,103,12)
 local totals={a.orders,a.units,a.missing,a.expensive}
 for i,title in ipairs{"Покупок","Продано, шт.","Нет товара","Слишком дорого"} do
  local x=155+(i-1)*246
  box(card,x,143,230,78,9)
  A.stat(i,x+38,182)
  label(title,x+73,155,14,muted,155)
  label(totals[i],x+73,177,23,i<3 and mint or gold,150,nil,true)
 end
 local keys={}
 for id in pairs(a.rows) do keys[#keys+1]=id end
 table.sort(keys,function(i,j)
  if a.rows[i].total==a.rows[j].total then return i<j end
  return a.rows[i].total>a.rows[j].total
 end)
 for j,title in ipairs{"Товар","Шт.","Выручка","Себест."} do
  label(title,({165,422,480,617})[j],250,15,muted,115,nil,true)
 end
 A.money(577,259,8) A.money(704,259,8)
 if #keys==0 then label(a.partial==1 and "Нет данных о товарах" or "За день ничего не продано",166,308,18,white,510) end
 for j=1,9 do
  local id=keys[(reportPage-1)*9+j]
  if not id then break end
  local era,item=math.ceil(id/15),(id-1)%15+1
  local row,y=a.rows[id],277+37*(j-1)
  if j%2==1 then box(ink,155,y,575,36,5) end
  A.goods(item,era,181,y+18,.82)
  label(M.name({n=era},item),207,y+8,16,white,210,nil,true)
  label(row.qty,422,y+8,16,white,58)
  label(row.total,480,y+8,16,mint,130)
  label(row.cost,617,y+8,16,muted,108)
 end
 box(ink,756,245,369,366,10)
 for j,title in ipairs{"Выручка","Себестоимость","Зарплаты","Ремонт","Прибыль","Платёж банку","После платежа"} do
  local y=267+(j-1)*47
  local amount=({v[1],-v[2],-v[3],-v[4],profit,-v[5],profit-v[5]})[j]
  local emphasis=j==5 or j==7
  label(title,777,y,17,emphasis and white or muted,190,nil,emphasis)
  label(amount,954,y,17,amount<0 and (emphasis and red or gold) or mint,123,"right",true)
  A.money(1098,y+10,9)
 end
 if s.bankrupt==1 then
  box("542e35",155,617,970,40,7)
  label("Баланс отрицательный ("..s.cash.."). Для начала нового дня покройте долг в банке.",168,627,15,"ffcfb1",944,"center",true)
 else
  local note="Из выручки вычли себестоимость, зарплаты и ремонт. Затем списали платёж по кредиту."
  if v[5]==0 then note="Прибыль за день — это выручка минус себестоимость товаров, зарплаты и ремонт." end
  if a.partial==1 then note="Разбивка по товарам и покупателям доступна только с момента обновления." end
  label(note,156,625,15,muted,965)
 end
 if #keys>9 then
  local pages=math.ceil(#keys/9)
  btn(155,669,52,46,"←",function() reportPage=math.max(1,reportPage-1) end)
  label(reportPage.." / "..pages,211,681,17,white,96,"center")
  btn(311,669,52,46,"→",function() reportPage=math.min(pages,reportPage+1) end)
 end
 btn(796,666,329,50,s.bankrupt==1 and "Решить вопрос в банке" or review and "Вернуться к финансам" or "Следующий день  →",function()
  mode=s.bankrupt==1 and "bank" or review and "market" or nil buttons={}
 end,true,17)
end
local function ledger(e)
 box(panel,168,75,944,650,18)
 if s.day>1 then btn(462,99,218,43,"Отчёт за день "..(s.day-1),function() reportPage=1 review=true mode="daily" buttons={} end) end
 label("Финансы",206,103,28,white,360,nil,true)
 label("День "..s.day.."   ·   "..M.clock(s),694,109,19,mint,374,"right",true)
 local now={s.today,s.todayCost,math.floor(s.payroll+.5)+s.paid[1],s.repairBill+s.paid[2],s.reserve+s.paid[3]}
 for j,title in ipairs{"Статья","Сегодня","Вчера"} do
  label(title,({210,475,620})[j],171,15,muted,132,nil,true)
 end
 for j,title in ipairs{"Выручка","Себестоимость","Зарплата","Ремонт","Кредит"} do
  local y=174+j*37
  label(title,210,y,17,white,222)
  label(now[j],454,y,17,j==1 and mint or gold,99,"right",true)
  label(s.last[j],600,y,17,muted,99,"right")
  A.money(573,y+10,8) A.money(719,y+10,8)
 end
 box(ink,756,161,317,225,12)
 label("КАССА",780,183,13,muted,200,nil,true)
 label(s.cash,780,205,26,s.cash<0 and "ff9981" or gold,238,nil,true)
 A.money(1039,221,12)
 label("Долг банку   "..s.debt,780,258,17,white,280)
 label("В резерве   "..s.reserve,780,290,17,white,280)
 local forecast=s.cash-math.floor(s.payroll+.5)-s.repairBill-math.max(0,s.instalment-s.reserve)
 label("После расчёта   "..forecast,780,328,17,forecast<0 and "ff9981" or mint,282,nil,true)
 label("Спрос растёт   ·   "..(M.peak(s)==3 and "Изделия" or M.name(s,M.peak(s))).."   ·   "..math.ceil(60-s.time%60).." с",210,402,17,gold,585,nil,true)
 label("Прибыль за эпоху   "..M.earned(s),715,402,17,mint,350,"right",true)
 for i=1,3 do
  local j=i==3 and s.recipe or i
  local x=210+(i-1)*290
  box(card,x,451,273,134,10)
  A.goods(j,s.n,x+29,478,1)
  label(M.name(s,j),x+58,466,17,white,210,nil,true)
  label("Рынок "..M.marketPrice(s,j).."   ·   Цена "..s.price[j],x+15,507,15,gold,245)
  label("Не нашли   "..s.missed[j].." раз",x+15,540,15,muted,245)
 end
 btn(210,625,218,54,"Закрыть",close)
 btn(470,625,278,54,"F3   ·   Производство",function() openCatalog() end)
 btn(771,625,292,54,"F4   ·   Банк",function() mode="bank" end,true)
end
local function catalog()
 box(panel,130,38,1020,724,18)
 local workshops=M.workshops(s)
 local index=1
 for n,i in ipairs(workshops) do if i==focusWorkshop then index=n end end
 focusWorkshop=workshops[index]
 local current=focusWorkshop and s.grid[focusWorkshop].recipe or s.recipe
 label("Производство   /   "..M.eras[s.n][1],166,57,24,white,720,nil,true)
 label(s.cash.." ●",895,57,23,gold,214,"right",true)
 if #workshops>1 then
  btn(167,96,46,39,"←",function() focusWorkshop=workshops[(index-2)%#workshops+1] end)
  btn(565,96,46,39,"→",function() focusWorkshop=workshops[index%#workshops+1] end)
  label("Станок №"..focusWorkshop.."   ·   "..M.name(s,current),217,105,16,mint,343,"center",true)
  label("Рецепт изменится только у выбранного станка.",635,106,15,muted,481)
 elseif focusWorkshop then
  label("Станок №"..focusWorkshop.."   ·   "..M.name(s,current).."     /     Для второго изделия поставьте ещё один станок «"..M.eras[s.n][4].."».",167,104,15,mint,948)
 else
  label("Выберите рецепт для нового станка «"..M.eras[s.n][4].."». Для разных изделий постройте несколько станков.",167,104,15,mint,948)
 end
 for i,t in ipairs{"Товар","Затраты","Цена","Прибыль","Лицензия"} do
  label(t,({167,458,615,746,920})[i],149,14,muted,140,nil,true)
 end
 for j=1,15 do
  local y=171+(j-1)*34
  if j%2==1 then box(ink,159,y,962,33,6) end
  A.goods(j,s.n,188,y+16,.79)
  label(M.name(s,j),221,y+6,16,white,225,nil,true)
  label(M.unit(s,j),470,y+7,15,muted,120)
  label(s.price[j],620,y+7,15,gold,116)
  label("+"..M.net(s,j,1),755,y+7,15,mint,111)
  if j<3 then label("Базовая",922,y+6,15,muted,180)
  elseif s.unlocked[j]==0 then
   local cost=M.permitCost(s,j)
   if s.cash>=cost then
    btn(882,y+2,222,29,"Купить   "..cost.." ●",function() pending=j mode="permit" end,false,14)
   else label(cost.." ●",922,y+6,15,muted,170) end
  else
   btn(882,y+2,222,29,current==j and "Выбрано" or (focusWorkshop and "На станок №"..focusWorkshop or "Для новых"),function() M.select(s,j,focusWorkshop) close() end,current==j,14)
  end
 end
 btn(165,697,171,43,"Закрыть",close)
 label("Входное сырьё для изделий   ·   "..M.name(s,2).." ×1",370,708,16,mint,700)
end
local function bank()
 box(panel,256,102,768,596,17)
 label(s.bankrupt==1 and "Банкротство предприятия" or "Банк",295,139,27,s.bankrupt==1 and "ff987d" or gold,700,nil,true)
 label("Касса  "..s.cash.." ●     ·     Долг  "..s.debt.." ●     ·     Резерв  "..s.reserve.." ●",296,200,17,white,690,nil,true)
 local loan=M.loanSize(s)
 local installment=math.ceil(loan*1.1/5-.00001)
 local text
 if s.debt==0 then
  text="Кредит "..loan.." монет. К возврату "..(installment*5).." монет, пять ежедневных платежей по "..installment..". Первый платёж в конце текущего дня."
 elseif s.instalment>0 then
  text="Каждый день до погашения долга списывается "..s.instalment.." монет. Осталось платежей — "..math.ceil(s.debt/s.instalment).."."
 else
  text="План восстановления. В конце каждого дня банк забирает резерв из 30% прибыли с каждой продажи с округлением вверх. Без продаж платежа нет."
 end
 if s.bankrupt==1 then
  text=text.."\n\nНа оплату счетов не хватило денег. Можно перевести дефицит и долг в план восстановления. Сотрудники уйдут. Банк будет получать 30% прибыли со сделок, пока долг не погашен."
 elseif s.instalment>0 or s.debt==0 then
  text=text.."\n\nПрибыль от продаж идёт в резерв до суммы платежа. Остаток поступает в кассу. Если резерва не хватит, банк спишет разницу из кассы. Отрицательный баланс в конце дня означает банкротство."
 end
 label(text,296,262,18,white,682)
 if s.debt==0 and s.cash+loan>=0 then
  btn(295,520,685,56,"Взять кредит   ·   +"..loan.." ●",function() M.borrow(s) close() end,true)
 elseif s.debt>0 and s.cash>=s.debt-s.reserve then
  btn(295,520,685,56,"Погасить сейчас   ·   "..(s.debt-s.reserve).." ●",function() M.repay(s) close() end,true)
 end
 if s.bankrupt==1 then
  btn(295,603,685,50,"Перейти на план восстановления",function() M.restructure(s) close() end)
 else btn(295,603,224,50,"Закрыть",close) end
end
local function bagDialog()
 box(panel,252,116,776,568,18)
 A.bag(312,172,1.32)
 label("Сумка",358,144,27,white,300,nil,true)
 label("Открыто ячеек   "..#s.bag.." / 6",359,182,15,muted,290)
 label(s.cash.." ●",714,150,23,gold,268,"right",true)
 for i=1,6 do
  local slot=s.bag[i]
  local x,y=294+((i-1)%3)*234,226+math.floor((i-1)/3)*120
  if slot then
   btn(x,y,222,108,nil,function() if M.selectSlot(s,i) then close() end end)
   if i==s.active then
    col(gold) g.setLineWidth(2) g.rectangle("line",x+1,y+1,220,106,8)
   end
   label(i,x+12,y+10,14,muted,24,nil,true)
   if slot.qty>0 then A.goods(slot.item,s.n,x+54,y+54,1.6)
   else box(ink,x+36,y+37,35,35,7) end
   label(slot.qty>0 and M.name(s,slot.item) or "Пусто",x+90,y+27,15,white,128,nil,true)
   label(slot.qty.." / 5",x+90,y+53,14,mint,114,nil,true)
   for n=1,5 do box(n<=slot.qty and mint or ink,x+90+(n-1)*22,y+80,18,5,2) end
  else
   box(ink,x,y,222,108,9)
   A.lock(x+111,y+39)
   label("Ячейка "..i.."   ·   "..M.bagCosts[i-1].." ●",x,y+69,14,muted,222,"center",true)
  end
 end
 label("Выбор ячейки — щелчок или 1–6. Клавиша E переносит выбранную стопку.",295,477,15,white,695)
 label("E у конвейера — взять один предмет. Shift + E у ящика — взять ещё.",295,507,15,muted,695)
 local cost=M.bagCosts[#s.bag]
 local hint=s.lesson~=0 and "Улучшения доступны после обучения" or not cost and "Все ячейки открыты" or s.cash<cost and "Не хватает "..(cost-s.cash).." монет" or "Купленные ячейки сохранятся при смене эпохи"
 label(hint,295,550,15,mint,694,nil,true)
 btn(294,596,198,50,"Закрыть   ·   Tab",close)
 if cost and s.lesson==0 and s.cash>=cost then
  btn(560,596,424,50,"Открыть ячейку "..(#s.bag+1).."   ·   "..cost.." ●",function()
   if M.upgradeBag(s) then buttons={} save() end
  end,true)
 end
end
local function dialog(e)
 if mode=="settings" then settings() return end
 buttons={}
 col("08111a",.78) g.rectangle("fill",-extraX,-extraY,1280+2*extraX,800+2*extraY)
 if mode=="daily" then dailyReport() return end
 if mode=="bag" then bagDialog() return end
 box(panel,290,155,700,490,18)
 local title,body,action,fn
 if mode=="bank" or s.bankrupt==1 then bank() return
 elseif mode=="catalog" then catalog() return
 elseif mode=="permit" then
  title="Лицензия   ·   "..M.name(s,pending)
  body="Для производства понадобится "..M.name(s,2).." ×1. Себестоимость при продаже — "..M.unit(s,pending).." монет.\n\nЛицензия действует до конца эпохи. После покупки назначьте изделие нужному станку. Прежде чем менять рецепт, освободите выходной ящик от других изделий."
  action="Купить за "..M.permitCost(s,pending)
  fn=function() M.permit(s,pending) mode="catalog" end
 elseif s.lesson==15 then
  title="Обучение пройдено!"
  body="Стол продан в учебной сделке. Расчёт с Таей не входит в кассу. Вы начинаете с 0 монет и бесплатной линией.\n\nВернитесь к ящику за новой партией. При продаже стола за 24 монеты вы получите 10 после вычета себестоимости.\n\nДень длится 10 минут активной игры. F2 — финансы, F3 — рецепты и лицензии, F4 — кредит."
  action="Понятно, продолжить"
  fn=function() M.confirm(s) end
 elseif mode=="exit" then
  label("Куда пойти?",344,202,28,gold,500,nil,true)
  local y=282
  for p,t in ipairs{"Производство","Склад","Лавка"} do
   if p~=s.page then
    btn(350,y,580,80,nil,function() visit(p) end)
    A.location(p,394,y+40)
    label(t,446,y+27,20,white,240,nil,true)
    if p==2 and s.slots[2]==0 then label("Купить за "..M.warehouseCost.." ●",637,y+30,16,gold,208,"right",true) end
    box(ink,862,y+19,46,42,7) label(p,862,y+28,19,mint,46,"center",true)
    y=y+100
   end
  end
  btn(350,560,580,50,"Остаться",function() mode=nil buttons={} end)
  return
 elseif mode=="market" then ledger(e) return
 elseif mode=="warehouse" then
  title="Купить склад"
  body="Склад нужен для работы носильщика. В стоимость входит один стеллаж на "..M.capacity(s).." предметов. Склад останется у вас при смене эпохи.\n\nПосле покупки идите к выходу, выберите склад и положите товар на стеллаж клавишей E. С пустыми руками E забирает партию."
  if s.cash>=M.warehouseCost then
   action="Купить за "..M.warehouseCost
   fn=function() if M.purchaseWarehouse(s) then notify("Склад куплен. Вход через выход из помещения") end end
  else body=body.."\n\nНе хватает "..(M.warehouseCost-s.cash).." монет." end
 elseif mode=="seller" then
  local fee=M.staff(s,true)
  title="Продавец"
  body="Продавец принимает оплату от покупателей, даже когда вы на участке или на складе. Пополняйте витрины вручную или наймите носильщика.\n\nНаём до конца эпохи стоит "..fee.." монет. Зарплата — "..M.wage(s,true).." монет за день, пропорционально времени работы."
  if s.cash>=fee then action="Нанять" fn=function() M.hireSeller(s) end
  else body=body.."\n\nНе хватает "..(fee-s.cash).." мон." end
 elseif mode=="newgame" then
  title="Начать заново?"
  body="Новая игра начнётся с обучения на пустом участке без склада. Текущая игра будет заменена. Перед началом её копия сохранится в save-backup.txt. Предыдущая резервная копия будет заменена."
  action="Начать заново"
  fn=function()
   if love.filesystem.write("save-backup.txt",M.save(s)) then
    s=M.start(1) tool=0 relocate=nil clock=0 ttl=0
   else notify("Не удалось сохранить копию. Игра не изменена") end
  end
 elseif mode=="help" then
  btn(328,475,210,48,"Новая игра",function() mode="newgame" buttons={} end)
  if love.filesystem.getInfo("save-backup.txt") then
   btn(628,475,320,48,"Вернуть резервную копию",function() mode="backup" buttons={} end)
  end
  title="Управление"
  body="WASD или стрелки — ходьба. E — взять, положить, продать или выйти. Tab — сумка. E у ленты забирает один предмет.\n\n1–6 — стройка. M — перенос. F2 — финансы. F3 — рецепты и лицензии. F4 — банк. Q — убрать инструмент. R или колесо — поворот при установке. ПКМ — отмена выбора, без инструмента — снос. Esc — пауза и настройки.\n\nВ лавке Shift + E возвращает товар с витрины. Без груза E открывает или закрывает продажи. Для оплаты подойдите к покупателю с монеткой и нажмите E."
  local file
  for _,name in ipairs{"save-v7.txt","save-v6.txt","save-v5.txt","save-v4.txt","save-v3.txt","save-v2.txt","save.txt"} do
   if love.filesystem.getInfo(name) then file=name break end
  end
  if file then action="Импорт старой игры" fn=function() mode="legacy" end end
 elseif mode=="backup" then
  title="Вернуть резервную копию?"
  body="Сохранение, созданное перед началом новой игры, заменит текущий прогресс."
  action="Заменить прогресс"
  fn=function()
   local ok,old=pcall(M.restore,love.filesystem.read("save-backup.txt"))
   if ok then s=old tool=0 relocate=nil clock=0 else notify("Ошибка чтения копии") end
  end
 elseif mode=="legacy" then
  title="Импорт старой игры"
  body="Импорт заменит текущую игру 0.8. Сначала выбирается версия 0.7, затем более ранние. За насосы и трубы вернутся монеты. Старый файл сохранится."
  action="Заменить прогресс"
  fn=function()
   for _,name in ipairs{"save-v7.txt","save-v6.txt","save-v5.txt","save-v4.txt","save-v3.txt","save-v2.txt","save.txt"} do
    if love.filesystem.getInfo(name) then
     local ok,old=pcall(M.restore,love.filesystem.read(name))
     if ok then s=old tool=0 relocate=nil else notify("Ошибка импорта") end
     break
    end
   end
  end
 elseif mode=="train" then
  local cost=M.porterCost(s)
  title="Носильщик   ·   "..s.loadLimit.." / 5"
  body="После улучшения носильщик переносит до пяти одинаковых предметов за рейс. Он учитывает свободное место на стеллаже и в витрине. Зарплата остаётся прежней."
  if s.loadLimit==5 then body=body.."\n\nМаксимальная грузоподъёмность достигнута."
  elseif s.cash>=cost then action="Улучшить за "..cost fn=function() M.trainPorter(s) end
  else body=body.."\n\nЦена улучшения — "..cost.." монет. Не хватает "..(cost-s.cash).." монет." end
 elseif mode=="hire" then
  local fee=M.staff(s,false)
  title="Носильщик"
  body="Раз в 4 секунды работник переносит по одному предмету из ящиков на назначенные стеллажи и пополняет открытые витрины. Свободный стеллаж он займёт сам. Выставьте товар на витрину, чтобы он её пополнял.\n\nНаём до конца эпохи стоит "..fee.." монет. Зарплата — "..M.wage(s,false).." монет за день, пропорционально времени работы."
  if s.cash>=fee then action="Нанять" fn=function() s.cash=s.cash-fee s.courier=1 end
  else body=body.."\n\nНе хватает "..(fee-s.cash).." мон." end
 elseif mode=="upgrade" then
  local cost=M.upgradeCost(s)
  title="Развитие предприятия"
  body="Уровень "..s.level.." → "..(s.level+1).."\n\nСкорость добычи и обработки вырастет на 25% от базовой.\n\nВместимость каждого стеллажа вырастет с "..M.capacity(s).." до "..(M.capacity(s)+50).." единиц.\n\nУлучшения действуют до конца текущей эпохи."
  if s.lesson~=0 then body=body.."\n\nЗавершите обучение."
  elseif M.earned(s)<cost then body=body.."\n\nНужно заработать "..cost.." монет прибыли. Сейчас "..M.earned(s)..". Кредит не учитывается."
  elseif s.cash>=cost then action="Улучшить за "..cost fn=function() M.upgrade(s) end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 elseif s.n==6 then
  title="Космическая программа"
  body="Открыта космическая эпоха. Финальная цель — продать 50 единиц товара за космическую эпоху.\n\nПродано "..s.sales.." из 50.\n\n"..(s.sales>=50 and "Цель достигнута! Можно продолжать торговлю." or "Улучшайте цеха и следите за ценами.")
 else
  local a=M.eras[s.n+1] local cost=M.advanceCost(s)
  title="Лицензия на производство"
  body=a[1].."\n\n"..a[5].."   →   "..a[6].."   →   "..a[7].."\n\nС учётом долга, зарплат и ремонта переход стоит "..cost.." монет. Вы получите пустой участок и 320 монет на стройку. Репутация и остаток денег сохранятся.\n\nСтарые постройки, улучшения и запасы исчезнут. Вернуться в прошлую эпоху нельзя."
  if s.cash>=cost then action="Купить за "..cost fn=function() s=M.advance(s) M.tick(s,0) tool=0 relocate=nil end
  else body=body.."\n\nНе хватает "..(cost-s.cash).." мон." end
 end
 label(title,328,190,27,gold,640,nil,true)
 label(body,328,250,17,white,616)
 if s.lesson~=15 then btn(328,563,210,49,"Закрыть",function() mode=nil end) end
 if action then btn(628,563,320,49,action,function() mode=nil buttons={} fn() save() end,true) end
end
local function shifted(x,y,fn,e)
 dx,dy=x,y
 g.push() g.translate(dx,dy) fn(e) g.pop()
 dx,dy=0,0
end
function love.draw()
 local w,h=g.getDimensions()
 -- Transient zero dimensions produce infinite tile bounds when minimized.
 if w<1 or h<1 or w/h>32 or h/w>32 then buttons={} return end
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
 if mode or s.lesson==15 or s.bankrupt==1 then dialog(e) end
 g.pop()
end

function love.conf(t)
 t.identity="VekZaVekom"
 t.window.title="Век за веком"
 if love.filesystem.getInfo("compatibility.flag") then
  t.modules.audio=false
  t.window.title=t.window.title.." — совместимость"
 end
 t.window.width=1280
 t.window.height=800
 t.window.resizable=true
 t.window.minwidth=800
 t.window.minheight=500
 t.window.highdpi=false
 t.modules.physics=false
 t.modules.joystick=false
end

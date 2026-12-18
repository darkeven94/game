function love.conf(t)
 t.identity="VekZaVekom"
 t.window.title="Век за веком"
 if love.filesystem.getInfo("compatibility.flag") then
  local audioTest=love.filesystem.getInfo("sound-test.flag")~=nil
  t.modules.audio=audioTest
  t.window.title=t.window.title..(audioTest and " — Safe + звук" or " — совместимость")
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

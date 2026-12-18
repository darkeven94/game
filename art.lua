local g=love.graphics
local A={}
local colors={}
function A.color(c,a)
 if not colors[c] then colors[c]={tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255} end
 local v=colors[c] g.setColor(v[1],v[2],v[3],a or 1)
end
local col=A.color
local function box(c,x,y,w,h,r)
 col(c) g.rectangle("fill",x,y,w,h,r or 0)
end
A.box=box
local function dot(c,x,y,r) col(c) g.circle("fill",x,y,r) end
local function poly(c,...) col(c) g.polygon("fill",...) end
local function shadow(x,y,w,h) col("142c28",.32) g.ellipse("fill",x,y,w,h) end
local ink="283337"
local gold="ffc65d"
function A.tree(x,y,z,v)
 g.push() g.translate(x,y) g.scale(z)
 shadow(3,0,20,7)
 box("684532",-4,-23,8,24)
 for i=0,2 do
  local w=24-i*5 local h=-6-i*14
  poly("19463e",-w,h,0,h-34,w,h,0,h+5)
  poly(v and "307359" or "38835d",-w+2,h-4,0,h-34,w-3,h-4,0,h)
  poly(v and "5a995b" or "75ac60",-w+2,h-4,0,h-34,-3,h-10)
 end
 g.pop()
end
function A.ground()
 box("50814e",0,0,942,680)
 local rand=love.math.newRandomGenerator(72)
 for i=1,850 do
  local x,y=rand:random(940),rand:random(670)
  if i<420 then A.tree(x,y,.65+rand:random()*.65,i%2==0) end
 end
 box("365e46",39,142,870,494,24)
 box("91b965",43,145,862,485,20)
 for i=1,66 do
  local x,y=A.pos(i)
  box(rand:random()>.5 and "85ae59" or "81aa57",x-37,y-37,74,74,4)
  for j=1,15 do
   local a,b=x+rand:random(-33,30),y+rand:random(-33,30)
   box(j%2==0 and "739c50" or "98ba62",a,b,rand:random(2,6),3)
   if j==1 and i%3==0 then
    box("60904a",a,b,3,6) dot(i%2==0 and "ffe497" or "fff6d2",a,b,2.6)
   end
  end
 end
 for x=0,930,29 do A.tree(x,691+rand:random(15),rand:random()*.6+.65,x%2==0) end
end
function A.pos(i) return 94+(i-1)%11*76,198+math.floor((i-1)/11)*76 end
function A.goods(j,n,x,y,z)
 g.push() g.translate(x,y) g.scale(z or 1)
 if n==1 then
  if j==1 then
   box("753e27",-12,-8,23,16,3) box("b56c39",-11,-6,22,4)
   dot("603d2b",9,0,9) dot("ffce80",9,0,7) dot("bf7944",9,0,4) dot("ffe3a4",9,0,2)
  elseif j==2 then
   for i=-1,1 do box("824326",-14,i*6-3,29,6) box("ffc177",-13,i*6-3,26,4) end
   box("5a4540",-8,-9,3,18)
  else
   box("8e4422",-12,0,5,12) box("8e4422",7,0,5,12)
   box("743922",-16,-8,32,10,2) box("ffb95a",-16,-10,32,8,2) box("ffda91",-14,-9,28,2)
  end
 elseif j==1 then
  poly(ink,-16,5,-9,-9,3,-12,14,-4,15,9,-10,11)
  poly("b6cacc",-13,3,-8,-8,3,-10,10,-3,0,4)
  poly("6a8592",0,4,10,-3,13,7,-9,8)
 elseif j==2 then
  box("425968",-14,-6,28,16,3) box(n==2 and "ea9959" or "addbdf",-13,-9,26,13,3)
  box("fff3d6",-10,-7,19,3)
 else
  g.rotate(.65)
  if n<4 then
   box("673624",-3,-8,6,24) box("daedee",-3,-15,n==2 and 15 or 6,14) box(gold,-8,0,16,3)
  else
   box(ink,-12,-12,24,24,4) box("62cad4",-8,-8,16,16,2)
   if n==6 then for _,a in ipairs{-22,11} do box("365f98",a,-9,11,18) box("91c9e1",a,0,11,2) end end
   dot(gold,0,0,4)
  end
 end
 g.pop()
end
function A.crate(x,y,z,count)
 g.push() g.translate(x,y) g.scale(z)
 shadow(2,25,34,9)
 box("493329",-32,-25,64,53,4)
 box("895134",-28,-21,56,45)
 for i=-2,2 do
  box(i%2==0 and "b97942" or "c88b4b",i*11-5,-18,10,36)
 end
 poly("844728",-25,-14,-19,-19,25,14,19,19)
 poly("edb463",-25,14,-19,19,25,-14,19,-19)
 for _,a in ipairs{-22,17} do
  box("e3a65d",-30,a,60,8)
  box("ffcd80",-30,a,60,2)
  for _,b in ipairs{-25,25} do dot(ink,b,a+4,2) end
 end
 if count>0 then
  box(ink,-22,13,44,12,3)
  for i=1,4 do box(i<=count and "91efb5" or "53626b",i*10-24,16,8,6,1) end
 end
 g.pop()
end
function A.machine(k,n,x,y,z,d,t,wet)
 g.push() g.translate(x,y) g.scale(z or 1)
 shadow(2,21,34,11)
 if k==4 or k==5 or k==8 then
  g.rotate(((d or 1)-1)*math.pi/2)
  if k==4 then
   box(ink,-38,-20,76,40) box("84928b",-38,-17,76,34)
   box("39454b",-38,-13,76,26)
   for _,v in ipairs{-16,16} do
    for a=-30,30,15 do
     dot("30393f",a,v,3)
     dot("bcc7c2",a,v-1,1.5)
    end
   end
   for i=-1,1 do
    local a=i*23+(t*41.08)%23-12
    poly("cda966",a-4,-9,a+2,-9,a+10,0,a+2,9,a-4,9,a+4,0)
   end
  elseif k==5 then
   dot(ink,0,0,23) dot("9c6332",0,0,19)
   box(ink,-6,-10,36,20,4) box(gold,-5,-7,33,13,3)
   dot(ink,0,0,9) dot("b6ced1",0,0,5)
   box(ink,24,-14,6,28) box(gold,29,-14,8,5) box(gold,29,9,8,5)
  else
   for i=1,4 do
    g.rotate(math.pi/2) box(ink,-11,0,22,38) box("a1b9be",-8,0,16,38)
    box(wet and "43d9ee" or "607884",-5,0,8,38)
   end
   dot(ink,0,0,16) dot(wet and "65e6ff" or "96a8ae",0,0,11)
  end
 elseif k==7 then
  dot(ink,0,0,30) dot("b2c8c6",0,0,26) dot("257699",0,0,21)
  poly("83e6f3",0,-18,-11,3,-8,10,0,14,9,10,11,3)
 else
  box("553a2a",-29,-12,58,37,3)
  for i=-2,2 do box("d79653",i*10-5,-9,9,30) end
  box("693d2a",-11,-5,22,29,3)
  for _,a in ipairs{-24,13} do box("4c3932",a,1,11,12) box("ffe28a",a+2,2,7,7) end
  if k==6 then
   A.crate(0,0,1,0)
  else
   if k==2 or n>1 then box(ink,12,-35,12,26) box("99a4a5",10,-36,16,6) end
   local c=({"b56b39","b84c32","27717b"})[k]
   local light=({"ffc266","ff8654","6bced1"})[k]
   poly("4e372b",-36,-6,-23,-32,23,-32,36,-6,36,-2,-36,-2)
   for a=0,3 do
    local w=21+3*a
    box(c,-w,-31+6*a,2*w,8,2) box(light,-w,-31+6*a,2*w,3)
   end
   for h=0,3 do
    for a=-1,1 do
     box("593b37",a*14+(h%2)*5,-28+h*6,1,3)
    end
   end
   for _,a in ipairs{-29,24} do
    box("6f4133",a,-5,5,29)
    box("ffcd7d",a,-3,2,24)
    box("4c4750",a-1,18,7,6)
   end
   box("714233",-31,22,62,4)
   dot(ink,0,5,17) A.goods(k,n,0,5,.83)
  end
 end
 g.pop()
end
function A.face(id,x,y)
 g.push() g.translate(x,y)
 local hair=({"783b26","433339","d37a3e","cab997"})[(id-1)%4+1]
 local skin=id%3==0 and "ce865a" or "ffd09a"
 box("25394a",-27,-27,54,54,13)
 box(id%2==0 and "387f93" or "d37a47",-20,14,40,13,5)
 box(hair,-18,-19,36,34,7) box(skin,-14,-12,28,31,6)
 box(hair,-17,-20,34,10,3) box(hair,-16,-15,11,9)
 for _,a in ipairs{-8,5} do box(ink,a,0,4,6) end
 box("a35641",-3,11,7,2)
 g.pop()
end
local function line(c,w,...)
 col(c) g.setLineWidth(w) g.line(...)
end
local function glow(x,y,r)
 for i=12,1,-1 do col("ffd585",.028) g.circle("fill",x,y,r*i/12) end
end
local function lamp(x,y)
 box("352831",x-4,y-20,8,40,3)
 box("503a34",x-11,y-11,22,26,4)
 box("ffbd58",x-8,y-8,16,19,3)
 box("fff1a6",x-5,y-7,10,14,2)
 poly("4a3b36",x-15,y-9,x,y-23,x+15,y-9)
 box(gold,x-10,y+12,20,3)
 glow(x,y,83)
end
local function plant(x,y)
 shadow(x,y+12,25,8)
 poly("8c4636",x-17,y-9,x+17,y-9,x+11,y+14,x-11,y+14)
 box("d77d4d",x-20,y-10,40,7,2)
 for i=-2,2 do
  local b=y-37+math.abs(i)*8
  line("315e42",4,x,y-8,x+i*10,b)
  dot("2c644c",x+i*10,b,10) dot("6eae64",x+i*10-2,b-4,7)
  dot("ffdd83",x+i*10-1,b-6,3)
 end
end
function A.room(shop)
 local random=love.math.newRandomGenerator(178)
 box("1b2530",0,0,942,670)
 box("493231",38,117,872,514,18)
 for i=0,15 do
  local y=154+i*29
  for j=-1,5 do
   local x=52+j*152+i%2*76
   local l,r=math.max(52,x),math.min(893,x+151)
   if r>l then
    box((shop and {"aa6944","ab714e","b97c52"} or {"82604a","88644e","926e51"})[random:random(3)],l,y,r-l,28)
    box("c18b60",l,y,r-l,2)
    for k=1,4 do
     local a=random:random(l,r-1)
     col("452825",.21) g.rectangle("fill",a,y+random:random(4,25),math.min(r-a,random:random(10,64)),1)
    end
    dot("634437",l+6,y+14,1.7)
   end
  end
 end
 for x=52,883,28 do
  box("4a3232",x,144,27,67)
  box("714634",x+2,145,22,60)
  box("926349",x+3,145,3,54)
 end
 for _,x in ipairs{46,900} do
  box("482e2b",x-11,141,22,480)
  box("906044",x-7,141,10,480)
  for _,y in ipairs{175,395,582} do lamp(x,y) end
 end
 for _,x in ipairs{246,474,702} do
  box("392832",x-51,145,102,58,4)
  box("75abba",x-45,146,90,50)
  box("a6d7cf",x-45,146,90,20)
  for a=-2,2 do poly("518774",x+a*18-10,196,x+a*18,171+math.abs(a)*3,x+a*18+10,196) end
  box("543c36",x-3,145,6,53) box("543c36",x-46,166,92,5)
  box("dc995d",x-54,198,108,6,2)
  if shop then
   for _,d in ipairs{-1,1} do
    box("8c3036",x+45*d-10,143,20,56,5)
    box("e9b968",x+45*d-10,178,20,5)
   end
  end
 end
 for _,x in ipairs{114,359,589,830} do lamp(x,176) end
 for _,x in ipairs{97,851} do plant(x,270) end
 if shop then
  for i=1,3 do
   local w=({250,240,234})[i]
   box(({"682e35","eab36c","9c4041"})[i],474-w,482-w*.38,2*w,w*.76,9)
  end
  for j=-5,5 do
   local x=474+j*40
   for _,y in ipairs{410,554} do poly("d88653",x-6,y,x,y-6,x+6,y,x,y+6) end
  end
  for _,w in ipairs{52,42,31,10} do
   col("dc9259") g.setLineWidth(3) g.polygon("line",474-w,482,474,482-w,474+w,482,474,482+w)
  end
  plant(100,569) plant(846,470)
 else
  for i=1,4 do
   local x=109+i*147
   box("664637",x,433,90,7,2) box("b28b5a",x,434,90,3)
  end
  for _,x in ipairs{90,791} do
   for _,y in ipairs{490,508,526} do box("674333",x-26,y,57,16,4) box("d79750",x-25,y,54,9,3) end
   for _,d in ipairs{-17,17} do box("474045",x+d,489,6,52) end
  end
 end
end
function A.stall(x,y,shop,j,n,qty,listed,t)
 g.push() g.translate(x,y)
 shadow(3,29,65,14)
 box("473133",-60,-38,120,70,4)
 for a=-2,2 do box("91613b",a*22-10,-35,20,63) end
 for _,a in ipairs{-55,49} do box("e5ad65",a,-50,7,81,2) end
 if shop then
  box("382c31",-67,-54,134,87,6)
  box("aa6034",-62,-48,124,73,3)
  box("234655",-58,-47,116,51,3)
  box("376172",-54,-43,108,43,2)
  for i=-2,2 do
   box("e29c52",i*23-10,9,21,19,2)
  end
  box("ffe2a1",-65,-1,130,7,2)
  box("f3b561",-66,-55,132,7,2)
  if qty>0 then
   for k=1,math.min(3,qty) do A.goods(j,n,(k-(math.min(3,qty)+1)/2)*32,-15,.92) end
  end
  col("ccfcff",.18) g.polygon("fill",-56,-44,-19,-44,-48,-3,-56,-3)
  col("e2ffff",.22) g.polygon("fill",18,-44,29,-44,0,-3,-11,-3)
  for _,a in ipairs{-57,55} do box("98deda",a,-47,3,46) end
  box("633b28",-24,10,48,16,3)
  dot(listed and "81e7ab" or "cc8664",0,18,5)
 else
  for a=0,2 do
   A.crate(a*35-35,-8,.53,math.max(0,math.min(4,math.ceil(qty/9)-4*a)))
  end
  for _,dy in ipairs{-38,9,24} do
   box("442f2a",-64,dy,128,9,2) box("e0a761",-64,dy,128,4)
  end
  if j>0 then A.goods(j,n,0,-39,1.1) end
 end
 g.pop()
end
function A.person(x,y,phase,face,carry,n,guest)
 g.push() g.translate(x,y)
 local swing=math.sin(phase)
 local coat=guest and "9f4942" or "22667b"
 local light=guest and "ec8061" or "52c9c7"
 local skin="f4ae79"
 shadow(0,5,22,7)
 for _,d in ipairs{-1,1} do
  local ax=d*8+swing*4*d local ay=-1-6*math.max(0,d*swing)
  box("29374a",ax-5,ay-16,11,18,3)
  box("402b2a",ax-6,ay-4,14,9,3)
  box("976044",ax-5,ay-4,12,4,2)
 end
 g.translate(0,-math.abs(swing)*2.5)
 box(ink,-15,-34,30,26,6) box(coat,-14,-35,28,22,6)
 box(light,-12,-34,23,8,3)
 for _,d in ipairs{-1,1} do
  box("ba7846",d*8-2,-31,4,21)
  local sy=carry>0 and -22 or -14-d*swing*5
  line(coat,10,d*13,-28,d*16,sy)
  dot(skin,d*16,sy,5)
 end
 box("543930",-15,-15,30,6,2) box(gold,-3,-15,7,5)
 box("57322d",-17,-58,34,31,9)
 if face~=4 then
  local dx=face==1 and 4 or face==3 and -4 or 0
  box(skin,-14+dx,-51,28,22,7)
  box("ffcd97",-12+dx,-49,23,15,5)
  for _,d in ipairs{-1,1} do
   box("322e33",d*7+dx-1,-43,3,6,1)
   box("e88d6b",d*9+dx-2,-36,5,2)
  end
  box("80453b",-3+dx,-33,6,2)
 else box("7d452d",-12,-48,24,14,5) end
 box(guest and "8e4333" or "c37226",-18,-66,36,18,8)
 box(guest and "bd603a" or "ffbd44",-16,-66,32,13,7)
 box(guest and "f19568" or "ffe089",-21,-54,42,6,3)
 if not guest then
  box("ffe184",-3,-68,6,16,2)
  box("374351",-7,-60,14,11,3) dot("fff9bd",0,-55,4)
 end
 if carry>0 then
  box("623f32",-17,-27,34,20,3) box("d58d48",-15,-24,30,14)
  A.goods(carry,n,0,-25,.86)
 end
 g.pop()
end
function A.arm(x,y,a,n)
 local p=math.min(1,a.t/1.1)
 p=p*p*(3-2*p)
 local theta=(a.d-1)*math.pi/2+(1-p)*math.pi
 local dx,dy=math.cos(theta),math.sin(theta)
 local reach=76-16*math.sin(p*math.pi)
 local tx,ty=x+reach*dx,y+reach*dy
 local ex,ey=x+dx*reach*.53-dy*14,y+dy*reach*.53+dx*14-10
 line("35413b",13,x+3,y+5,ex+3,ey+6,tx+3,ty+5)
 line(ink,15,x,y,ex,ey,tx,ty)
 line("dd8735",10,x,y,ex,ey,tx,ty)
 line("ffde77",4,x,y-3,ex,ey-3,tx,ty-3)
 for _,q in ipairs{{x,y},{ex,ey},{tx,ty}} do
  dot(ink,q[1],q[2],9) dot("b2c3ba",q[1],q[2],6) dot("536575",q[1],q[2],3)
 end
 if a.item>0 then A.goods(a.item,n,tx,ty,1) end
 for _,d in ipairs{-1,1} do
  local u,v=tx-dy*15*d,ty+dx*15*d
  line(ink,5,u-8*dx,v-8*dy,u+8*dx,v+8*dy)
 end
end
function A.working(a,x,y,t)
 if a.k==1 then
  g.push() g.translate(x-19,y+16)
  g.rotate(.6+.68*math.sin(t*4))
  box("512f29",-3,-27,6,31,2)
  box("ce8844",-2,-26,3,29)
  poly("364550",-4,-32,13,-35,13,-19,-4,-24)
  poly("c8dcdd",7,-33,13,-35,13,-19,7,-21)
  g.pop()
 elseif a.k==2 then
  g.push() g.translate(x-20,y+6) g.rotate(t*4)
  for i=1,10 do g.rotate(math.pi/5) poly("ced7d8",-4,-11,3,-15,4,-8) end
  dot("7b929e",0,0,10) dot(ink,0,0,5) dot(gold,0,0,3)
  g.pop()
  for i=1,5 do
   local p=(t*1.8+i/5)%1
   box("ffdb80",x-23-p*20,y+6-p*44+52*p*p,3,2)
  end
  for i=1,3 do
   local p=(t*.7+i/3)%1
   col("f0ead3",.5*(1-p)) g.circle("fill",x+18+p*19,y-38-p*34,4+p*7)
  end
 elseif a.k==3 then
  local h=math.abs(math.sin(t*5))*13
  line("613928",5,x-17,y+17,x-24,y-h)
  box("39454e",x-32,y-h-7,18,10,2) box("bcc8c6",x-31,y-h-7,16,3)
 end
end
function A.coin(x,y,t)
 y=y+math.sin(t*4)*4
 glow(x,y,47)
 dot("66380e",x,y+2,17) dot("ff9d27",x,y,16)
 dot("ffe28a",x,y-1,14) dot("e79121",x,y,11)
 dot("ffca41",x,y,9)
 poly("fff7ae",x,y-8,x+5,y,x,y+8,x-5,y)
 local a=x+13+math.sin(t*6)*3
 line("fff8bc",2,a-4,y-13,a+4,y-13)
 line("fff8bc",2,a,y-17,a,y-9)
end
return A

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
   for i=-1,1 do
    local a=i*23+(t*28)%23-12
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
return A

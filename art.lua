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
 box("8fb966",43,145,862,485,20)
 box("527850",49,151,850,472,12)
 for x=70,885,40 do
  for _,y in ipairs{148,618} do
   box("493c32",x-16,y,40,9,3)
   box("ce9255",x-16,y,39,6,2)
   box("f5c976",x-15,y,37,2)
   dot("554838",x-11,y+3,1.5)
  end
 end
 for i=1,66 do
  local x,y=A.pos(i)
  local c=({"79ac68","75a864","75ab69","7eb06d"})[rand:random(4)]
  box(c,x-37.5,y-37.5,75,75,3)
  col("e1ff9d",.24) g.rectangle("fill",x-36,y-37,72,1.4)
  for n=1,4 do
   local a,b=x+rand:random(-30,30),y+rand:random(-28,30)
   poly("508e57",a-5,b-6,a,b,a+3,b-8,a+3,b,a+7,b-3,a+4,b+2,a-3,b+1)
   poly("b3ce73",a,b,a+3,b-8,a+2,b)
  end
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
-- Item silhouettes use a dark rim and a cool highlight against warm timber.
function A.goods(j,n,x,y,z)
 g.push() g.translate(x,y) g.scale(z or 1)
 local edge="142437"
 local function bar(c,x,y,w,h) box(edge,x-1.4,y-1.4,w+2.8,h+2.8,1.8) box(c,x,y,w,h,1) end
 if j>3 then
  local wood="edac61"
  local blue="58c4d2"
  if n==1 then
   if j==4 or j==5 then
    for _,v in ipairs{-10,7} do bar(blue,v,1,4,13) end
    bar(wood,-14,-3,28,5)
    if j==4 then bar("ce7248",-13,-14,26,9) end
   elseif j==6 then
    g.rotate(.7) bar(wood,-2,-13,4,32)
    poly("a9e4ed",0,-21,-7,-6,7,-6)
   elseif j==7 or j==13 then
    bar(wood,-14,-14,28,29) bar("804231",-11,-11,22,23)
    if j==7 then box(gold,-11,-2,22,3) else box(gold,-1,-10,2,20) end
   elseif j==8 or j==11 then
    bar("bd6d40",-15,-10,30,23) bar(wood,-16,-12,32,8)
    bar(gold,-3,-5,6,8)
   elseif j==9 then
    bar(wood,-17,-4,34,14) box(blue,-15,-8,30,9,2) box("faf3df",-14,-9,8,8)
   elseif j==10 or j==12 then
    poly(wood,-20,-7,19,-7,11,7,-11,7)
    bar("9f5035",-11,6,22,3)
    if j==12 then poly("ffeed4",0,-20,0,-8,12,-8)
    else bar(blue,-16,11,32,2) end
   else
    bar(wood,-17,-7,34,14)
    if j==15 then bar("f5ddaa",-15,-15,30,11) end
    for _,v in ipairs{-10,10} do dot(edge,v,10,7) dot(gold,v,10,4) end
   end
  else
   local c=({"","e69c58","97b9d9","e38d52","59cdbb","9f98ef"})[n]
   local shape=(j-4)%4
   if shape==0 then bar(c,-12,-11,24,22)
   elseif shape==1 then dot(edge,0,0,16) dot(c,0,0,13)
   elseif shape==2 then poly(c,0,-18,15,-3,9,15,-9,15,-15,-3)
   else g.rotate(.72) bar(c,-11,-11,22,22) end
   for k=1,1+math.floor((j-4)/4) do box(edge,-7,-7+5*(k-1),14,3,1) end
  end
 elseif n==1 and j==1 then
  g.rotate(-.42)
  box(edge,-17,-10,34,20,7)
  box("aa5132",-15,-8,27,16,5)
  box("ef9451",-14,-7,26,4,2)
  box("78342b",-12,3,22,3,1)
  box("e6b170",-12,-1,9,1.6)
  dot(edge,10,0,10) dot("f7bc6a",10,0,8) dot("a95634",10,0,5.7)
  dot("ffdb8a",10,0,4.1) dot("bc643a",10,0,2)
 elseif n==1 and j==2 then
  g.rotate(-.27)
  for a=-1,1 do
   bar("b96736",-15,a*7-3,30,6)
   box("ffcf80",-15,a*7-3,26,3)
   box("ffedac",-13,a*7-3,18,1)
   box("ee9251",11,a*7-2,4,4)
  end
  for _,a in ipairs{-10,5} do box("284455",a,-11,4,22) box("71baca",a,-10,1.6,18) end
 elseif n==1 then
  for _,a in ipairs{-13,8} do
   bar("48bbcb",a,-3,5,17) box("a6f3ee",a,-1,1.6,12)
   box("db8d40",a,11,5,3)
  end
  bar("b3522c",-17,-7,34,7)
  poly(edge,-19,-6,-13,-15,13,-15,19,-6)
  poly("f59942",-16,-6,-12,-13,12,-13,16,-6)
  box("ffeaad",-16,-7,32,2)
  box("ffcb6e",-12,-12,24,2)
  box("9f4b2d",-6,-10,1,4) box("9f4b2d",6,-10,1,4)
  dot("ffe4a2",-12,-2,1.4) dot("ffe4a2",12,-2,1.4)
 elseif j==1 then
  local c=({"","ef865a","91aabc","485371","53e4d7","aa8fe0"})[n]
  for i=-1,1 do
   local u,v=i*9,math.abs(i)*9-6
   poly(edge,u-10,v+7,u-8,v-5,u+2,v-11,u+10,v-4,u+10,v+9,u-5,v+11)
   poly(c,u-8,v+5,u-6,v-4,u+2,v-9,u+8,v-3,u+6,v+6,u-4,v+8)
   poly("d1f5f3",u-6,v-4,u+2,v-9,u+4,v-5,u-3,v)
   col(edge,.4) g.polygon("fill",u-5,v+6,u+3,v,u+8,v-3,u+6,v+6,u-4,v+8)
  end
 elseif j==2 then
  local c=({"","f2a360","b0d5e5","7695c6","6ee3e3","ceb3fc"})[n]
  for i=0,1 do
   local v=4-11*i
   poly(edge,-19,v+8,-14,v-5,10,v-5,18,v+3,15,v+10,-16,v+10)
   poly(c,-16,v+6,-13,v-3,10,v-3,15,v+3,13,v+7,-15,v+7)
   box("f1ffff",-12,v-3,21,3)
   col(edge,.38) g.polygon("fill",-16,v+6,-14,v+1,7,v+1,13,v+7,-15,v+7)
  end
 elseif n==2 then
  g.rotate(.64) bar("dd9048",-3,-15,6,34)
  poly(edge,-10,-14,13,-18,18,-4,5,-1,-10,-6)
  poly("8ce3db",-8,-12,11,-16,15,-6,5,-4,-8,-7)
  poly("ecffef",8,-15,11,-16,15,-6,11,-5)
  box(gold,-4,-12,8,5)
 elseif n==3 then
  g.rotate(.65) bar("a9623d",-2,5,5,15)
  poly(edge,0,-23,6,-13,6,9,-6,9,-6,-13)
  poly("8bd7f4",0,-20,4,-12,4,8,-4,8,-4,-12)
  poly("e9fffa",0,-20,0,8,-4,8,-4,-12)
  bar(gold,-11,5,22,4) dot("e76443",0,7,3)
 elseif n==4 then
  for i=1,8 do g.rotate(math.pi/4) bar("93b5c3",-3,-18,6,8) end
  dot(edge,0,0,15) dot("9bc8cc",0,0,12) dot(edge,0,0,8) dot("ee9546",0,0,5)
 elseif n==5 then
  for i=1,4 do g.rotate(math.pi/2) for a=-2,2 do box(gold,a*5-1,-18,2.5,8) end end
  bar("138777",-13,-13,26,26) bar("2d395b",-8,-8,16,16)
  box("63efe0",-6,-5,11,3)
 else
  g.rotate(.53)
  for _,a in ipairs{-21,8} do
   bar("4978c8",a,-11,13,22)
   for h=-1,1 do box("90d5ed",a,h*6,13,1) end
   box("a6e7fc",a+6,-10,1,20)
  end
  bar("d4e5f0",-6,-8,12,16) box(gold,-6,0,12,5)
  poly("fef5c5",-8,-16,8,-16,0,-8)
 end
 g.pop()
end
function A.badge(j,n,x,y,r)
 dot("101d2b",x,y+2,r+2)
 dot("92ced0",x,y,r)
 dot("173145",x,y,r-2)
 A.goods(j,n,x,y,(r-3)/18)
end
function A.corners(x,y,w,h,t)
 col("ffdb74",.9+.1*math.sin(t*5)) g.setLineWidth(4)
 for _,a in ipairs{-1,1} do for _,b in ipairs{-1,1} do
  local u,v=x+a*w,y+b*h
  g.line(u-14*a,v,u,v,u,v-14*b)
 end end
end
function A.crate(x,y,z,count)
 g.push() g.translate(x,y) g.scale(z)
 shadow(2,25,34,9)
 box("273444",-33,-27,66,57,5)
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
 for _,a in ipairs{-30,24} do
  box("364654",a,-24,7,50,2)
  box("79939b",a,-23,4,47,2)
  for _,b in ipairs{-19,19} do dot("e5e5c0",a+3,b,1.6) end
 end
 if count>0 then
  box(ink,-22,13,44,12,3)
  for i=1,4 do box(i<=count and "91efb5" or "53626b",i*10-24,16,8,6,1) end
 end
 g.pop()
end
function A.machine(k,n,x,y,z,d,t,recipe)
 g.push() g.translate(x,y) g.scale(z or 1)
 shadow(2,21,34,11)
 if k==4 or k==5 then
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
  end
 else
  box("39464b",-32,13,64,17,5)
  for v=-2,2 do box("899697",v*12-5,18,11,9,2) end
  box("553a2a",-29,-12,58,37,3)
  for i=-2,2 do box("d79653",i*10-5,-9,9,30) end
  box("693d2a",-11,-5,22,29,3)
  for _,a in ipairs{-24,13} do box("4c3932",a,1,11,12) box("ffe28a",a+2,2,7,7) end
  if k==6 then
   A.crate(0,0,1,0)
  else
   if k==2 or n>1 then box(ink,12,-35,12,26) box("99a4a5",10,-36,16,6) end
   local c=({"87603f","ab4639","225d7e"})[k]
   local light=({"f5ba61","ff8460","53c8d7"})[k]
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
   if k==1 and n==1 then
    A.tree(-21,-7,.41,true)
   elseif k==2 then
    box("364454",-25,-35,8,15,2) box("a5bfbb",-27,-36,12,4,1)
   else
    box("313e53",-22,-32,15,12,2)
    box("ffdb89",-20,-30,11,7,1)
    box("774635",-16,-30,2,7)
   end
   A.badge(k==3 and (recipe or 3) or k,n,0,5,18)
  end
 end
 g.pop()
end
local function paintFace(id,x,y)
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
local function paintStall(x,y,shop,j,n,qty,listed,t)
 g.push() g.translate(x,y)
 shadow(3,29,65,14)
 box("473133",-60,-38,120,70,4)
 for a=-2,2 do box("91613b",a*22-10,-35,20,63) end
 for _,a in ipairs{-55,49} do box("e5ad65",a,-50,7,81,2) end
 if shop then
  box("382c31",-67,-54,134,87,6)
  for _,a in ipairs{-55,55} do dot("ecc377",a,-56,6) end
  box("aa6034",-62,-48,124,73,3)
  box("234655",-58,-47,116,51,3)
  box("376172",-54,-43,108,43,2)
  for i=-2,2 do
   box("e29c52",i*23-10,9,21,19,2)
  end
  box("ffe2a1",-65,-1,130,7,2)
  box("f3b561",-66,-55,132,7,2)
  for _,a in ipairs{-38,0,38} do
   col("e5ffff",.13) g.polygon("fill",a-6,-47,a+6,-47,a+16,-4,a-16,-4)
   box("fff6cc",a-6,-48,12,3,1)
  end
  if qty>0 then
   for k=1,math.min(3,qty) do A.goods(j,n,(k-(math.min(3,qty)+1)/2)*35,-20,.86) end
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
  if j>0 then A.badge(j,n,0,-15,22) end
 end
 g.pop()
end
local function paintPerson(x,y,phase,face,carry,n,guest)
 g.push() g.translate(x,y)
 local swing=math.sin(phase)
 local coat=guest and "9f4942" or "22667b"
 local light=guest and "ec8061" or "52c9c7"
 if guest=="seller" then coat="573d86" light="cb9af9"
 elseif guest=="porter" then coat="355842" light="95c660" end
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
 if guest=="seller" then
  box("462f69",-19,-66,38,13,6) box("bc85e7",-19,-58,38,6,3)
  dot("ffdb79",10,-59,4) box("fff1d3",-10,-28,20,14,3)
  poly("a84966",-7,-32,0,-29,-7,-25) poly("a84966",7,-32,0,-29,7,-25)
 elseif guest=="porter" then
  box("345449",-19,-67,38,17,6) box("91c45c",-20,-59,40,8,3)
  box("e7e9a8",-10,-58,20,3,1)
 elseif not guest then
  box("ffe184",-3,-68,6,16,2)
  box("374351",-7,-60,14,11,3) dot("fff9bd",0,-55,4)
 end
 if carry>0 then
  box("623f32",-17,-27,34,20,3) box("d58d48",-15,-24,30,14)
  A.goods(carry,n,0,-25,.86)
 end
 g.pop()
end
function A.location(i,x,y)
 g.push() g.translate(x,y)
 if i==1 then
  box("d77b46",-14,-13,7,23,1) box("ffce73",-15,-14,9,4,1)
  poly("72bfc3",-15,12,-15,-1,-4,-7,-4,-1,6,-7,6,-1,15,-7,15,12)
  for dx=-11,8,9 do box("244457",dx,3,5,6,1) end
 elseif i==2 then
  box("ce8954",-15,-5,30,17,2)
  poly("ffd47c",-18,-4,0,-15,18,-4,14,-2,0,-10,-14,-2)
  box("71412b",-10,-3,20,15,1)
  for n=0,2 do box("eab266",-8,n*5,16,3) end
 else
  box("ffdfa1",-14,-5,28,17,2) box("315669",-10,1,12,8) box("854634",5,1,6,11)
  box("d85140",-15,-12,30,6,2)
  for d=-2,2 do box(d%2==0 and "f37356" or "fff0c7",6*d-3,-8,6,8,2) end
 end
 g.pop()
end

function A.porter(s,M)
 local outbound=s.delivery>=2
 local src,dst,item
 if s.trip then src,dst,item=unpack(s.trip) end
 if not src then
  if s.page==2 then A.person(186,518,0,2,0,s.n,"porter") end
  return
 end
 local t=s.delivery%2
 local collecting=t<.65
 local returning=t>=M.dropTime
 if s.page~=(outbound and 2 or 1)+(collecting and 0 or 1) then return end
 local station=collecting and (outbound and M.racks[src] or src) or M.racks[dst]
 local x,y=A.pos(station)
 y=math.min(593,y+(s.page==1 and 52 or 82))
 local progress=collecting and t/.65 or returning and (t-M.dropTime)/(2-M.dropTime) or (M.dropTime-t)/(M.dropTime-.65)
 local px,py=x+(854-x)*progress,y+(578-y)*progress
 A.person(px,py,s.time*19,(collecting or returning) and 1 or 3,returning and 0 or item,s.n,"porter")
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
local function paintCoin(x,y)
 glow(x,y,47)
 dot("66380e",x,y+2,17) dot("ff9d27",x,y,16)
 dot("ffe28a",x,y-1,14) dot("e79121",x,y,11)
 dot("ffca41",x,y,9)
 poly("fff7ae",x,y-8,x+5,y,x,y+8,x-5,y)
end
local function sparkle(x,y,t)
 local a=x+13+math.sin(t*6)*3
 line("fff8bc",2,a-4,y-13,a+4,y-13)
 line("fff8bc",2,a,y-17,a,y-9)
end
function A.demolish(x,y)
 g.push() g.translate(x,y) g.rotate(.72)
 box("121f30",-7,-17,14,46,5)
 box("dd8046",-4,-15,8,41,3)
 box("ffd38b",-4,-15,3,38)
 box("192331",-25,-24,50,23,4)
 box("8eabba",-23,-22,46,18,3)
 box("d1e1d9",-22,-21,44,6,1)
 box("4b6277",-8,-23,16,20,2)
 box("f6c663",-6,-20,12,13,2)
 g.pop()
end
-- Background extensions are decorative and contain no playable tiles.
function A.scenery(inside)
 local rng=love.math.newRandomGenerator(317)
 if inside then
  box("20313a",0,0,440,680)
  for x=0,440,55 do
   for y=0,682,29 do
    box((x+y)%2==0 and "3d4242" or "434647",x+1,y+1,53,27,3)
    box("525252",x+4,y+2,47,2)
   end
  end
  for _,x in ipairs{48,217,386} do
   box("342929",x-13,0,26,680)
   box("814e37",x-8,0,16,680)
   box("b17c51",x-6,0,3,680)
   for _,y in ipairs{125,351,572} do lamp(x,y) end
   plant(x,603)
  end
  for _,x in ipairs{132,300} do
   box("3b2b29",x-61,131,122,426,5)
   box("5d3d2c",x-54,138,108,412,4)
   for row=0,5 do
    local y=196+row*66
    box("291f22",x-49,y-50,98,50)
    for n=0,8 do
     local h=rng:random(24,46)
     box(({"986041","39746f","a14f3b","b5884c","5d7382"})[rng:random(5)],x-45+n*10,y-h,9,h)
     box("d0a05a",x-45+n*10,y-h+4,9,2)
    end
    box("b17746",x-58,y,116,6)
   end
  end
 else
  box("316446",0,0,440,680)
  for row=0,19 do
   for i=0,10 do
    A.tree(i*45+rng:random(-10,10),row*38+rng:random(-10,10),.85+rng:random()*.7,i%3==0)
   end
  end
  local function path(y) return 207+56*math.sin(y*.012)+28*math.cos(y*.026) end
  for _,v in ipairs{{"204b42",69},{"a1b568",58},{"68b9b5",52},{"328491",47},{"286d80",34}} do
   for y=-10,700,5 do dot(v[1],path(y),y,v[2]) end
  end
  for a=1,88 do
   local y=rng:random(680)
   local x=path(y)+rng:random(-29,15)
   box("68bec0",x,y,rng:random(8,21),2,1)
   if a%3==0 then
    local u=path(y)+(a%2==1 and -55 or 55)
    dot("435b59",u,y,9) dot("869888",u,y-4,7) dot("b4bf9f",u-2,y-7,4)
   end
  end
 end
 col("0b202a",.18) g.rectangle("fill",0,0,440,680)
end
-- Build the shop sprites once, including all poses and portraits. Each tile
-- has transparent padding for linear filtering on non-integer screen scales.
local atlas,tiles,stalls
local poses=32
local tau=2*math.pi
local function blit(canvas,quad,x,y)
 local mode,alpha=g.getBlendMode()
 col("ffffff")
 g.setBlendMode("alpha","premultiplied")
 if quad then g.draw(canvas,quad,x,y,0,.5)
 else g.draw(canvas,x,y,0,.5) end
 g.setBlendMode(mode,alpha)
end
function A.prepareShop()
 atlas=g.newCanvas(1200,1220)
 tiles={} stalls={}
 g.push("all") g.origin() g.setCanvas(atlas) g.clear(0,0,0,0)
 g.scale(2)
 for i=0,42 do
  local x,y=(i%8)*75,math.floor(i/8)*85
  tiles[i]=g.newQuad(x*2,y*2,150,170,1200,1220)
  if i<poses then paintPerson(x+37,y+71,i*tau/poses,1,0,1,true)
  elseif i==32 then paintPerson(x+37,y+71,0,2,0,1,true)
  elseif i<=40 then paintFace(i-32,x+37,y+42)
  elseif i<=42 then paintPerson(x+37,y+71,0,i-39,0,1,"seller") end
 end
 tiles.coin=g.newQuad(0,1020,200,200,1200,1220)
 paintCoin(50,560)
 g.pop()
 for i=1,3 do stalls[i]={canvas=g.newCanvas(300,240)} end
end
function A.person(x,y,phase,face,carry,n,guest)
 if not atlas then return paintPerson(x,y,phase,face,carry,n,guest) end
 if guest==true then
  local i=face==1 and math.floor(phase*poses/tau+.5)%poses or 32
  blit(atlas,tiles[i],x-37,y-71)
 elseif guest=="seller" then blit(atlas,tiles[39+face],x-37,y-71)
 else paintPerson(x,y,phase,face,carry,n,guest) end
end
function A.face(id,x,y)
 if not atlas then return paintFace(id,x,y) end
 blit(atlas,tiles[32+id],x-37,y-42)
end
function A.coin(x,y,t)
 y=y+math.sin(t*4)*4
 if atlas then blit(atlas,tiles.coin,x-50,y-50) else paintCoin(x,y) end
 sparkle(x,y,t)
end
function A.stall(x,y,shop,j,n,qty,listed,index)
 if not shop or not stalls then return paintStall(x,y,shop,j,n,qty,listed) end
 local c=stalls[index]
 local count=math.min(qty,3)
 if c.item~=j or c.era~=n or c.count~=count or c.listed~=listed then
  g.push("all") g.origin() g.setCanvas(c.canvas) g.clear(0,0,0,0)
  g.scale(2) paintStall(75,70,true,j,n,count,listed)
  g.pop()
  c.item,c.era,c.count,c.listed=j,n,count,listed
 end
 blit(c.canvas,nil,x-75,y-70)
end
function A.bag(x,y,z)
 g.push() g.translate(x,y) g.scale(z)
 shadow(0,20,23,5)
 box("522f2b",-11,-25,22,15,6) box("d18a4a",-8,-22,16,10,4)
 box(ink,-23,-18,46,41,7) box("a55534",-20,-15,40,35,6)
 box("d17b42",-16,-9,32,26,4)
 box("71392d",-20,-14,40,19,5) box("efa453",-20,-16,40,17,5)
 box("ffd481",-16,-14,32,3,2)
 for _,d in ipairs{-10,10} do
  box("774031",d-3,-16,6,33,2) box(gold,d-5,-3,10,8,2) box("9e512e",d-2,-1,4,3)
 end
 g.pop()
end
function A.lock(x,y)
 box("617989",x-10,y-15,20,22,9)
 box("101d29",x-6,y-11,12,15,5)
 box("839aaa",x-14,y-2,28,20,4)
 dot(ink,x,y+6,3) box(ink,x-1,y+6,2,7)
end
function A.money(x,y,r)
 dot("8f491c",x,y+1,r+1)
 dot("ffdc76",x,y,r)
 dot("d78122",x,y,r*.79)
 dot("ffb52e",x,y,r*.61)
 poly("fff2ae",x,y-r*.58,x+r*.37,y,x,y+r*.58,x-r*.37,y)
end
function A.watch(x,y,elapsed)
 dot("754528",x,y+2,16)
 dot("f4b957",x,y,16)
 dot("fff2c7",x,y,13)
 for i=0,3 do
  local a=i*math.pi/2
  dot("966a43",x+10.5*math.cos(a),y+10.5*math.sin(a),1.2)
 end
 local function hand(turn,length)
  local a=turn*2*math.pi
  line("223749",2.4,x,y,x+length*math.sin(a),y-length*math.cos(a))
 end
 hand(elapsed*2,6) hand(elapsed*24,9)
 dot("cf633c",x,y,2.4)
end
function A.stat(i,x,y)
 g.push() g.translate(x,y)
 dot("162b39",0,1,24)
 if i==1 then
  line("ffe6aa",3,-7,-3,-7,-9,0,-14,7,-9,7,-3)
  box("359576",-14,-5,28,19,3) box("83e6b2",-14,-6,28,5,2)
  line("fff4c6",3,-6,5,-2,9,6,2)
 elseif i==2 then
  poly("efad58",-15,-8,0,-15,15,-8,0,0)
  poly("cb763e",-15,-8,0,0,0,16,-15,8)
  poly("f69450",0,0,15,-8,15,8,0,16)
  poly("fff0ad",-10,-11,-5,-13,10,-5,5,-2)
  poly("ffe7a3",5,-2,10,-5,10,2,5,5)
 elseif i==3 then
  box("ad6238",-15,-5,28,18,2)
  box("f5ba6c",-16,-6,30,5,1)
  poly("ffdc95",-16,-6,-11,-13,1,-13,-3,-6)
  poly("e99955",1,-13,10,-13,14,-6,5,-6)
  dot("b7443b",9,8,10) line("fff1dc",3,5,4,13,12) line("fff1dc",3,13,4,5,12)
 else
  poly("ffc65d",-15,-12,-2,-14,14,2,1,15,-15,0)
  dot("304456",-8,-7,3)
  line("a64b2b",3,-3,5,5,-3)
  line("a64b2b",3,-2,-3,5,-3,5,4)
 end
 g.pop()
end
return A

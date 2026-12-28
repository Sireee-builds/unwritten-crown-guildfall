extends "res://prologue.gd"

# Paint the village from the horizon forward. Coordinates for the chimneys and
# windows are in the original 1536 x 864 paintings, before scaling/parallax.
const WINDOWS=[Vector2(147,741),Vector2(262,740),Vector2(292,611),Vector2(317,739),
 Vector2(513,752),Vector2(601,706),Vector2(601,755),Vector2(698,737),
 Vector2(912,725),Vector2(937,726),Vector2(1065,701),Vector2(1307,667),
 Vector2(1309,746),Vector2(1478,747)]
var breeze=Vector2.ZERO

func animate_view(dt):
 var target=(get_local_mouse_position()-Vector2(800,450))/Vector2(800,450)
 breeze=breeze.lerp(target.clamp(Vector2(-1,-1),Vector2.ONE),1-exp(-dt*3.8))

func village_light(p,size,power):
 image_at("codex/menu_anim/window_glow",p.x,p.y,size,size,Color(1,.9,.72,power))

func sky_lights(offset):
 if music_choice==3:
  aura(Vector2(395,308)+offset,335,308,Color(1,.85,.68,.45))
  return
 for i in 89:
  var p=Vector2(40+fposmod(231.79*i,1520),24+fposmod(72.62*i+sin(i)*97,307))+offset
  var blink=(.5+.5*sin(age*(.6+i%4*.22)+i))*clampf((383-p.y)/200,0,1)
  var light=Color(1,.92,.79,.28+.69*blink)
  draw_circle(p,1+(i%3)*.43,light)
  if i%6==0:
   aura(p,10,10,Color(1,.75,.51,.24*blink))
   draw_line(p-Vector2(0,5),p+Vector2(0,5),light,1.2)
   draw_line(p-Vector2(4,0),p+Vector2(4,0),light,1.2)
 if music_choice==1:
  var moon=Vector2(417,224)+offset
  aura(moon,188,188,Color(.55,.85,1,.42))
  draw_circle(moon,48,Color("f3f6ff"),true,-1,true)
  for crater in [Vector3(-23,7,11),Vector3(19,22,12),Vector3(27,7,6),Vector3(-12,-21,7)]:
   draw_circle(moon+Vector2(crater.x,crater.y),crater.z,Color("bedcff70"))
 var comet=fposmod(age+7.75,11.4)
 if comet<1.3:
  var tip=Vector2(1260-288*comet,31+150*comet)+offset
  var fade=sin(PI*comet/1.3)
  for i in 20:
   var pt=tip+Vector2(6,-3.125)*i
   draw_line(pt,pt+Vector2(6,-3.125),Color(1,.8,.59,fade*(1-i/20.0)),2.5-i*.09,true)
  aura(tip,15,15,Color(1,.61,.29,.74*fade))
  draw_circle(tip,3,Color(1,1,.86,fade))

func lantern_sky(offset):
 for i in 13:
  var p=Vector2(88+fposmod(i*331,1410)+sin(age*.68+i)*14,545-fposmod(i*137+age*(7+i%5),628))+offset
  var r=5+i%4*2
  village_light(p,10*r,.82)
  bevel(Rect2(p-Vector2(r,r*1.29),Vector2(r*2,r*2.58)),r*.54,Color("ff8c35"),Color("fc5c27"),1.3)
  draw_rect(Rect2(p.x-r*.56,p.y-r*.67,r*1.12,r*1.62),Color("ffe799"))
  draw_rect(Rect2(p.x-r*.55,p.y+r*1.22,r*1.1,3),Color("6f2c26"))

func evening_sky(offset):
 var sky=["ffcfcd","658fff","cc79ac","ffd7f6"][music_choice]
 image_at("codex/menu/sky",800+offset.x,379+offset.y,1664,936,Color(sky))
 if music_choice==0:
  fade_rect(Rect2(0,190,1600,350),"dc415300","ff8c3991")
 elif music_choice==1:
  fade_rect(Rect2(0,145,1600,415),"08246104","264da5d8")
 elif music_choice==2:
  fade_rect(Rect2(0,235,1600,315),"a8113400","ec3725af")
 else:
  fade_rect(Rect2(0,0,1600,563),"357fcea6","ffd6b6bd")
 sky_lights(offset)
 var cloud=Color(["ffd5da91","8faaff8c","ff93cc9d","fffdf1c9"][music_choice])
 image_at("codex/menu_anim/cloud_1",170+118*sin(age*.069)+offset.x,218+offset.y,564,187,cloud)
 image_at("codex/menu_anim/cloud_0",1300+109*cos(age*.052)+offset.x,216+offset.y,478,165,cloud)
 if music_choice==2:lantern_sky(offset)
 var flock=Vector2(fposmod(229+age*48,2300)-156,235+41*sin(age*.39))+offset
 draw_texture_rect_region(tex("codex/menu_anim/birds"),Rect2(flock,Vector2(94,94)),Rect2(int(age*5)%4*128,0,128,128),Color(.34,.27,.36,.9))

func village_smoke(point,n):
 for j in 2:
  var t=fposmod(age*.32+n*.61+j*.5,1.0)
  var p=point+Vector2(8+26*t+sin(age*1.2+n)*6*t,-8-70*t)
  var size=43+42*t
  draw_texture_rect_region(tex("codex/menu_anim/menu_smoke"),Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(int(t*4)*128,0,128,128),Color(.94,.84,.97,.44*sin(t*PI)))

func falling_leaves(offset):
 for i in 21:
  var p=Vector2(fposmod(107+i*361+age*(9+i%5*5)+51*sin(age*.83+i),1790)-95,fposmod(126*i+age*(34+i%6*9),1015)-70)+offset
  if p.x>548 and p.x<1052 and p.y<764:continue
  if music_choice==3:
   draw_circle(p,3+i%3,Color("ffd7eddf"))
   draw_circle(p+Vector2(3,2),2,Color("f58eba"))
  else:
   var size=21+i%4*6
   var tint=Color(.62,.67,1,.68) if music_choice==1 else Color(1.58,1.3,.93,.92)
   draw_texture_rect_region(tex("codex/menu_anim/leaf"),Rect2(p,Vector2(size,size)),Rect2((int(age*3.5)+i)%4*48,0,48,48),tint)
 for i in 38:
  var p=Vector2(fposmod(i*217,1580)+16*cos(age*.55+i),551+fposmod(i*107,331)+14*sin(age*.84+i))+offset
  var light=.47+.4*sin(age*1.73+i*3.57)
  aura(p,13,13,Color(1,.69,.13,light*.57))
  draw_circle(p,1.3+i%2*.78,Color(1,1,.69,light))

func willowbrook():
 var drift=Vector2(3*sin(age*.14),1.4*sin(age*.21))-breeze*Vector2(9,5)
 evening_sky(drift*.18)
 var hue=Color(["fff4ff","93afff","ffbbba","fffef5"][music_choice])
 image_at("codex/menu/layers/mountains",800+drift.x*.47,388+drift.y*.47,1648,927,hue)
 var keep=Vector2(778,365)+drift*.76
 image_at("codex/menu/layers/castle",keep.x,keep.y,1706,960,hue*Color(1.22,1.17,1.06))
 village_light(keep+Vector2(597,110),126,.52+.08*sin(age*2.5))
 var center=Vector2(800,438)+drift
 var factor=1696.0/1536
 image_at("codex/menu/layers/village",center.x,center.y,1696,954,hue*Color(1.24,1.16,1.06))
 var origin=center-Vector2(848,477)
 for i in WINDOWS.size():
  var pos_lamp=origin+WINDOWS[i]*factor
  village_light(pos_lamp,142 if i<4 or i>=11 else 82,.39+.09*sin(age*2+i)+.04*sin(age*5.3+i*.7))
 village_smoke(origin+Vector2(536,632)*factor,0)
 village_smoke(origin+Vector2(856,688)*factor,1)
 village_smoke(origin+Vector2(1109,623)*factor,2)
 var front=Vector2(800,450)+drift*1.65
 var trees="trees" if music_choice in [1,3] else "autumn"
 image_at("codex/menu/layers/"+trees,front.x,front.y,1664,936,hue)
 falling_leaves(drift*1.96)
 fade_rect(Rect2(0,762,1600,138),"0d061100","080611bf")

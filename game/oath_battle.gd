extends "res://combat.gd"

# The cinematic encounter keeps its own units. Neither damage nor temporary levels enter a save.
const ORDER=[4,6,5,7]
const OATH_LEVEL=[54,52,53,51]
const STATIONS=[Vector2(550,600),Vector2(1030,521),Vector2(304,393),Vector2(1238,619)]
const CROWN_AT=Vector2(800,474)
const MAX_CROWN=36000.0
const OPENING_HP=[2280,1560,1320,1380]
const ROTATION=[["shield_bash","challenge","attack","lions_bastion","shield_wall"],["poisoned_blades","shadow_step","attack","smoke","thousand_cuts"],["gust","storm_cloud","attack","eye_of_the_storm","chain_spark"],["attack","mend","attack","dawnlight","circle_of_light"]]
const EXCHANGE=[[.32,2,0],[.94,0,0],[1.49,1,0],[2.42,3,0],[3.06,0,1],[3.8,1,1],[4.15,2,1],[5.3,3,1],[6.18,1,2],[6.69,0,2],[7.02,2,2],[7.49,3,2],[8.14,0,4],[8.14,1,4],[8.14,2,4],[8.14,3,4],[10.27,2,3],[10.56,1,3],[10.9,0,3],[11.12,3,3]]
var oath_party=[]
var duel_t=0.0
var crown_hp=MAX_CROWN
var trailing=MAX_CROWN
var crown_flash=0.0
var casting=""
var cast_time=0.0
var cast_slot=0
var cast_hit=false
var rally=0
var duel_floats=[]
var hit_stop=0.0
var allies_cast=0
var crown_cast=0
var strike_counts=0
var duel_freeze=false
func setup_oath():
 duel_t=0
 crown_hp=MAX_CROWN
 trailing=crown_hp
 crown_flash=0
 casting=""
 rally=0
 duel_freeze=false
 allies_cast=0
 crown_cast=0
 strike_counts=0
 oath_party=[]
 duel_floats=[]
 for j in 4:
  var a=init_unit(ORDER[j],"",STATIONS[j],OPENING_HP[j],0,0)
  a.phase=0.0
  a.move=""
  a.charge=[.42,.76,.18,.92][j]
  a.hit=false
  oath_party.append(a)
func duel_text(p,s,col,fs=30):
 duel_floats.append([p,s,col,fs,1.12])
func issue_order(slot):
 if slot<0 or slot>3 or duel_freeze:return
 rally=slot
 var a=oath_party[slot]
 if a.charge>=.99 and a.hp>0 and a.phase<=0:
  launch_action(slot,4 if slot==1 else 3)
  a.charge=0
func launch_action(slot,idx):
 var a=oath_party[slot]
 if a.hp<=0 or a.phase>.55:return
 a.move=ROTATION[slot][idx]
 a.phase=1.38 if idx==4 else 1.08
 a.dur=a.phase
 a.hit=false
 if idx!=2:allies_cast+=1
 if idx==3:a.charge=0
 if idx==4 and slot==0 or slot==rally and idx==0:say(a.id,"cry_1")
 if slot==3 and idx!=0 and idx!=2:snd("heal",-17)
 elif slot==2:snd("cast",-15)
 elif slot==1:snd("swing_3",-16)
 elif slot==0:snd("equip" if idx==4 else "slam",-18)
func oath_hit(j):
 var a=oath_party[j]
 var code=a.move
 if code in ["shield_wall","lions_bastion","challenge","smoke"]:
  for f in oath_party:
   if code=="lions_bastion" or code=="shield_wall" or a==f:f.guard=2.3
  return
 if code in ["mend","circle_of_light","dawnlight"]:
  var low=oath_party[0]
  for b in oath_party:
   if b.hp/b.maxhp<low.hp/low.maxhp:low=b
  for b in oath_party:
   if code=="mend" and b!=low:continue
   var restored=minf(b.maxhp-b.hp,348 if code!="dawnlight" else 471)
   b.hp+=restored
   if restored>0 and (b==low or b==a):duel_text(b.p-Vector2(0,196),"+"+as_number(restored),GREEN,27)
  return
 var dmg={"chain_spark":642,"thousand_cuts":1284,"shield_bash":391,"gust":428,"eye_of_the_storm":1076,"storm_cloud":665,"shadow_step":550,"poisoned_blades":458}.get(code,288)
 if j==rally and code=="attack":dmg+=84
 crown_hp=maxf(1,crown_hp-dmg)
 crown_flash=.16
 strike_counts+=1
 var crit=dmg>860
 duel_text(Vector2([732,953,691,909][j],230+(strike_counts%3)*15),as_number(dmg),GOLD if crit else (Color("aceeff") if j==2 else LIGHT),42 if crit else 30)
 if crit:snd("shockwave",-14)
func crown_spell(code,slot):
 casting=code
 cast_time=0.0
 cast_slot=slot
 cast_hit=false
 crown_cast+=1
 snd("portal" if code=="ultimate" else "cast",-15)
func crown_impact():
 for j in 4:
  if casting=="throw" and j!=cast_slot:continue
  var a=oath_party[j]
  var hit=[412,306,245,248][j] if casting=="ultimate" else (354 if casting=="throw" else 144)
  if a.guard>0:hit=roundi(hit*.32)
  if j==rally:hit=roundi(hit*.83)
  var loss=mini(hit,int(a.hp))
  a.hp-=loss
  if loss>0:
   a.flash=.23
   duel_text(a.p-Vector2(0,169),"-"+str(loss),RED,24)
 if casting=="channel":
  var stolen=minf(MAX_CROWN-crown_hp,416.0)
  crown_hp+=stolen
  duel_text(Vector2(800,230),"+"+str(roundi(stolen)),GREEN)
 snd("player_hurt",-15)
func oath_step(delta):
 var old=duel_t
 duel_t+=delta
 for n in duel_floats:n[4]-=delta
 duel_floats=duel_floats.filter(func(n):return n[4]>0)
 for cycle in 5:
  var t=cycle*12.0
  if old>=t+12 or duel_t<t:continue
  for e in EXCHANGE:
   if old<t+e[0] and duel_t>=t+e[0]:
    var idx=e[2]
    if idx==3 and cycle%2==0:idx=0 if e[1]!=3 else 1
    if idx==3 and oath_party[e[1]].charge<.99:idx=2
    launch_action(e[1],idx)
  for e in [[.18,"throw"],[2.65,"raise"],[5.35,"channel"],[7.72,"ultimate"],[10.28,"throw"]]:
   if old<t+e[0] and duel_t>=t+e[0]:crown_spell(e[1],(cycle+int(e[0]/3))%4)
 if casting!="":
  cast_time+=delta
  if cast_time>1.42 and not cast_hit:
   cast_hit=true
   crown_impact()
  if cast_time>=2.06:casting=""
 crown_flash=maxf(0,crown_flash-delta)
 trailing=maxf(crown_hp,trailing-delta*875)
 for j in 4:
  var a=oath_party[j]
  a.guard=maxf(0,a.guard-delta)
  a.flash=maxf(0,a.flash-delta)
  a.charge=minf(1,a.charge+delta/(9.0 if j==rally else 15.0))
  a.phase=maxf(0,a.phase-delta)
  var f=1-a.phase/a.dur
  if a.phase>0 and f>.46 and not a.hit:
   a.hit=true
   oath_hit(j)
  var dest=STATIONS[j]
  var distance=0.0
  if a.phase>0 and a.hp>0:
   if j==0 and a.move in ["shield_bash","attack"]:distance=165.0
   if j==1 and a.move in ["attack","poisoned_blades","shadow_step"]:distance=142
   if j>1 and a.move=="attack":distance=36
  if a.phase<=0:a.move=""
  var motion=sin(f*PI)*distance
  a.p=dest+dest.direction_to(CROWN_AT)*motion
  if a.move=="shadow_step":a.p.y-=sin(f*PI)*68
  if a.flash>.0:a.p+=CROWN_AT.direction_to(dest)*a.flash*92
# Long cloaks cover one foot on many frames. Keep the lower shoe anchored to the
# same tile as the idle frame, even when the actor changes between atlas sheets.
func oath_contact(p,radius,opacity=1.0):
 oval(p+Vector2(4,1),radius*1.16,radius*.25,Color(.04,.02,.08,.19*opacity))
 oval(p,radius*.91,radius*.19,Color(.03,.02,.08,.33*opacity))
 oval(p-Vector2(0,1),radius*.59,radius*.12,Color(.03,.01,.05,.43*opacity))

func royal_actor(sage,p,scale_factor,facing,pose="",progress=0.0,tint=Color.WHITE,clock_time=0.0):
 var kind="sage50_boy" if sage else "sovereign50_boy"
 var key="base" if pose in ["","walk"] else "skill_"+pose
 var image=tex("hero/"+kind+"/"+key)
 var east=facing!=0
 var row=2 if east else 0
 var width=160 if key=="base" else 256
 var frame=clampi(int(progress*8),0,7)
 var foot=243
 if key=="base":
  frame=8+int(clock_time*10)%8 if pose=="walk" else int(clock_time*5)%8
 elif not sage and pose=="ultimate":
  foot=([240,240,240,240,240,244,243,243] if east else [245,245,237,236,243,243,243,243])[frame]
 oath_contact(p,(54 if east else 67)*scale_factor,tint.a)
 sprite(image,[frame*width,row*256,width,256,-width*.5,-foot],p,scale_factor,facing<0,tint)

func oath_guildmate(id,p,dir,action,progress,scale_factor,tint=Color.WHITE):
 var anim=art.people[rules.heroes[id]][action].at
 var face="east" if absf(dir.x)>.55 else ("north" if dir.y<0 else "south")
 if action=="walk" and absf(dir.x)>.3 and absf(dir.y)>.3:
  face="north-east" if dir.y<0 else "south-east"
 if not anim.has(face):face="east" if anim.has("east") else "south"
 var frames=anim[face]
 var clock_value=duel_t if screen=="intro" and action=="stand" and p in STATIONS else age
 var j=int((clock_value+id)*(11 if action=="walk" else 4))%frames.size() if progress<0 else clampi(int(progress*frames.size()),0,frames.size()-1)
 var frame=frames[j]
 var correction=(frame[3]+frame[5]-1)*scale_factor
 sprite(tex("guild/"+rules.heroes[id]),frame,p-Vector2(0,correction),scale_factor,dir.x<0,tint)

func crown_floor():
 var p=CROWN_AT
 aura(p,314,125,Color("e9146570"))
 var img=tex("fx/soul_circle")
 draw_texture_rect_region(img,Rect2(612,379,376,162),Rect2((int(duel_t*8)%22)*180,0,180,116),Color(1,1,1,.84))
 draw_set_transform(p,0,Vector2(1,.34))
 for r in [185,193,224]:draw_arc(Vector2.ZERO,r,0,TAU,78,Color("ff60b5ce"),2.4,true)
 draw_set_transform(Vector2.ZERO)
 for i in 32:
  var a=duel_t*.5+i*PI/16
  jewel(p.x+208*cos(a),p.y+70*sin(a),5.4 if i%4==0 else 2.3,Color("ff9cbb"))
func draw_cast():
 if casting=="":return
 var t=cast_time
 var main=Vector2(800,318)
 for j in 4:
  if casting=="throw" and cast_slot!=j:continue
  var p=oath_party[j].p
  var toward=CROWN_AT.direction_to(p)
  var to=p-Vector2(0,81)-toward*65.0
  if t<1.42:
   if casting in ["raise","ultimate"]:ring(p,102-32*t,Color("ff4c7580"))
   var f=clampf((t-.62)/.8,0,1)
   if f<=0:continue
   var loc=main.lerp(to,f)-Vector2(0,95*sin(f*PI))
   if casting=="channel":loc=to.lerp(main,f)
   aura(loc,60,70,Color("79ffb293"))
   image_at("fx/soul_skull",loc.x,loc.y,62)
  else:
   var src="fx/reaper" if casting=="raise" else "fx/soul_burst"
   var w=122 if casting=="ultimate" else 103
   draw_texture_rect_region(tex(src),Rect2(to-Vector2(w,w)*.5,Vector2(w,w)),Rect2(mini(16,int((t-1.42)*26))*192,0,192,192),Color(1,1,1,.58*(1-smoothstep(1.64,2.06,t))))
func oath_sprite_fx(k,p,w,f,angle=0.0,flip=false):
 var frames=art.fx[k].at
 var fr=frames[clampi(int(f*frames.size()),0,frames.size()-1)]
 if fr[2]<2:return
 var h=w*fr[3]/fr[2]
 draw_set_transform(p,angle,Vector2(-1 if flip else 1,1))
 draw_texture_rect_region(tex("guild/fx/"+k),Rect2(-w/2,-h/2,w,h),Rect2(fr[0],fr[1],fr[2],fr[3]))
 draw_set_transform(Vector2.ZERO)
func draw_oath_ally(j):
 var a=oath_party[j]
 var p=a.p
 var phase=1.0-a.phase/a.dur
 var act=a.move
 var fxphase=clampf(phase,.04,.95)
 var pose="ultimate" if act==KIT[a.id][3] else act
 if pose=="":pose="stand"
 oath_contact(p,68 if j<2 else 54)
 if a.hp<=0:
  oath_guildmate(a.id,p,Vector2.DOWN,"kneel",.98,1.2)
  return
 if rally==j:
  ring(p,95,GOLD)
  crest_arrow(p-Vector2(0,165 if act=="shield_wall" else 218))
 if act in ["mend","circle_of_light","dawnlight"]:
  aura(p,199,94,Color("ffc31672"))
  oath_sprite_fx(act,p-Vector2(0,9),258,fxphase)
 var tint=Color(1.6,.64,.62) if a.flash>0 else Color.WHITE
 oath_guildmate(a.id,p,Vector2.LEFT if j in [1,3] else Vector2.RIGHT,pose,phase if act!="" else -1,[1.22,1.24,1.19,1.16][j],tint)
 if act=="":return
 if act=="chain_spark":
  var start=p+Vector2(83,-86)
  var end=Vector2(731,333)
  aura(start,86,86,Color("509affbd"))
  aura(end,73,73,Color("489affab"))
  oath_sprite_fx("spark_node",start,93,fxphase)
  for i in 2:
   var mid=start.lerp(end,.25+.5*i)
   aura(mid,139,46,Color("4e9cff9e"))
   oath_sprite_fx("spark_bolt",mid,194,fposmod(fxphase+i*.22,1.0),.073)
  oath_sprite_fx("spark_node",end,88,fxphase)
 elif act=="shield_wall":oath_sprite_fx(act,p+Vector2(110,-78),161,fxphase)
 elif act=="thousand_cuts":
  oath_sprite_fx(act,p-Vector2(68,76),274,fxphase,0,true)
 elif act in ["mend","circle_of_light","dawnlight"]:
  aura(p-Vector2(45,135),69,69,Color("ffd138bf"))
  oath_sprite_fx("cold_star",p-Vector2(45,135),55,fxphase)
 elif act=="attack":
  if j>=2:
   var start=p-Vector2(0,91)
   oath_sprite_fx("spark_bolt" if j==2 else "cold_star",start.lerp(Vector2(800,336),phase),125,fxphase,(Vector2(800,336)-start).angle())
  else:oath_sprite_fx("shield_bash",p.lerp(CROWN_AT,.55)-Vector2(0,65),113,fxphase)
 else:
  var spot=p-Vector2(0,70) if act in ["smoke","challenge","lions_bastion"] else Vector2(800,358)
  oath_sprite_fx(act,spot,364 if pose=="ultimate" else 211,fxphase)
func oath_battle_draw():
 bg("throne")
 crown_floor()
 # Curses strike the edge of the formation behind the silhouettes.
 draw_cast()
 draw_oath_ally(2)
 var t=cast_time/2.06
 var pose=casting
 if pose=="ultimate" and t>.27 and t<.7:t=.56
 royal_actor(false,CROWN_AT,1.25,0,pose,t,Color(1.45,.75,.76) if crown_flash>0 else Color.WHITE,duel_t)
 for j in [0,1,3]:draw_oath_ally(j)
 for n in duel_floats:
  ink(n[1],n[0]-Vector2(0,49*(1.12-n[4])),n[3],n[2],n[3]>40,5)
 fade_rect(Rect2(0,659,1600,241),"08031300","050412fd")
 crown_meter(crown_hp/MAX_CROWN,trailing/MAX_CROWN)
 for j in 4:
  var a=oath_party[j]
  party_portrait(j,4,a.id,OATH_LEVEL[j],a.hp,a.maxhp,a.charge,rally==j,["rally",j])
 btn("Skip intro",1462,49,218,["skip_intro"],false,48,18)
 if duel_t<4.5 and not duel_freeze:ink("Select a hero with 1–4 or a portrait. Tap when charged to use an ultimate.",Vector2(800,678),18,LIGHT)
 if duel_freeze:ink("Paused   •   Space to resume",Vector2(800,685),23,LIGHT)

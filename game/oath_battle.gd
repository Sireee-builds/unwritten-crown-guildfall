extends "res://combat.gd"

# The cinematic encounter keeps its own units. Neither damage nor temporary levels enter a save.
const ORDER=[4,6,5,7]
const OATH_LEVEL=[54,52,53,51]
const STATIONS=[Vector2(550,600),Vector2(1030,521),Vector2(304,393),Vector2(1238,619)]
const CROWN_AT=Vector2(800,474)
const MAX_CROWN=46500.0
const OPENING_HP=[2280,1560,1320,1380]
const ROTATION=[["shield_bash","challenge","attack","lions_bastion","shield_wall"],["poisoned_blades","shadow_step","attack","smoke","thousand_cuts"],["gust","storm_cloud","attack","eye_of_the_storm","chain_spark"],["attack","mend","attack","dawnlight","circle_of_light"]]
# A twelve-second phrase of alternating strikes. The quartet regroups for
# the volley, then takes different lanes for the next pass.
const EXCHANGE=[
 [.32,2,0],[.94,0,0],[1.49,1,0],[1.93,2,2],[2.42,3,0],
 [3.06,0,1],[3.8,1,1],[4.15,2,1],[4.58,0,2],[5.05,1,2],
 [5.3,3,1],[6.18,1,2],[6.69,0,2],[7.02,2,2],[7.49,3,2],
 [8.14,0,4],[8.14,1,4],[8.14,2,4],[8.14,3,4],
 [10.27,2,3],[10.56,1,3],[10.9,0,3],[11.12,3,3]
]
const OATH_LANES=[
 [Vector2(523,542),Vector2(511,411),Vector2(569,625),Vector2(456,558)],
 [Vector2(1086,408),Vector2(1028,561),Vector2(1135,501),Vector2(1046,374)],
 [Vector2(320,427),Vector2(235,560),Vector2(396,373),Vector2(277,477)],
 [Vector2(1291,592),Vector2(1381,469),Vector2(1250,385),Vector2(1347,535)]
]
const STRIKE_MOVES=["shield_bash","attack","poisoned_blades","shadow_step","thousand_cuts"]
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
 for j in 4:
  var a=init_unit(ORDER[j],"",STATIONS[j],OPENING_HP[j],0,0)
  a.phase=0.0
  a.move=""
  a.charge=[.42,.76,.18,.92][j]
  a.hit=false
  oath_party.append(a)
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
  return
 var dmg={"chain_spark":642,"thousand_cuts":1284,"shield_bash":391,"gust":428,"eye_of_the_storm":1076,"storm_cloud":665,"shadow_step":550,"poisoned_blades":458}.get(code,288)
 if j==rally and code=="attack":dmg+=84
 crown_hp=maxf(1,crown_hp-dmg)
 crown_flash=.16
 strike_counts+=1
 if dmg>860:snd("shockwave",-14)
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
 if casting=="channel":
  var stolen=minf(MAX_CROWN-crown_hp,416.0)
  crown_hp+=stolen
 snd("player_hurt",-15)
func oath_footwork(j,delta):
 var a=oath_party[j]
 a.walk=false
 if a.hp<=0:return
 var beat=fposmod(duel_t,12.0)
 var cycle=floori(duel_t/12.0)
 var side=-1 if j==0 or j==2 else 1
 if a.phase>0:
  # Let the attack animation carry the last step. Once the weapon hits,
  # plant the feet until the recovery finishes, including for manual orders.
  if j<2 and a.move in STRIKE_MOVES and not a.hit:
   var depth=[57,-20,87,17][(cycle+j+int(beat/3.0))%4]
   var target=CROWN_AT+Vector2(side*(122 if j==1 else 132),depth)
   a.p=a.p.move_toward(target,delta*(860 if a.move=="shadow_step" else 680))
  return
 a.move=""
 var leg=0 if beat<1.8 else (1 if beat<4.75 else (2 if beat<7.0 else 3))
 var goal=OATH_LANES[j][(cycle+leg)%4]
 # Break away from the drain, fan out to cover the casters, then close again.
 if beat>=7.0 and beat<9.5:goal=STATIONS[j]
 elif beat>9.5 and beat<11.4:goal=OATH_LANES[j][cycle%4]
 elif j<2 and (beat<1.62 or (beat>=5.92 and beat<7.0)):
  goal=CROWN_AT+Vector2(side*189,64 if (cycle+j)%2==0 else -35)
 elif j<2 and beat>=4.75 and beat<5.92:
  goal=CROWN_AT+Vector2(side*314,119 if j==0 else -84)
 if casting=="throw" and cast_slot==j and not cast_hit and cast_time>.55:
  goal.y=380 if goal.y>505 else 605
 var pace=[264,363,231,240][j]
 var next=a.p.move_toward(goal,pace*delta)
 if not a.p.is_equal_approx(next):
  a.walk=true
  a.dir=a.p.direction_to(next)
  a.p=next

func oath_step(delta):
 var old=duel_t
 duel_t+=delta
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
  oath_footwork(j,delta)
  if a.phase>0 and f>.46 and not a.hit:
   a.hit=true
   oath_hit(j)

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

func oath_guildmate(id,p,dir,action,progress,scale_factor,tint=Color.WHITE,battle=false):
 var anim=art.people[rules.heroes[id]][action].at
 var face="east" if absf(dir.x)>.55 else ("north" if dir.y<0 else "south")
 if action=="walk" and absf(dir.x)>.3 and absf(dir.y)>.3:
  face="north-east" if dir.y<0 else "south-east"
 if not anim.has(face):face="east" if anim.has("east") else "south"
 var frames=anim[face]
 var clock_value=duel_t if battle else age
 var j=int((clock_value+id)*(11 if action=="walk" else 4))%frames.size() if progress<0 else clampi(int(progress*frames.size()),0,frames.size()-1)
 var frame=frames[j]
 var correction=(frame[3]+frame[5]-1)*scale_factor
 sprite(tex("guild/"+rules.heroes[id]),frame,p-Vector2(0,correction),scale_factor,dir.x<0,tint)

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
 if pose=="":pose="walk" if a.walk else "stand"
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
 var facing=a.dir if a.walk else (Vector2.LEFT if j in [1,3] else Vector2.RIGHT)
 oath_guildmate(a.id,p,facing,pose,phase if act!="" else -1,[1.22,1.24,1.19,1.16][j],tint,true)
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
   oath_sprite_fx("spark_bolt",mid,start.distance_to(end)*.54,fposmod(fxphase+i*.22,1.0),start.angle_to_point(end))
  oath_sprite_fx("spark_node",end,88,fxphase)
 elif act=="shield_wall":oath_sprite_fx(act,p+Vector2(110,-78),161,fxphase)
 elif act=="shadow_step":
  # Nyra's blade crosses the target at impact. Don't place the field
  # version's flame sprite on the Sovereign.
  if phase>.25 and phase<.7:
   var sweep=(phase-.25)/.45
   var blade=p.lerp(CROWN_AT,.24+.69*sweep)-Vector2(0,44+82*sweep)
   oath_sprite_fx("cleave",blade,154,sweep,-.59,true)
 elif act=="storm_cloud":
  oath_sprite_fx(act,CROWN_AT-Vector2(0,225),209,fxphase)
 elif act=="thousand_cuts":
  oath_sprite_fx(act,p-Vector2(68,76),274,fxphase,0,true)
 elif act in ["mend","circle_of_light","dawnlight"]:
  aura(p-Vector2(45,135),69,69,Color("ffd138bf"))
  oath_sprite_fx("cold_star",p-Vector2(45,135),55,fxphase)
 elif act=="attack":
  if j>=2:
   var start=p+Vector2(65 if j==2 else -55,-91)
   var end=CROWN_AT-Vector2(0,120)
   if phase<.46:
    var flight=clampf((phase-.09)/.37,0,1)
    oath_sprite_fx("spark_bolt" if j==2 else "cold_star",start.lerp(end,flight),119,flight,start.angle_to_point(end))
   elif phase<.81:
    oath_sprite_fx("spark_node" if j==2 else "cold_star_hit",end,125,(phase-.46)/.35)
  elif phase>.28 and phase<.78:
   oath_sprite_fx("shield_bash" if j==0 else "poisoned_blades",p.lerp(CROWN_AT,.6)-Vector2(0,72),142,(phase-.28)*2.0,0,j==1)
 else:
  var spot=p-Vector2(0,70) if act in ["smoke","challenge","lions_bastion"] else Vector2(800,358)
  oath_sprite_fx(act,spot,364 if pose=="ultimate" else 211,fxphase)
func oath_battle_draw():
 bg("audience")
 # Curses strike the edge of the formation behind the silhouettes.
 draw_cast()
 for j in 4:
  if oath_party[j].p.y<CROWN_AT.y:draw_oath_ally(j)
 var t=cast_time/2.06
 var pose=casting
 royal_actor(false,CROWN_AT,1.25,0,pose,t,Color(1.45,.75,.76) if crown_flash>0 else Color.WHITE,duel_t)
 for j in 4:
  if oath_party[j].p.y>=CROWN_AT.y:draw_oath_ally(j)
 fade_rect(Rect2(0,659,1600,241),"08031300","050412fd")
 crown_meter(crown_hp/MAX_CROWN,trailing/MAX_CROWN)
 for j in 4:
  var a=oath_party[j]
  party_portrait(j,4,a.id,OATH_LEVEL[j],a.hp,a.maxhp,a.charge,rally==j,["rally",j])
 btn("Skip Battle",1454,49,247,["skip_battle"],false,51,18)
 if duel_t<4.5 and not duel_freeze:ink("Select a hero with 1–4 or a portrait. Tap when charged to use an ultimate.",Vector2(800,678),18,LIGHT)
 if duel_freeze:ink("Paused   •   Space to resume",Vector2(800,685),23,LIGHT)

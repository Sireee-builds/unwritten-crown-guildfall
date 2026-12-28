extends "res://oath_battle.gd"

# Each exchange follows the same four beats: accusation, reply, battle order, awakening.
# The four who engage the Necromancer are Torren, Nyra, Corvin and Liora.
const OATH_EXCHANGES=[
 [ # Halla
  ["I saw my brother at the gate. We buried him last winter.","You promised me you’d let him rest."],
  ["He swore to guard this city. So did you.","Did you think that oath ended at the grave?"],
  ["We gave you that crown. We can take it back.","Torren, take point! I’ll hold the gate."],
  ["I can breathe again. Where are we?","Did the others make it?"]
 ],
 [ # Garrick
  ["You knighted twelve of us in this hall.","I buried eleven. Why are they on guard?"],
  ["I gave each of you a sword and a post.","You’re the only one who’s left his."],
  ["Then face the last knight who can tell you no.","Torren, lead the charge. I’ll clear the stairs."],
  ["I can feel my sword hand again.","How many of us got out?"]
 ],
 [ # Kestrel
  ["I put two arrows through the sentry at the north gate.","He pulled them out and kept marching."],
  ["That sentry died defending us last winter.","I gave him his post back."],
  ["I saw the crown flash when he moved.","Corvin, strike high! I’ll cover the doors."],
  ["I hear birds. We’re outside the walls.","Where are the others?"]
 ],
 [ # Edda
  ["You asked for a salve to stop the rot.","I found my empty jars in the royal crypt."],
  ["It works beautifully. See the captain at the door?","He’s been dead six months."],
  ["I know exactly how long that salve burns.","Torren, keep him busy. I’ll seal the crypt."],
  ["No pulse… Wait. There it is.","Did the others get out?"]
 ],
 [ # Torren
  ["I held the gate until the last child got through.","You sent the dead to bring them back."],
  ["Those children belong to this city. So do you.","Lower your shield."],
  ["I gave those children my word.","Behind my shield! Corvin, now!"],
  ["My shield’s gone. Where are we?","Did I get everyone through?"]
 ],
 [ # Corvin
  ["I wrote those wards to keep the dead outside the walls.","You’ve turned every one of them inside out."],
  ["I changed one word, Corvin.","Now the dead keep the living in."],
  ["The crown binds the wards. Break it!","Torren, cover me. I need one clean strike."],
  ["I can’t feel the wards. How far did we travel?","Did the others cross with us?"]
 ],
 [ # Nyra
  ["Your shadow caught my wrist as I drew my blade.","It was wearing my sister’s ring."],
  ["She always could catch you, couldn’t she?","Death hasn’t slowed her down."],
  ["She taught me to carry a second blade.","Torren, draw his eye. I’ll take the crown."],
  ["No walls. No sentries. Where am I?","Where’s my guild?"]
 ],
 [ # Liora
  ["Your captain died in my arms at dawn.","Now he’s at the gate, begging me to let him rest."],
  ["My captain swore to serve me.","You kept him for a night. I’ll keep him forever."],
  ["I promised him peace. I mean to keep that promise.","Stay close. I can keep you breathing."],
  ["I can hear my own heartbeat again.","Did we lose anyone?"]
 ]
]

# Timing stays fixed across starters. The dialogue is cast once per new journey.
const OATH_CUES=[
 [5.3],[5.0],[4.1],
 [60.0,"The guild strikes back"],
 [3.4,"The Necromancer","Remember the words you swore?","“My breath belongs to the crown.”",8],
 [3.1,"The oath takes their breath"],
 [4.9,"Archmage   •   Lv. 80","%s, look at me. Breathe when I touch the seal.","I can break the oath, but we have to leave together.",9],
 [4.3,"The Archmage breaks the seal"],
 [4.1],
 [5.5,"Archmage   •   Lv. 80","All eight survived. The others found shelter nearby.","Take work in Willowbrook to pay their way back.",9]
]
# Marks on the carpet. The starter takes the front mark, Halla the vacated one.
const OATH_PLACES=[
 Vector2(801,541),Vector2(629,429),Vector2(321,423),Vector2(386,615),
 Vector2(569,621),Vector2(167,451),Vector2(464,411),Vector2(211,602)
]
const OATH_ORDER=[6,2,1,5,0,7,3,4]
const OATH_NECRO=Vector2(1116,498)
const OATH_MAGE=Vector2(911,586)
# Nonnegative values identify stage marks. Negative values are effects in dB.
const OATH_AUDIO=[
 [[.09,"gate",-15],[.59,"footstep",-19],[1.07,"footstep",-18]],
 [[.43,"footstep",-15],[.94,"footstep",-16],[2.72,"portal",-21]],
 [[1.65,"equip",-17],[2.73,"footstep",-20]],
 [],
 [[1.15,"portal",-16]], [[.09,"cast",-10],[.9,"shockwave",-9],[1.23,"hurt",0],
 [1.54,"player_hurt",-17],[1.93,"kneel",7]],
 [[.12,"portal",-13],[.73,"heal",-18]], [[.18,"cast",-9],[1.41,"shockwave",-12],
 [1.88,"ice",-13],[2.43,"heal",-11],[3.11,"portal",-12]],
 [[1.36,"footstep",-19]], [[.49,"footstep",-19],[3.03,"quest_accept",-18]]
]
var oath_beat=0
var oath_time=0.0
var oath_reveal=false
var oath_starter=0
var oath_lines=[]

func _oath_actor(place):
 if place==0:return oath_starter
 return 0 if place==oath_starter else place

func _cast_oath():
 var starter=int(save_data.get("starter",0))
 oath_starter=starter if starter>=0 and starter<NAMES.size() else 0
 oath_lines=OATH_CUES.duplicate(true)
 for j in 4:
  var beat=[0,1,2,8][j]
  var lines=OATH_EXCHANGES[oath_starter][j]
  var speaker="The Necromancer" if beat==1 else NAMES[oath_starter]
  oath_lines[beat].append_array([speaker,lines[0],lines[1],8 if beat==1 else oath_starter])
 oath_lines[6][2]=oath_lines[6][2]%clean_player_name(save_data.get("player_name",""),oath_starter)

# Only freshly created Journeys carry a marker. Older saves already reached town.
func resume_intro():
 if not save_data.has("intro_beat") or not save_data.get("begun",false) or qa:return false
 begin_intro()
 return true

func begin_intro():
 _cast_oath()
 screen="intro"
 buttons.clear()
 until=0
 voice_bus.stop()
 var saved=save_data.get("intro_beat",0)
 var beat=int(saved) if saved is float or saved is int else 0
 _begin_beat(beat if beat>=0 and beat<OATH_CUES.size() else 0)
 way=Vector2.DOWN
 queue_redraw()

func _begin_beat(beat):
 oath_beat=beat
 duel_freeze=false
 if beat==3:
  setup_oath()
  rally=maxi(0,ORDER.find(oath_starter))
 oath_time=0.0
 oath_reveal=false
 buttons.clear()

func skip_oath_battle():
 if screen=="intro" and oath_beat==3:_oath_next()

func _oath_next():
 buttons.clear()
 if oath_beat+1>=OATH_CUES.size():
  call("end_intro")
  return
 _begin_beat(oath_beat+1)
 if save_data.has("intro_beat"):
  save_data.intro_beat=oath_beat
  persist()

func intro_advance():
 if screen!="intro" or oath_time<.12 or oath_beat==3:return
 var cue=oath_lines[oath_beat]
 if cue.size()<3:return
 if not oath_reveal and oath_time<.25+(cue[2].length()+cue[3].length())/47.0:
  oath_reveal=true
 else:
  _oath_next()

func intro_update(dt):
 if oath_beat==3:
  if duel_freeze:return
  var left=minf(dt,60.0-oath_time)
  while left>.00001:
   var step=minf(.04,left)
   oath_step(step)
   left-=step
 var old=oath_time
 oath_time+=dt
 for event in OATH_AUDIO[oath_beat]:
  if old<event[0] and event[0]<=oath_time:
   if event[2]<0:snd(event[1],event[2])
   else:
    var actor=_oath_actor(event[2])
    var line="ouch" if event[1]=="hurt" and actor!=0 else event[1]
    say(actor,line,true)
 if oath_time>=OATH_CUES[oath_beat][0]:_oath_next()

func _oath_fx(key,location,width,phase,mod=Color.WHITE):
 if phase<0 or phase>=1:return
 var rows=art.fx[key].at
 var f=rows[int(phase*rows.size())]
 if f[2]<2 or f[3]<2:return
 var scale_fx=width/maxf(f[2],f[3])
 var dimensions=Vector2(f[2],f[3])*scale_fx
 draw_texture_rect_region(tex("guild/fx/"+key),Rect2(location-dimensions*.5,dimensions),Rect2(f[0],f[1],f[2],f[3]),mod)

func _oath_backdrop(home):
 if home:
  draw_texture_rect_region(getres("maps/willowbrook.jpg"),Rect2(0,0,1600,900),Rect2(1000,689,1600,900))
 else:
  bg("audience")

func _oath_hero(i):
 var t=oath_time
 var p=OATH_PLACES[i]
 var anim="stand"
 var phase=-1.0
 var dir=Vector2.RIGHT
 var tint=Color.WHITE
 var tall=1.25 if p.y<500 else 1.34
 var approach=Vector2(0,0)
 if oath_beat==0:
  # The escort stops first. The speaker takes the last steps alone.
  var entry=.07+float(i%4)*.09
  var end=1.31 if i==0 else .93+float(i%3)*.13
  approach=Vector2(167,31) if i==0 else Vector2(64+i*6,12)
  p-=approach*(1.0-smoothstep(entry,end,t))
  if t>entry and t<end-.04:anim="walk"
  if i==0 and t>3.17 and t<3.71:dir=Vector2.LEFT
  if i==1 and t>3.25 and t<3.65:dir=Vector2.DOWN
 elif oath_beat==1:
  # The speaker braces as the Sovereign closes in.
  if i==0:
   p.x-=34*smoothstep(2.72,3.1,t)
   if t>2.72 and t<3.1:anim="walk"
  if i==4:
   p.x+=52*smoothstep(3.05,3.54,t)
   if t>3.05 and t<3.54:anim="walk"
 elif oath_beat==2:
  if i==0:
   p.x-=34*(1.0-smoothstep(2.83,3.42,t))
   if t>1.78 and t<2.82:dir=Vector2.LEFT
   if t>2.83 and t<3.42:anim="walk"
  else:
   if i==4:p.x+=52
   var ready=2.46+float(i%4)*.13
   p.x+=48*smoothstep(ready,ready+.57,t)
   if t>ready and t<ready+.57:anim="walk"
 elif oath_beat==4:
  if i==0:
   p.x+=23*smoothstep(.23,.58,t)
   if t>.23 and t<.58:anim="walk"
  if i==4 and t>2.31 and t<2.73:dir=Vector2.UP
  if i==1 and t>2.1 and t<2.67:dir=Vector2.LEFT
 if oath_beat>=5:
  if i==0:p.x+=23
  var delay=.91+(824-p.x)*.00132
  var collapse=clampf((t-delay)/.77,0,1) if oath_beat==5 else 1.0
  if collapse>0:
   anim="kneel"
   phase=collapse
   p.x-=smoothstep(0,.58,collapse)*53
   tint=Color("f280e3").lerp(Color("ccc1de"),minf(1,collapse*2.4))
   if i==0 and oath_beat==6:
    phase=1.0-.27*smoothstep(1.21,1.74,t)
    tint=Color.WHITE
   if i==0 and oath_beat==7:phase=.73+.27*smoothstep(0,.45,t)
  if oath_beat==7:tint=tint.lerp(Color(1.6,1.75,1.91),smoothstep(1.83,3.35,t))
 if i==0 and oath_beat in [0,2]:
  aura(p-Vector2(0,103),130,155,Color(.89,.71,.4,.19))
 oath_contact(p,55 if p.y<500 else 63)
 oath_guildmate(_oath_actor(i),p,dir,anim,phase,tall,tint)

func _oath_curse():
 var t=oath_time
 _oath_fx("storm_cloud",OATH_NECRO-Vector2(2,236),414,t/1.51,Color("f07fff"))
 var wave_progress=(t-.54)/1.66
 if wave_progress>=0 and wave_progress<1:
  var center=Vector2(1120-wave_progress*1120,448)
  _oath_fx("thousand_cuts",center,545,wave_progress)
 for at in OATH_PLACES:
  var q=(t-.91-(824-at.x)*.00132)/1.03
  _oath_fx("smoke",at-Vector2(0,62),138,q-.12,Color(1,1,1,.72))
 draw_rect(Rect2(0,0,1600,900),Color(.1,.035,.18,.51*smoothstep(1.86,3.0,t)))

func _oath_rescue():
 var t=oath_time
 _oath_fx("eye_of_the_storm",OATH_NECRO-Vector2(0,134),462,(t-.64)/2.17)
 var start=OATH_MAGE+Vector2(64,-177)
 var end=OATH_NECRO-Vector2(0,102)
 _oath_fx("spark_node",start,159,t/1.52)
 var missile=(t-1.15)/.48
 if missile>=0 and missile<1:
  _oath_fx("spark_bolt",start.lerp(end,missile),187,missile)
 _oath_fx("cold_star_hit",end,351,(t-1.53)/1.27)
 _oath_fx("lions_bastion",Vector2(487,459),1016,(t-1.07)/2.93,Color(.8,1,1,.66))
 for at in OATH_PLACES:
  _oath_fx("dawnlight",at-Vector2(54,83),297,(t-1.71-at.x*.00058)/1.86,Color(.78,.96,1,.73))
 draw_rect(Rect2(0,0,1600,900),Color(.9,.96,1,smoothstep(3.14,4.27,t)))

func _oath_necromancer():
 var t=oath_time
 var p=OATH_NECRO
 var pose=""
 var progress=0.0
 var tint=Color.WHITE
 var face=-1
 if oath_beat==0:
  p+=Vector2(139,-39)
  if t<.96:face=0
 elif oath_beat==1:
  p+=Vector2(139,-39)*(1-smoothstep(.16,1.45,t))
  if t>.16 and t<1.45:pose="walk"
  elif t>1.94 and t<4.43:
   pose="channel"
   progress=(t-1.94)/2.49
 elif oath_beat==2:
  if t>2.77:
   pose="raise"
   progress=(t-2.77)/1.33
 elif oath_beat==4:
  if t<.8:face=0
  if t>1.55:
   pose="channel"
   progress=(t-1.55)/2.17
 elif oath_beat==5 and t<1.89:
  pose="ultimate"
  progress=1.0-t/1.89
 elif oath_beat==7:
  p.x+=139*smoothstep(1.51,2.09,t)
  if t>1.51 and t<2.09:pose="walk"
  tint=tint.lerp(Color("759bfc"),smoothstep(1.52,1.86,t))
 royal_actor(false,p,1.07,face,pose,progress,tint,age)

func _oath_hall():
 var t=oath_time
 _oath_necromancer()
 for i in OATH_ORDER:_oath_hero(i)
 if oath_beat==5:_oath_curse()
 if oath_beat==6:
  draw_rect(Rect2(0,0,1600,900),Color(.1,.035,.18,.51*(1.0-smoothstep(0,.94,t))))
  _oath_fx("dawnlight",OATH_MAGE-Vector2(0,145),471,t/1.64,Color(.6,.87,1))
  var p=OATH_MAGE+Vector2(61,-42)*(1-smoothstep(.69,1.44,t))
  var alpha=smoothstep(.17,.78,t)
  aura(p-Vector2(0,108),145,153,Color(.14,.53,1,.3*alpha))
  var pose="walk" if t>.69 and t<1.44 else ""
  royal_actor(true,p,1.05,-1 if t<4.24 else 1,pose,0,Color(1,1,1,alpha),age)
 elif oath_beat==7:
  var pose="ultimate" if t<2.09 else "channel"
  var progress=t/2.09 if t<2.09 else (t-2.09)/2.21
  royal_actor(true,OATH_MAGE,1.05,1 if t<2.09 else -1,pose,progress,Color.WHITE,age)
  _oath_rescue()
 if oath_beat==4:draw_rect(Rect2(0,0,1600,900),Color(.02,.01,.05,1-smoothstep(0,.42,t)))
 if oath_beat==2:draw_rect(Rect2(0,0,1600,900),Color(.02,.01,.05,smoothstep(3.86,4.1,t)))

func _oath_wake():
 var t=oath_time
 var feet=Vector2(613,601)
 var mage=Vector2(987,594)
 var direction=Vector2.RIGHT
 var pose=""
 var progress=0.0
 if oath_beat==8 and t>1.55 and t<2.41:direction=Vector2.LEFT
 if oath_beat==9:
  mage.x-=72*smoothstep(.16,1.03,t)
  if t>.16 and t<1.03:pose="walk"
  if t>3.25:direction=Vector2.UP
 oath_contact(feet,64)
 if oath_beat==8 and t<1.58:
  oath_guildmate(oath_starter,feet,direction,"kneel",1.0-smoothstep(.41,1.58,t),1.49)
 else:oath_guildmate(oath_starter,feet,direction,"stand",-1,1.49)
 royal_actor(true,mage,1.04,-1,pose,progress,Color.WHITE,age)
 if oath_beat==8:draw_rect(Rect2(0,0,1600,900),Color(.9,.96,1,1.0-smoothstep(.0,.91,t)))

func _oath_dialogue(cue):
 if cue.size()==2:
  txt(cue[1],800,790,32,GOLD,0,true)
  return
 var box=Rect2(104,670,1392,183)
 var face_rect=Rect2(134,696,131,131)
 var who=cue[4]
 if who<8:
  draw_texture_rect(tex("guild/faces/"+rules.heroes[who]),face_rect,false)
 else:
  draw_rect(face_rect,Color("253255") if who==9 else Color("382142"))
  var portrait_key="hero/sage50_boy/base" if who==9 else "hero/sovereign50_boy/base"
  var crop=Rect2(35,19,90,90) if who==9 else Rect2(38,5,96,96)
  draw_texture_rect_region(tex(portrait_key),face_rect,crop)
 draw_rect(face_rect,Color("a4855d99"),false,1.0)
 var speaker_color=Color("deb1ff") if who==8 else (Color("a5dcff") if who==9 else GOLD)
 txt(cue[1],304,715,27,speaker_color,-1,true)
 var reveal=999 if oath_reveal else int(maxf(0,oath_time-.18)*47)
 txt(cue[2].left(reveal),304,763,25,LIGHT,-1)
 txt(cue[3].left(maxi(0,reveal-cue[2].length())),304,802,25,LIGHT,-1)
 if reveal>=cue[2].length()+cue[3].length():
  txt("Enter village" if oath_beat==OATH_CUES.size()-1 else "Next",1416,803,17,GOLD,1)
  var arrow=Vector2(1435+3*sin(age*5),803)
  draw_colored_polygon(PackedVector2Array([arrow+Vector2(-6,-8),arrow+Vector2(5,0),arrow+Vector2(-6,8)]),GOLD)
 mark(box,["next_line"])

func intro_draw():
 if oath_beat==3:
  oath_battle_draw()
  return
 var home=oath_beat>=8
 var cue=oath_lines[oath_beat]
 _oath_backdrop(home)
 if home:_oath_wake()
 else:_oath_hall()
 if oath_beat==0:draw_rect(Rect2(0,0,1600,900),Color(0,0,0,1-smoothstep(0,.68,oath_time)))
 draw_rect(Rect2(0,0,1600,103),Color("070713dc"))
 draw_line(Vector2(42,102),Vector2(1558,102),Color("ac8d56aa"),1.5)
 txt("Prologue",55,52,26,GOLD,-1,true)
 draw_line(Vector2(238,35),Vector2(238,70),EDGE,1.5)
 txt("Willowbrook Village" if home else "The Broken Oath",266,52,24,LIGHT,-1)
 fade_rect(Rect2(0,610,1600,112),"08051100","080511ee")
 draw_rect(Rect2(0,722,1600,178),Color("080511ee"))
 _oath_dialogue(cue)
 var bar_width=114.0
 for i in OATH_CUES.size():
  var x=800-(bar_width+12)*OATH_CUES.size()*.5+6+i*(bar_width+12)
  var amount=1.0 if i<oath_beat else (oath_time/cue[0] if i==oath_beat else 0.0)
  draw_rect(Rect2(x,873,bar_width,3),Color("625343"))
  draw_rect(Rect2(x,873,bar_width*amount,3),GOLD)

extends "res://starter.gd"

# Campaign actions run alongside normal targeting, attacks and wave rewards.
# The objective is a separate actor, so it never consumes a party slot or XP.
const BELL_MODE=8
const BELL_REWARD=[12000,2400,10]
const CHAPTER_TASKS=[
 "Drive off the pack","Free the lost scout","Recover two iron caches",
 "Protect the families","Cleanse the spring","Light the signal",
 "Escort the last wagon","Defend the refugees"
]
const TASK_POINTS=[Vector2.ZERO,Vector2(805,585),Vector2.ZERO,Vector2(252,520),
 Vector2(845,471),Vector2(1040,529),Vector2(214,558),Vector2(187,529)]
const CACHE_POINTS=[Vector2(727,357),Vector2(1100,610)]
const WAGON_END=1235.0
var chronicle_origin="campaign"
var chronicle_page="bell"
var chronicle_id=0
var bell_slot=0
var task_at=Vector2.ZERO
var task_hp=0.0
var task_max_hp=0.0
var task_charge=0.0
var task_hit=0.0
var task_cast=0.0
var task_caches=[]
var wagon_roll=false
var bell_impact=0.0
var bell_delay=0.0
var bell_marks=[]
var bell_rings=0
var bell_interrupts=0
var bell_keeper={}

func campaign_objective(index):
 return CHAPTER_TASKS[index] if index>=0 and index<CHAPTER_TASKS.size() else ""

func chronicle_action(a):
 match a[1]:
  "bell","ending":
   var ending=a[1]=="ending"
   if save_data.campaign<(8 if ending else 6):
    notify("Complete Chapter VIII to read the endings." if ending else "Complete Chapter VI to challenge the Bell Keeper.")
    return
   if screen!="chronicle":chronicle_origin="campaign" if screen=="fight" else screen
   chronicle_page=a[1]
   chronicle_id=clampi(int(save_data.get("starter",0)),0,7)
   enter("chronicle")
  "read":
   if screen=="chronicle" and chronicle_page=="ending" and a[2]>=0 and a[2]<8:chronicle_id=a[2]
  "challenge":
   if screen=="chronicle" and chronicle_page=="bell":combat(BELL_MODE)
  "prize":
   if not save_data.get("bell_gear_due",false):return
   if screen=="fight" and mode==BELL_MODE and result=="Victory":enter("chronicle")
   if screen!="chronicle":return
   chronicle_page="prize"
   chronicle_id=save_data.party[0]
   bell_slot=0
  "owner":
   if screen=="chronicle" and chronicle_page=="prize" and a[2] in save_data.owned:chronicle_id=a[2]
  "item":
   if screen=="chronicle" and chronicle_page=="prize" and a[2]>=0 and a[2]<5:bell_slot=a[2]
  "claim":
   if screen!="chronicle" or chronicle_page!="prize" or not save_data.get("bell_gear_due",false):return
   if chronicle_id not in save_data.owned:return
   if save_data.backpack.size()>=bag_capacity():
    holdings_warning("Backpack full. Make space and return to claim your item.")
    return
   save_data.backpack.append([chronicle_id,bell_slot,4,12])
   save_data.bell_gear_due=false
   persist()
   snd("equip")
   chronicle_page="bell"
   notify("Legendary gear for "+NAMES[chronicle_id]+" added to your backpack.")
  "back":chronicle_back()

func chronicle_back():
 if screen!="chronicle":return
 if chronicle_page=="prize":chronicle_page="bell"
 else:enter(chronicle_origin)

func combat(m,rank=1):
 if m==BELL_MODE and save_data.campaign<6:
  notify("Complete Chapter VI to challenge the Bell Keeper.")
  return
 if m==7 and (rank<1 or rank>CHAPTERS.size() or rank>save_data.campaign+1):
  super.combat(m,rank)
  return
 task_hp=0.0
 task_charge=0.0
 task_hit=0.0
 task_cast=0.0
 task_caches=[]
 wagon_roll=false
 bell_marks=[]
 bell_keeper={}
 bell_rings=0
 bell_interrupts=0
 bell_impact=0.0
 if m==BELL_MODE:
  # Borrow the standard campaign formation and team initialization only.
  # The keeper never grants a chapter clear, tower floor or arena win.
  var previous=campaign_index
  super.combat(7,6)
  campaign_index=previous
  _summon_keeper()
 else:
  super.combat(m,rank)
  if m==7:
   task_at=TASK_POINTS[rank-1]
   # Protectable actors withstand roughly ten full raider blows. Use the
   # same chapter power curve as the monsters so balance changes stay fair.
   task_max_hp=roundf(650.0*pow(multiplier,.76))
   task_hp=task_max_hp
   task_caches=CACHE_POINTS.duplicate() if rank==3 else []
   if rank==5:task_cast=4.0

func _summon_keeper():
 mode=BELL_MODE
 mission_title="The Bell Keeper"
 arena_map="clockwork"
 tier=10
 wave=1
 waves=1
 show_intro=0
 bell_delay=2.8
 var prizes=[0,0,0] if save_data.get("bell_trophy",false) else BELL_REWARD
 win_gold=prizes[0]
 win_xp=prizes[1]
 win_cores=prizes[2]
 var levels=0.0
 for ally in team:levels+=level(ally.id)
 # A geared party can clear it at Chapter VIII. Stronger parties meet a
 # veteran version but retain the advantage from equipment and synergies.
 var extra=clampf(levels/team.size()-21.0,0.0,58.0)
 bell_keeper=init_unit(-1,"ironridge_captain",Vector2(1090,523),163000+extra*3400,2050+extra*17,168)
 bell_keeper.boss=true
 bell_keeper.speed=178
 bell_keeper.dir=Vector2.LEFT
 bell_keeper.rad=149
 foes=[bell_keeper]

func _summon_bell_guard():
 # The Keeper always occupies the first position. A fallen guard frees its
 # place for a later toll without leaving an ever-growing roster of corpses.
 for i in range(foes.size()-1,0,-1):
  if foes[i].hp<=0:foes.remove_at(i)
 if foes.size()>=3:return
 var entry=Vector2(1225,369 if bell_rings%2 else 621)
 var guard=init_unit(-1,"undead_knight",entry,bell_keeper.maxhp*.04,bell_keeper.power*.33,128)
 guard.speed=211
 guard.dir=Vector2.LEFT
 guard.evade_cd=1.25
 guard.cool=.65
 foes.append(guard)
 fx("poisoned_blades",entry-Vector2(0,66),193,.72)

func _bell_tick(d):
 if bell_keeper.is_empty() or bell_keeper.hp<=0:
  bell_marks.clear()
  bell_impact=0.0
  return
 if bell_impact>0:
  if bell_keeper.freeze>0:
   bell_impact=0.0
   bell_marks.clear()
   bell_interrupts+=1
   bell_delay=3.3 if bell_keeper.hp<bell_keeper.maxhp*.5 else 5.2
   notify("Toll interrupted! No guard was summoned.")
   return
  bell_impact=maxf(0,bell_impact-d)
  if bell_impact>0:return
  for spot in bell_marks:fx("ground_breaker",spot-Vector2(0,52),266,.68)
  for ally in team:
   if ally.hp<=0:continue
   for spot in bell_marks:
    if ally.p.distance_to(spot)<=122:
     hurt(ally,bell_keeper.power*1.27)
     break
  bell_marks.clear()
  bell_rings+=1
  _summon_bell_guard()
  snd("shockwave",-10)
  bell_delay=3.3 if bell_keeper.hp<bell_keeper.maxhp*.5 else 5.2
 else:
  bell_delay-=d
  if bell_delay>0 or bell_keeper.freeze>0:return
  bell_impact=1.65
  for ally in team:
   if ally.hp>0:bell_marks.append(ally.p)
  snd("cast",-12)

func _protecting():
 return mode==7 and (tier in [4,7,8] or (tier==2 and task_charge<1.0))

func _living_distance(point):
 var best=INF
 for ally in team:
  if ally.hp>0:best=minf(best,ally.p.distance_to(point))
 return best

func monster_step(a,d):
 # One raider in each wave breaks away to hit the mission target. A taunt
 # interrupts pursuit and standing beside the target blocks most damage.
 if not _protecting() or a!=foes[0]:
  super.monster_step(a,d)
  return
 if a.get("attacking_target",false) and a.cast>0:
  a.cast-=d
  if a.cast<=0:
   a.attacking_target=false
   animate(a,"attack1",.49)
   fx("shield_bash",a.aim-Vector2(0,42),140,.38)
   if task_at.distance_to(a.aim)<a.rad:
    var protected_by_party=_living_distance(task_at)<=180
    task_hp=maxf(0,task_hp-a.power*(.32 if protected_by_party else 1.0))
    task_hit=.32
    snd("hit",-15)
   a.cool=1.0
  return
 if a.cast>0 or team.any(func(unit):return unit.hp>0 and unit.taunt>0):
  a.attacking_target=false
  super.monster_step(a,d)
  return
 if a.anim>0:return
 a.dir=a.p.direction_to(task_at)
 if a.p.distance_to(task_at)>minf(167,a.reach):
  move_unit(a,a.dir,d,a.speed)
 elif a.cool<=0:
  a.attacking_target=true
  a.aim=task_at
  a.cast=.84

func _mission_done():
 if tier==3:return task_caches.is_empty()
 if tier in [2,5,6]:return task_charge>=1.0
 if tier==7:return task_at.x>=WAGON_END
 return true

func _task_goal():
 if tier==3 and not task_caches.is_empty():return task_caches.front()
 return task_at

func _mission_tick(d):
 task_hit=maxf(0,task_hit-d)
 if _protecting() and task_hp<=0:
  finish(false)
  return
 if _mission_done():return
 # Keep manual movement responsive when the last enemy falls. Auto guides
 # the lead to the marker, including ranged teams that never came close.
 if not foes.any(func(f):return f.hp>0) and team[active].hp>0:
  var lead=team[active]
  lead.walk=false
  lead.anim=maxf(0,lead.anim-d)
  var to=_task_goal()
  if keys_dir()!=Vector2.ZERO or goal!=Vector2.ZERO:
   controlled_step(lead,d)
  elif auto_attack and lead.p.distance_to(to)>86:
   move_unit(lead,to-lead.p,d,325)
 if tier==3:
  for point in task_caches.duplicate():
   if _living_distance(point)<145:
    task_caches.erase(point)
    fx("cold_star_hit",point-Vector2(0,51),106,.5)
    snd("coin")
  return
 var distance=_living_distance(task_at)
 if tier==7:
  var edge=lerpf(TASK_POINTS[6].x,WAGON_END,float(wave)/waves)
  wagon_roll=distance<=340 and task_at.x<edge
  if wagon_roll:task_at.x=move_toward(task_at.x,edge,d*97)
  task_charge=inverse_lerp(TASK_POINTS[6].x,WAGON_END,task_at.x)
  if task_at.x>=WAGON_END:wagon_roll=false
  return
 if tier==5:
  task_cast-=d
  if task_cast<=0:
   task_cast=4.0
   for ally in team:
    if ally.hp>0 and ally.p.distance_to(task_at)>176:
     hurt(ally,ally.maxhp*.065)
     fx("poisoned_blades",ally.p-Vector2(0,69),122,.55)
 if distance<=176:
  task_charge=minf(1,task_charge+d/(1.15 if tier==2 else 3.0))
  if task_charge>=1:
   # Clear the scout's pending hits before raiders switch to ordinary
   # targeting. Otherwise the rescue redirects those blows onto the party.
   if tier==2:
    for raider in foes:
     if raider.get("attacking_target",false):
      raider.attacking_target=false
      raider.cast=0.0
   fx("dawnlight",task_at-Vector2(0,60),245,1.12)
   snd("heal",-13)

func update_combat(d):
 if paused or result!="":return
 if mode==7:_mission_tick(d)
 if mode==BELL_MODE:_bell_tick(d)
 super.update_combat(d)
 if result=="" and _protecting() and task_hp<=0:finish(false)

func award_loot(battle_mode,rank,gold_gain,xp_gain,core_gain):
 if battle_mode==BELL_MODE:
  return "Choose one legendary item for your guild." if save_data.get("bell_gear_due",false) else ""
 return super.award_loot(battle_mode,rank,gold_gain,xp_gain,core_gain)

func finish(win):
 if result!="":return
 if mode==7 and win:
  if _protecting() and task_hp<=0:win=false
  elif not _mission_done():
   next_wave=.09
   return
 var trophy=mode==BELL_MODE and win and not save_data.get("bell_trophy",false)
 if trophy:
  save_data.bell_trophy=true
  save_data.bell_gear_due=true
 super.finish(win)
 if mode==BELL_MODE and win:
  if trophy:reward+="\nTrophy earned   •   The Bell Keeper’s Clapper"
  else:reward="The bell falls silent. You already claimed its bounty."
 elif mode==7 and not win and _protecting() and task_hp<=0:
  reward="Stand near the "+_task_name()+" to block incoming blows."

func _task_name():
 return {2:"scout",4:"families",7:"wagon",8:"refugees"}.get(tier,"guild")

func _task_line():
 if tier==1:return campaign_objective(0)
 if tier==3:return "Collect iron   •   %d / 2"%(2-task_caches.size())
 if tier==7:
  if _mission_done():return "Wagon across   •   Clear the road"
  var word="Escort the wagon" if _living_distance(task_at)<=340 else "Return to the wagon"
  return word+"   •   %d%%"%floori(task_charge*100)
 if tier in [4,8]:return "Guard the "+_task_name()+"   •   %d%%"%ceili(100.0*task_hp/task_max_hp)
 if _mission_done():return {2:"Scout rescued",5:"Spring cleansed",6:"Signal lit"}[tier]+"   •   Clear the road"
 return {2:"Stand by the scout",5:"Stand in the spring",6:"Stand by the beacon"}[tier]+"   •   %d%%"%floori(task_charge*100)

func _task_hud():
 # Health stays visible above the scout and wagon. The top bar tracks the
 # printed percentage, which is health only on the two defense missions.
 var defense=tier in [4,8]
 var fill=task_hp/task_max_hp if defense else task_charge
 if tier==3:fill=(2-task_caches.size())*.5
 var label=_task_line()
 bevel(Rect2(578,100,430,58),8,Color("130f20ef"),EDGE)
 txt(label,793,123,19,LIGHT)
 status_meter(600,141,386,8,fill,not defense)

func _target_art():
 if tier==1:return
 if tier==3:
  for point in task_caches:
   oval(point,65,19,Color("070410a0"))
   image_at("fixtures/bullion",point.x,point.y-37,98)
   crest_arrow(point-Vector2(0,111+5*sin(playtime*4)))
  return
 var at=task_at
 var done=_mission_done()
 var tint=Color(1.7,.48,.46) if task_hit>0 else Color.WHITE
 var protected_target=_protecting()
 if protected_target:
  oval(at,110,26,Color("08031372"))
  for f in foes:
   if f.hp>0 and f.cast>0 and f.get("attacking_target",false):
    tint=Color(1.4,.84,.74) if f.cast>.34 else Color(1.65,.55,.46)
 if tier==7:
  var cell=int(playtime*8)%8 if wagon_roll else 0
  draw_texture_rect_region(tex("chronicle/wagon"),Rect2(at.x-119,at.y-193,238,223),Rect2(cell*256,0,256,240),tint)
 elif tier in [2,4,8]:
  if tier==2 and done:return
  var actors=[9] if tier==2 else [8,11,10]
  for j in actors.size():
   var p=at+Vector2((j-1)*53,38 if j==1 else 0) if actors.size()>1 else at
   var src=Rect2((int(playtime*5+j)%6)*128,actors[j]*192,128,192)
   draw_texture_rect_region(tex("homes/folk"),Rect2(p.x-50,p.y-144,100,150),src,tint)
  if tier==2:crest_arrow(at-Vector2(0,178+5*sin(playtime*4)))
 elif tier in [5,6]:
  aura(at-Vector2(0,85),129,153,Color("94fc9773") if done else Color("9078ff82"))
  image_at("fixtures/crystal" if tier==5 else "fixtures/sun",at.x,at.y-82,160,160,tint)
  if not done:crest_arrow(at-Vector2(0,186+5*sin(playtime*4)))
 if protected_target:
  bar(at.x-59,at.y+33,118,10,task_hp/task_max_hp,GREEN)

func bg(id):
 super.bg(id)
 if screen!="fight":return
 if mode==7:_target_art()

func encounter_meter():
 super.encounter_meter()
 if mode==7 and tier>1 and age>=until:_task_hud()

func draw_fighter(a):
 if mode!=BELL_MODE or a!=bell_keeper:
  super.draw_fighter(a)
  return
 if a.hp<=0:return
 var anim=a.act if a.anim>0 else ("walk" if a.walk else "stand")
 var frames=beasts[a.kind][anim]
 var idx=clampi(int((1-a.anim/a.dur)*frames.size()),0,frames.size()-1) if a.anim>0 else int(playtime*8)%frames.size()
 oval(a.p,114,24,Color("08040a96"))
 aura(a.p-Vector2(0,125),177,180,Color("ff93414f"))
 var tint=Color(1.62,.64,.57) if a.flash>0 else (Color(.67,.89,1.67) if a.freeze>0 else Color(1.28,1.05,.83))
 sprite(tex("foes/"+a.kind),frames[idx],a.p,1.72,a.dir.x<0,tint)
 if bell_impact>0:
  var elapsed=1.65-bell_impact
  var pivot=Vector2(clampf(a.p.x+104,148,1325),maxf(113,a.p.y-351))
  aura(pivot+Vector2(0,54),94,112,Color(1,.48,.1,.48+.22*sin(elapsed*12)))
  draw_set_transform(pivot,.59*sin(elapsed*9.52))
  image_at("chronicle/bell",0,45,102)
  draw_set_transform(Vector2.ZERO)

func battlefield():
 super.battlefield()
 if mode==BELL_MODE and result=="" and not paused:
  var pct=bell_keeper.hp/bell_keeper.maxhp
  var warning=bell_impact>0
  var caption="Stun or dodge!   %.1f s"%bell_impact if warning else "Keeper   •   %d%%"%ceili(100*pct)
  if bell_keeper.hp<=0:
   var survivors=foes.filter(func(f):return f.hp>0)
   caption="Defeat the remaining guards" if survivors.size()>0 else "The bell falls silent"
   for guard in survivors:pct+=guard.hp/guard.maxhp/survivors.size()
  ink(caption,Vector2(793,40),23,RED if warning else LIGHT,true)
  status_meter(520,70,548,15,pct,true)
 if mode==7 and tier==8 and result=="Victory" and not paused:
  tree_button("Epilogues",800,811,292,64,["chronicle","ending"],true)
 if mode==BELL_MODE and result=="Victory" and save_data.get("bell_gear_due",false):
  tree_button("Choose Gear",800,811,325,64,["chronicle","prize"],true)

# Each ending resolves a specific thread from the chosen hero's opening.
const EPILOGUES=[
 ["The Morning Watch","forest",
 "At dawn Halla found her brother’s spear planted outside the city gate. This time the man beside it was still.",
 "She buried the spear with him. When the first recruits arrived for watch duty, she taught them how to stand down."],
 ["The Last Knight","audience",
 "Garrick laid eleven swords across the empty throne. He carried the twelfth to the smith in Willowbrook.",
 "The steel went into a new bell for the village school. Every morning the children ring it twelve times."],
 ["Two Arrows","canopy",
 "The sentry’s family gave Kestrel the arrows she had left at the north gate. She carved a name into each shaft.",
 "One marks his grave. The other hangs above the door of a scout house where no one patrols alone."],
 ["The Remedy","gold",
 "Edda collected every jar she could find in the crypt. For a week, the windows of her workshop glowed until dawn.",
 "Her new salve gave the dead their rest. She wrote the recipe on the door so no king could ever own it."],
 ["An Open Gate","forest",
 "Torren returned to the gate with a carpenter and a small bag of nails. The children recognized his shield at once.",
 "They helped him hang it over the door of their new home. The youngest painted a crooked sun across the dent."],
 ["One Word","observatory",
 "Corvin climbed the walls of Aurelis and read the ward aloud. A single word still bound it to the crown.",
 "He struck it out. Now anyone can pass through the gate, and only those who choose to stay keep watch."],
 ["The Second Blade","rime",
 "When the last shadow lifted, Nyra found her sister’s ring on the stairs. She slipped it onto the hilt of her spare blade.",
 "That spring she took an apprentice. The first lesson was how to draw a knife. The second was how to put it away."],
 ["A Quiet Room","estate3",
 "Liora sat beside the captain until the last trace of the oath left his face. This time, nobody called him back.",
 "She opened a house of healing near the river. Above the door she hung his old watch bell, with the clapper removed."]
]

func _chronicle_text(body,x,y,width):
 var line=""
 for word in body.split(" ",false):
  var next_word=word if line.is_empty() else line+" "+word
  if sans.get_string_size(next_word,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>width:
   txt(line,x,y,22,LIGHT,-1)
   y+=33
   line=word
  else:line=next_word
 txt(line,x,y,22,LIGHT,-1)
 return y+54

func _ending_screen():
 var tale=EPILOGUES[chronicle_id]
 bg(tale[1])
 fade_rect(Rect2(0,0,1600,240),"0b0814f2","0b081400")
 fade_rect(Rect2(0,500,1600,400),"0b081400","080512fa")
 outlined("After the Crown",800,64,45,GOLD)
 for side in [-1,1]:gilded_line(800+side*267,64,side,148)
 var at=Vector2(392,608)
 aura(at-Vector2(0,170),333,315,Color("ffc97966"))
 oval(at,149,32,Color("0d061677"))
 hero(chronicle_id,at,Vector2.DOWN,"stand",-1,2.41)
 guild_box(Rect2(695,151,815,493),true)
 outlined(NAMES[chronicle_id],1102,205,24,GOLD)
 txt(tale[0],1102,254,37,LIGHT,0,true)
 for side in [-1,1]:gilded_line(1102+side*12,303,side,247)
 var y=_chronicle_text(tale[2],757,354,695)
 _chronicle_text(tale[3],757,y,695)
 for i in 8:
  var x=177+178*i
  var r=Rect2(x-76,682,152,184)
  var chosen=i==chronicle_id
  framed_face(i,x,757,140 if chosen else 122,chosen or r.has_point(get_local_mouse_position()))
  txt(NAMES[i],x,851,18,GOLD if chosen else LIGHT,0,true)
  mark(r,["chronicle","read",i])

func _bell_screen():
 bg("clockwork")
 fade_rect(Rect2(0,0,1600,302),"090517ed","09051700")
 fade_rect(Rect2(0,510,1600,390),"10051400","090517fd")
 outlined("The Bell Keeper",800,64,45,GOLD)
 var at=Vector2(414,621)
 aura(at-Vector2(0,155),337,332,Color("fd813559"))
 oval(at,151,32,Color("0d061688"))
 var frames=beasts.ironridge_captain.stand
 sprite(tex("foes/ironridge_captain"),frames[int(age*7)%frames.size()],at,2.8,true,Color(1.28,1.05,.83))
 var won=save_data.get("bell_trophy",false)
 ink("Trophy earned" if won else "Optional challenge",Vector2(414,720),29,GOLD,true)
 if save_data.get("bell_gear_due",false):tree_button("Choose Gear",414,807,340,71,["chronicle","prize"],true)
 guild_box(Rect2(716,145,790,623),true)
 image_at("chronicle/bell",1111,227,127)
 txt("The Keeper’s Clapper",1111,321,30,GOLD,0,true)
 _chronicle_text("Each toll raises a fallen guard of Northwatch. Stun the Keeper as the bell swings to stop the toll and prevent the summoning.",785,386,659)
 txt("If you cannot stop the toll, dodge away from its impact.",1111,510,21,GOLD)
 draw_line(Vector2(795,553),Vector2(1427,553),EDGE,1.4,true)
 txt("Bounty already claimed" if won else "First victory",1111,595,19,SUB)
 if won:txt("Replay for the challenge. No additional rewards.",1111,654,21,LIGHT)
 else:
  for i in 3:
   var x=[825,1043,1279][i]
   image_at([COIN,"codex/kit/icons/exp",CORE][i],x,658,43)
   txt(as_number(BELL_REWARD[i])+[" gold"," XP"," cores"][i],x+29,658,20,LIGHT,-1)
 tree_button("Fight Again" if won else "Challenge",1111,767,390,80,["chronicle","challenge"],true)

func _bell_prize_screen():
 bg("guild")
 draw_rect(Rect2(0,0,1600,900),Color("090515cf"))
 outlined("The Keeper’s Bounty",800,64,42,GOLD)
 txt("Choose one legendary item. You can return to the Keeper later to claim it.",800,138,21,LIGHT)
 for i in 8:
  var x=181+i*177
  var have=i in save_data.owned
  framed_face(i,x,270,142 if chronicle_id==i else 125,chronicle_id==i,not have)
  txt(NAMES[i],x,369,19,GOLD if chronicle_id==i else (LIGHT if have else SUB),0,true)
  if have:mark(Rect2(x-81,189,162,205),["chronicle","owner",i])
  else:image_at("codex/kit/icons/lock",x,270,44)
 var slots=["weapon","head","body","feet","accessory"]
 for i in 5:
  var x=256+i*272
  var r=Rect2(x-119,444,238,209)
  guild_box(r,bell_slot==i or r.has_point(get_local_mouse_position()),bell_slot==i)
  image_at("gear/legendary/"+rules.heroes[chronicle_id]+"_"+slots[i],x,523,128)
  var label=call("loadout_name",chronicle_id,i) if has_method("loadout_name") else slots[i].capitalize()
  txt(label,x,608,20,GOLD if bell_slot==i else LIGHT)
  mark(r,["chronicle","item",i])
 txt("Legendary   •   +12   •   "+NAMES[chronicle_id],800,707,22,GOLD,0,true)
 tree_button("Claim Item",800,801,361,75,["chronicle","claim"],true)

func chronicle_screen():
 if chronicle_page=="ending" and save_data.campaign>=8:_ending_screen()
 elif chronicle_page=="bell" and save_data.campaign>=6:_bell_screen()
 elif chronicle_page=="prize" and save_data.get("bell_gear_due",false):_bell_prize_screen()
 else:
  bg("guild")
  outlined("Continue your campaign to unlock this story.",800,430,25,GOLD)
 tree_button("Back",149,64,206,57,["chronicle","back"])

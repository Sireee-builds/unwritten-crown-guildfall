extends "res://polish.gd"
const AREAS=["gold","xp","core"]
const DUNGEONS=["The Forgotten Vault","Archive of Echoes","The Hollow Depths"]
const BOSSES=["ancient_guardian","fallen_champion","abyssal_beast"]
const MOBS=["field_hound","skeleton_warrior","mountain_wolf","orc_fighter","rock_beetle","orc_shaman","shadow_assassin","troll_chief","fallen_champion","forgotten_king"]
const ICON_FRAME={"war_cry":6,"ground_breaker":12,"poisoned_blades":1,"pinning_shot":2,"arrow_rain":15,"storm_cloud":19,"gust":2,"second_breath":17,"split_arrow":1,"spark_node":3,"flurry":14,"cleave":2,"shield_wall":12,"mend":2,"circle_of_light":6,"challenge":1,"shield_bash":1,"fire_bottle":1,"brave_brew":2,"crownbreaker":9,"thousand_cuts":24,"dawnlight":3,"lions_bastion":7,"sun_spear":11,"eye_of_the_storm":32}
const HP=[780,970,680,720,1240,653,740,675]
const POWER=[86,99,79,77,70,107,115,58]
const REACH=[173,142,510,428,148,452,134,434]
const CD=[4.0,7.5,10.0,24.0]
const PAIRS=[[0,3,"Sunburst"],[1,4,"Ironclad"],[2,6,"Nightfall"],[5,7,"Stormlight"],[0,1,"Shatter"]]
var pair_used=false
var last_lead=-1
var wave_started=0.0
var inbound=[]

func tactic_for(id):
 var prefs=save_data.get("tactics",[])
 return clampi(int(prefs[id]),0,2) if id>=0 and id<prefs.size() else 0
const QUESTS=["The North Road","A Stolen Banner","Shadow at the Ruins"]
const DROPS=[6400,2800,4100]
# The village board, guild desk, encounter and payout all read these contracts.
const CONTRACTS=[
 {"level":1,"xp":350,"repeat":650,"power":1.27,"goal":"Clear the hounds and defeat the wolf.","waves":[["field_hound","field_hound"],["mountain_wolf"]]},
 {"level":5,"xp":550,"repeat":1050,"power":4.0,"goal":"Recover the banner from the troll chief.","waves":[["orc_fighter","orc_shaman"],["orc_fighter","troll_chief"]]},
 {"level":10,"xp":750,"repeat":1475,"power":7.8,"goal":"Defeat the fallen champion in the ruins.","waves":[["shadow_assassin","skeleton_warrior"],["skeleton_warrior","fallen_champion"]]}]
func quest_gold(i):
 return CONTRACTS[i].repeat if (save_data.quests & (1<<i)) else DROPS[i]

const THEME=["Whispering Forest","The Forgotten Vault","Archive of Echoes","The Hollow Depths","Practice Arena","Monster Arena","Endless Tower"]
# Campaign progress lives on the selected profile. Only first clears advance the road.
var campaign_index=0
const SUGGESTED_GEAR=[0,0,1,2,3,5,7,9]
const CHAPTERS=[
 {"name":"A Bell at Dawn","zone":"Willowbrook","map":"forest","level":1,"power":1.22,"gold":6400,"xp":720,"cores":1,"story":"Nell heard boots beyond the mill. Drive off the pack before the grain carts arrive.","waves":[["field_hound","field_hound"],["mountain_wolf"]]},
 {"name":"The Lost Scout","zone":"Pine Hollow","map":"forest","level":3,"power":3.72,"gold":3900,"xp":910,"cores":2,"story":"Kestrel’s scout vanished under the pines. Follow the broken arrows to the raiders’ camp.","waves":[["mountain_wolf","field_hound"],["orc_fighter","orc_shaman"]]},
 {"name":"Iron for the Gate","zone":"The Old Mine","map":"gold","level":5,"power":7.5,"gold":4800,"xp":1190,"cores":3,"story":"Bring two iron caches to the smith. Watch for the guardian beneath the mine.","waves":[["rock_beetle","rock_beetle"],["skeleton_warrior","ancient_guardian"]]},
 {"name":"The Empty Wagon","zone":"Ashen Road","map":"forest","level":9,"power":19,"gold":5900,"xp":1410,"cores":4,"story":"The missing caravan left a trail of ash. Break the ambush and bring the families home.","waves":[["orc_fighter","orc_shaman"],["orc_fighter","shadow_assassin"],["troll_chief"]]},
 {"name":"A Bitter Spring","zone":"Moonwell","map":"core","level":15,"power":32,"gold":7200,"xp":1700,"cores":5,"story":"A black core poisons the village well. Stand in the spring to cleanse it.","waves":[["rock_beetle","skeleton_warrior"],["shadow_assassin","orc_shaman"],["abyssal_beast"]]},
 {"name":"The Signal Fire","zone":"Northwatch","map":"xp","level":24,"power":56,"gold":8600,"xp":1980,"cores":6,"story":"The watch has fallen silent. Retake the post and signal the refugees to leave Willowbrook.","waves":[["skeleton_warrior","orc_shaman"],["shadow_assassin","skeleton_warrior","shadow_assassin"],["fallen_champion"]]},
 {"name":"Beyond the River","zone":"Last Crossing","map":"forest","level":34,"power":82,"gold":10800,"xp":2250,"cores":7,"story":"Escort the last wagon across the river. Aurelis has opened its gates to the guild.","waves":[["mountain_wolf","orc_fighter","orc_shaman"],["skeleton_warrior","shadow_assassin"],["orc_shaman","troll_chief"]]},
 {"name":"Home Is Here","zone":"Aurelis","map":"throne","level":45,"power":110,"gold":15000,"xp":3000,"cores":10,"story":"The Crown’s dead have reached the keep. Guard the refugees at the gate.","waves":[["skeleton_warrior","shadow_assassin","skeleton_warrior"],["orc_shaman","fallen_champion"],["shadow_assassin","forgotten_king"]]}]

func campaign_loot(index):
 var ch=CHAPTERS[index]
 return [int(ch.gold*.5),int(ch.xp*.5),0] if index<save_data.campaign else [ch.gold,ch.xp,ch.cores]

func chapter_strength(index):
 var chapter=CHAPTERS[index]
 if index<3:return chapter.power
 # A large level deficit leaves a party vulnerable, without locking entry.
 # Training the deployed heroes removes this penalty smoothly.
 var average=0.0
 for id in save_data.party:average+=combat_level(id)
 average/=maxi(1,save_data.party.size())
 var gap=clampf(1.0-average/chapter.level,0.0,1.0)
 return chapter.power*(1.0+gap*gap*(1.28 if index==3 else 1.8))

const SPIRE_GUARDS=["moonfang_wolf","dusk_knight","tempest_lich"]
const SPIRE_MINIBOSSES=["corrupted_knight","mountain_troll","undead_knight","lava_golem","infernal_knight"]
const SPIRE_BOSSES=["astral_colossus","swamp_wraith","cursed_guardian","ironridge_captain","flame_tyrant"]
const SPIRE_BURSTS=["cold_star_hit","alchemy_burst","frost_bottle","ground_breaker","the_big_one"]

func tower_grade(rank:int) -> int:
 return 2 if rank%10==0 else (1 if rank%5==0 else 0)

func tower_title(rank:int) -> String:
 var grade=tower_grade(rank)
 var title=encounter_pack(true,rank).back().capitalize()
 return (["","Miniboss   •   ","Boss   •   "][grade])+title

func tower_loot(rank):
 return [550+rank*110,325+rank*42,1+int(rank/4.0)]

var team=[]
var foes=[]
var sparks=[]
var active=0
var mode=0
var tier=1
var wave=1
var waves=1
var arena_map=""
var paused=false
var result=""
var reward=""
var playtime=0.0
var revive_time=0.0
var auto_attack=true
var auto_hold=0.0
var next_wave=0.0
var show_intro=0.0
var shake=0.0
var dodge_cd=0.0
var dodge_left=0.0
var dodge_dir=Vector2.RIGHT
var focus=null
var opponent=1
var selected_q=0
var chosen_d=0
var floor_d=1
var test_hero=0
var practice_party=true
var returning="village"
var boost=0.0
var practice_roster=[]
var multiplier=1.0
var mission_title=""
var win_gold=0
var win_xp=0
var win_cores=0
var enemy_count=0
var god_time=0.0
var down=0

func init_unit(id,kind,p,life,power,attack_range):
 return {"id":id,"kind":kind,"p":p,"hp":float(life),"maxhp":float(life),"power":float(power),"reach":attack_range,"dir":Vector2.RIGHT,"act":"stand","anim":0.0,"dur":.55,"cool":0.0,"skills":[0.0,0.0,0.0,0.0],"flash":0.0,"guard":0.0,"freeze":0.0,"dot":0.0,"tick":0.0,"inv":0.0,"cast":0.0,"aim":Vector2.ZERO,"rad":110,"boss":false,"speed":220.0,"taunt":0.0,"walk":false,"boost":0.0,"mind":1.5,"index":0,
  "flank":1.0 if id%2==0 else -1.0,"stance":tactic_for(id),"evade_cd":0.0,"evade_t":0.0,"evade_dir":Vector2.ZERO,"dodges":0}
# Starting gear supports four full level gains. Each rank opens more of
# the existing level curve. Keep a small gain for XP above that point.
func full_growth_through(rank):
 return 5.0+95.0*clampf(rank,0.0,15.0)/15.0

func supported_steps(id,rank):
 var earned=level(id)-1
 var full=full_growth_through(rank)-1.0
 return minf(earned,full)+.04*maxf(0.0,earned-full)

func base_attack(id,rank):
 return POWER[id]*(1+.055*supported_steps(id,rank))*(1+.11*rank)

func base_health(id,total):
 return HP[id]*(1+.066*supported_steps(id,total/3.0))*(1+.04*total)

func combat_level(id):
 return 1.0+.5*(supported_steps(id,item_rank(id,0))+supported_steps(id,armor_sum(id)/3.0))

func mate(id,p,hostile=false):
 var life=base_health(id,armor_sum(id))
 var dmg=base_attack(id,item_rank(id,0))
 if not hostile and 1 in practice_roster and 4 in practice_roster:life*=1.15
 if not hostile and id in [5,7] and 5 in practice_roster and 7 in practice_roster:dmg*=1.15
 return init_unit(id,"",p,life,dmg,REACH[id])
func dungeon_strength(kind,rank):
 return [1.8,1.1,2.65][kind]*pow(1.60,rank-1)
func encounter_pack(tower,rank):
 var pack=[]
 if tower:
  var grade=tower_grade(rank)
  var leader=SPIRE_GUARDS[rank%3]
  if grade==1:leader=SPIRE_MINIBOSSES[tower_theme(rank)]
  if grade==2:leader=SPIRE_BOSSES[tower_theme(rank)]
  var count=mini(5,1+int(rank/5.0))
  for n in count-1:pack.append(SPIRE_GUARDS[(rank+n+1)%3])
  pack.append(leader)
 else:
  pack=[MOBS[mini(9,int((rank-1)/10.0))]]
  if rank%5==0:pack.append("forgotten_king" if rank%10==0 else "troll_chief")
  elif rank>1:pack.append(MOBS[(rank+1)%5])
 return pack
var loot_notice=""
func combat(m,rank=1):
 loot_notice=""
 if m==7:
  if rank<1 or rank>CHAPTERS.size() or rank>save_data.campaign+1:
   notify("Complete the previous chapter first.")
   return
  campaign_index=rank-1
 reset_day()
 if m in [1,2,3]:
  if save_data.runs[m-1]>=int(rules.daily_attempts):
   notify("No attempts left here today.")
   return
  save_data.runs[m-1]+=1
  persist()
 returning=screen
 mode=m
 tier=rank
 screen="fight"
 buttons.clear()
 if m==7:
  arena_map=CHAPTERS[campaign_index].map
  mission_title=CHAPTERS[campaign_index].name
 else:
  arena_map=["forest","gold","xp","core","sunpit","sunpit","observatory"][mode]
  mission_title=QUESTS[selected_q] if m==0 else THEME[m]
 wave=1
 waves=3 if m in [1,2,3] else (2 if m==0 else 1)
 win_cores=0
 win_xp=0
 win_gold=0
 multiplier=1.0
 match mode:
  0:
   var contract=CONTRACTS[selected_q]
   multiplier=contract.power
   waves=contract.waves.size()
   win_gold=quest_gold(selected_q)
   win_xp=contract.xp
  1,2,3:
   multiplier=dungeon_strength(m-1,tier)
   win_gold=850*tier if m==1 else 0
   win_xp=1200*tier if m==2 else 260*tier
   win_cores=(2+tier) if m==3 else 0
  5:
   multiplier=1.05+.18*tier+.006*tier*tier
   if save_data.paid<int(rules.arena_rewards):
    win_gold=775+tier*125
    win_xp=420+tier*55
    win_cores=1+int(tier/5.0)
  6:
   arena_map=TOWER_MAPS[tower_theme(tier)]
   multiplier=1.3+.23*tier+.009*tier*tier
   var loot=tower_loot(tier)
   win_gold=loot[0]
   win_xp=loot[1]
   win_cores=loot[2]
  7:
   var chapter=CHAPTERS[campaign_index]
   var loot=campaign_loot(campaign_index)
   waves=chapter.waves.size()
   multiplier=chapter_strength(campaign_index)
   win_gold=loot[0]
   win_xp=loot[1]
   win_cores=loot[2]
 active=0
 last_lead=-1
 paused=false
 result=""
 reward=""
 playtime=0
 enemy_count=0
 next_wave=0
 auto_hold=0.0
 shake=0
 dodge_cd=0
 dodge_left=0.0
 goal=Vector2.ZERO
 team.clear()
 sparks.clear()
 var lineup=save_data.party if mode!=4 or practice_party else [test_hero]
 practice_roster=lineup.duplicate()
 var formation=[Vector2(483,501),Vector2(356,620),Vector2(260,423),Vector2(299,539)]
 if mode in [6,7]:formation=[Vector2(543,435),Vector2(413,646),Vector2(232,388),Vector2(170,636)]
 for j in lineup.size():
  var unit=mate(lineup[j],formation[j])
  unit.index=j
  unit.mind=1+j*.42
  team.append(unit)
 spawn_wave()
 snd("quest_accept")
 say(team[0].id,"start_1",true)

func spawn_wave():
 pair_used=false
 wave_started=playtime
 inbound.clear()
 focus=null
 auto_hold=0.0
 team[active].mind=0.0
 foes.clear()
 show_intro=1.4
 if mode==4:
  var b=mate(opponent,Vector2(1088,502),true)
  b.dir=Vector2.LEFT
  b.hp*=1.4*team.size()
  b.maxhp=b.hp
  b.speed=193
  b.mind=1.75
  b.evade_cd=.72
  foes.append(b)
  return
 var pack=[]
 match mode:
  0:
   pack=CONTRACTS[selected_q].waves[wave-1]
  1,2,3:
   var kind=["skeleton_warrior","field_hound","rock_beetle"][mode-1]
   pack=[kind,kind] if wave==1 else ([kind,["orc_shaman","shadow_assassin","skeleton_warrior"][mode-1],kind] if wave==2 else [BOSSES[mode-1]])
  5,6:
   pack=encounter_pack(mode==6,tier)
  7:pack=CHAPTERS[campaign_index].waves[wave-1]
 for i in pack.size():
  var k=pack[i]
  var grade=tower_grade(tier) if mode==6 and i==pack.size()-1 else 0
  var boss=(i==pack.size()-1) and (((mode<4 or mode==7) and wave==waves) or (mode==5 and tier%5==0) or grade>0)
  var life=(690.0 if boss else 291.0)*multiplier
  var damage=(105 if boss else 65)*pow(multiplier,.76)
  # Give starters time to read both waves before the first bounty. Add a
  # flat reserve in the solo arenas, so later floors keep their own curve.
  if (mode==0 and selected_q==0) or (mode==7 and tier==1):
   life*=1.42
   damage*=1.28
  if mode in [5,6]:
   life+=1280.0
   damage+=44.0
  # Later colosseum stages must survive four upgraded opening skills.
  if mode==5 and tier>40:
   var late=pow((tier-40)/60.0,2)
   life*=1.0+late*(6.0 if boss else .75)
   damage*=1.0+late*(.60 if boss else .10)
  var p=Vector2.ZERO
  if mode==6:
   var threat=tower_strength()
   life*=threat.x*(1.85 if grade==2 else 1.0)
   damage*=threat.y*(1.20 if grade==2 else 1.0)
   p=TOWER_POINTS[i]
  elif mode==7:p=[Vector2(982,422),Vector2(1210,636),Vector2(1270,384)][i]
  else:p=[Vector2(1060,467),Vector2(1260,604),Vector2(1300,364)][i]
  var f=init_unit(-1,k,p,life,damage,355 if k in ["orc_shaman","tempest_lich"] else (165 if boss else 117))
  f.dir=Vector2.LEFT
  f.boss=boss
  f.index=i
  f.flank=1.0 if i%2==1 else -1.0
  f.stance=2 if f.reach>300 else (1 if k in ["shadow_assassin","mountain_wolf","moonfang_wolf"] else 0)
  # Players get an opening before enemies start anticipating projectiles.
  f.evade_cd=1.1+i*.35
  if mode==6:
   f.spire_grade=grade
   f.spire_turn=0
   f.spire_special=false
   f.spire_marks=[]
  f.speed=minf(268,165+tier*6+(19 if boss else 0)+i*6)
  if k in ["field_hound","mountain_wolf","moonfang_wolf"]:f.speed=maxf(f.speed,228.0)
  f.cool=.34+i*.4
  if grade>0:f.cool=.45
  f.rad=158 if boss else 105
  foes.append(f)

func nearest(a,arr):
 var best=null
 var dist=INF
 for b in arr:
  if b.hp<=0:continue
  var gap=a.p.distance_to(b.p)-(1000 if b.taunt>0 else 0)
  if gap<dist:
   dist=gap
   best=b
 return best
func hero_target(a):
 if focus!=null and focus.hp<=0:focus=null
 if a.index==active:
  if focus!=null:return focus
  if not auto_attack:return nearest(a,foes)
 return tactical_target(a,foes)

# Distance remains important. A nearby kill, healer or active cast can draw
# an attacker off the front line. Explicit orders above take precedence.
func tactical_target(a,group):
 var pick=null
 var best=INF
 for b in group:
  if b.hp<=0:continue
  var dist=a.p.distance_to(b.p)
  var wounded=1.0-clampf(b.hp/b.maxhp,0,1)
  var score=dist
  if a.stance==1 or a.id==6:
   score-=315*wounded
   if b.id==7 or b.kind in ["orc_shaman","tempest_lich"]:score-=108
  elif a.stance==2:
   if b.cast>0:score-=132
   if dist<b.reach+65:score-=85
  else:
   score-=157*wounded
   if b.cast>0 and a.id in [1,2,3,4,5]:score-=74
  if b.hp<=a.power and dist<=a.reach+80:score-=175
  if b.inv>.15:score+=460
  if b.guard>.2:score+=98
  if b.taunt>0:score-=3000
  if score<best:
   best=score
   pick=b
 return pick

func pair_member(id):
 for ally in team:
  if ally.id==id and ally.hp>0 and ally.freeze<=0:return ally
 return null

func pair_choice():
 if pair_used or team.size()<2 or active>=team.size() or next_wave>0:return -1
 var first=-1
 var lead_pair=-1
 for i in PAIRS.size():
  var pair=PAIRS[i]
  if pair_member(pair[0])==null or pair_member(pair[1])==null:continue
  if team[active].id==pair[0] or team[active].id==pair[1]:
   if last_lead==pair[0] or last_lead==pair[1]:return i
   if lead_pair<0:lead_pair=i
  if first<0:first=i
 return lead_pair if lead_pair>=0 else first

# A shared charge per wave. Switching the lead picks which pair spends it.
func paired_skill(automatic=false):
 if screen!="fight" or paused or result!="" or pair_used:return false
 var chosen=pair_choice()
 if chosen<0:return false
 var pair=PAIRS[chosen]
 var a=pair_member(pair[0])
 var b=pair_member(pair[1])
 var target=hero_target(team[active])
 if target==null or target.inv>0:return false
 if automatic:
  if not auto_attack or auto_hold>0 or goal!=Vector2.ZERO or playtime-wave_started<1.05:return false
  if minf(a.p.distance_to(target.p),b.p.distance_to(target.p))>455:return false
  # Save the healing combo until somebody needs it or the fight drags on.
  if chosen==3 and playtime-wave_started<4.5 and not team.any(func(f):return f.hp>0 and (f.dot>0 or f.hp<.82*f.maxhp)):return false
 pair_used=true
 var force=(a.power+b.power)*(1+.035*(save_data.talent[a.id]+save_data.talent[b.id]))
 var spot=target.p-Vector2(0,70)
 for member in [a,b]:
  member.dir=member.p.direction_to(target.p)
  animate(member,"ultimate",.74)
  member.cool=maxf(member.cool,.64)
  member.mind=maxf(member.mind,.68)
 say(a.id,"shout",true)
 match chosen:
  0:
   fx("sun_spear",spot,306,.66)
   fx("fire_bottle",spot,257,.82)
   snd("fire",-12)
   for f in foes:
    if f.hp<=0 or f.inv>0 or f.p.distance_to(target.p)>305:continue
    f.dot=maxf(f.dot,3.25)
    f.tick=maxf(f.tick,force*.34)
    hurt(f,force*1.72)
  1:
   snd("slam",-11)
   fx("ground_breaker",spot,365,.78)
   for friend in team:
    if friend.hp<=0:continue
    friend.guard=maxf(friend.guard,3.8)
    fx("shield_wall",friend.p-Vector2(0,76),146,.76)
   for f in foes:
    if f.hp<=0 or f.inv>0 or f.p.distance_to(target.p)>320:continue
    f.cast=0
    f.freeze=maxf(f.freeze,.85 if f.boss else 1.7)
    hurt(f,force*1.38)
  2:
   snd("swing_3",-11)
   fx("magic_arrow",spot,166,.24,a.p-Vector2(0,80))
   fx("thousand_cuts",spot,272,.72)
   hurt(target,force*(3.6 if target.hp<.42*target.maxhp else 2.55))
  3:
   snd("heal",-12)
   for friend in team:
    if friend.hp<=0:continue
    friend.dot=0
    friend.freeze=0
    heal(friend,.28)
   for f in foes:
    if f.hp<=0:continue
    fx("spark_node",f.p-Vector2(0,68),153,.58)
    hurt(f,force*1.24)
  4:
   snd("slam",-12)
   fx("sun_spear",spot,255,.64)
   fx("ground_breaker",spot,361,.83)
   var origin=target.p
   for f in foes:
    if f.hp<=0 or f.inv>0 or f.p.distance_to(origin)>238:continue
    f.cast=0
    f.freeze=maxf(f.freeze,.66 if f.boss else 1.5)
    f.p=(f.p+a.p.direction_to(f.p)*(36 if f.boss else 116)).clamp(Vector2(134,floor_limit()),Vector2(1360,682))
    hurt(f,force*1.83)
 return true

func pair_button():
 var chosen=pair_choice()
 if chosen<0 or not foes.any(func(f):return f.hp>0):return
 var pair=PAIRS[chosen]
 framed_face(pair[0],49,151,52,true)
 framed_face(pair[1],108,151,52,true)
 crest_button("party",pair[2],275,151,262,62,["pair"],true,22)
 key_badge(435,151,"T")

func animate(a,act,dur):
 a.anim=dur
 a.dur=dur
 a.act=act
func fx(k,point,w,life=.5,origin=null):
 sparks.append([k,point,w,life,life,origin])
func hurt(a,amount):
 if a.hp<=0 or a.inv>0:return
 var victim=a.id>=0 and a in team
 if victim:amount*=1.0-.01*equipment_reduction(a.id)
 # Late campaign waves punish endless healing loops. Pressure resets when
 # the next wave arrives, so teams with enough damage see little or none.
 if victim and mode==7 and tier>=4:
  amount*=1.0+clampf((playtime-wave_started-21.0)*.046,0.0,3.0)
 var damage=maxi(1,int(round(amount*(.36 if a.guard>0 else 1.0))))
 a.hp=max(0.0,a.hp-damage)
 a.flash=.12
 if victim:
  shake=.105
  if a.index==active:
   snd("player_hurt",-16)
   if randf()<.34:say(a.id,"ouch")
 elif a.hp<=0:
  enemy_count+=1
  snd("hit",-13)
  fx("cold_star_hit",a.p-Vector2(0,50),128)
 if a.hp<=0:
  a.cast=0
  if victim:say(a.id,"kneel")
func heal(a,ratio):
 if a.hp<=0:return
 var bonus=minf(a.maxhp-a.hp,a.maxhp*ratio)
 a.hp+=bonus
 fx("mend",a.p-Vector2(0,57),82,.75)
func floor_limit():return 355 if mode==6 else 290
func move_unit(a,d,dt,speed):
 if d.length()<.02:return
 a.walk=true
 a.dir=d.normalized()
 a.p=(a.p+a.dir*dt*speed).clamp(Vector2(134,floor_limit()),Vector2(1360,682))
func basic(a,b,hostile=false):
 if b==null or a.cool>0 or a.anim>0 or a.freeze>0 or a.hp<=0:return
 if a.p.distance_to(b.p)>a.reach:return
 a.dir=a.p.direction_to(b.p)
 animate(a,"attack",.42)
 a.cool=.7 if a.id!=6 else .47
 if not hostile and 0 in practice_roster and 3 in practice_roster:a.cool/=1.1
 if a.id in [2,3,5,7]:
  fx({2:"arrow",3:"flask",5:"spark_bolt",7:"cold_star"}[a.id],b.p-Vector2(0,65),98,.24,a.p-Vector2(0,84))
  snd("bow",-20)
 else:
  snd("swing_1",-17)
  fx("shield_bash",b.p-Vector2(0,56),72,.24)
 var crit=randf()<(.23 if not hostile and 6 in practice_roster and 2 in practice_roster else .08)
 hurt(b,a.power*(1.5 if crit else 1.0)*(1.32 if a.boost>0 else 1.0))
func skill(a,j,hostile=false):
 if paused or result!="" or a.hp<=0 or a.freeze>0 or a.skills[j]>0 or a.anim>.25:return
 var friends=foes if hostile else team
 var targets=team if hostile else foes
 var b=tactical_target(a,targets) if hostile else hero_target(a)
 if b==null:return
 var code=KIT[a.id][j]
 var at=b.p
 var dist=a.p.distance_to(at)
 var support=code in ["mend","circle_of_light","dawnlight","brave_brew","war_cry","shield_wall","lions_bastion","challenge","smoke","second_breath"]
 if not support and dist>maxf(360,a.reach+130) and j<3 and code not in ["leap","shadow_step"]:
  if not hostile and a.index==active:notify("Move closer to use "+code.capitalize())
  return
 if code=="second_breath" and not friends.any(func(x):return x.hp<=0):
  if not hostile and a.index==active:notify("Second Breath revives a fallen ally.")
  return
 var dir=a.p.direction_to(at)
 a.dir=dir
 a.skills[j]=CD[j]
 animate(a,code if j<3 else "ultimate",.61 if j<3 else .93)
 a.cool=.64
 var power=a.power*(1+.14*save_data.talent[a.id])*(1.32 if a.boost>0 else 1.0)
 var mult=[1.85,2.25,2.4,4.1][j]
 if not hostile and a.index==active:
  say(a.id,code if j<3 else "shout",true)
  snd("cast" if a.reach>300 else "swing",-10)
  if j==3:shake=.18
 elif randf()<.34:say(a.id,"cry_1")
 if support:
  if code in ["mend","circle_of_light","dawnlight","second_breath"]:
   var mastery=.02*save_data.talent[a.id]
   snd("heal")
   if code=="mend":
    var low=a
    for f in friends:
     if f.hp>0 and f.hp/f.maxhp<low.hp/low.maxhp:low=f
    heal(low,.38+mastery)
   elif code=="second_breath":
    for f in friends:
     if f.hp<=0:
      f.hp=f.maxhp*(.45+mastery)
      f.inv=2
      fx(code,f.p-Vector2(0,68),180,1.2)
      break
   else:
    for f in friends:heal(f,(.8 if j==3 else .28)+mastery)
  elif code in ["war_cry","brave_brew"]:
   for f in friends:f.boost=6.0
   if code=="war_cry":a.taunt=4
  elif code=="challenge":
   a.taunt=6
   a.guard=maxf(a.guard,4.0)
   for f in targets:f.cast=0
  else:
   for f in friends:
    if code=="lions_bastion":f.inv=5
    else:f.guard=5
  fx(code,a.p-Vector2(0,55),305 if j==3 else 207,1.1)
  return
 if code in ["leap","shadow_step","thousand_cuts"]:
  a.p=(at-dir*88).clamp(Vector2(134,floor_limit()),Vector2(1360,682))
  # A short dash should never cancel a longer protective effect.
  a.inv=maxf(a.inv,.48)
 var rad=455 if j==3 else (260 if code in ["whirl","cleave","storm_cloud","arrow_rain","ground_breaker","frost_bottle","fire_bottle"] else 90)
 if code in ["chain_spark","split_arrow"]:rad=650
 var center=a.p if code=="whirl" else at
 if code=="whirl":rad=360
 if code in ["flurry","shield_bash","pinning_shot","shadow_step"]:mult+=.56
 # Ranged impact follows the visible projectile. A committed swing lands
 # at its original location, allowing a real sidestep without a targeting HUD.
 var delay=.42 if j==3 and code!="thousand_cuts" else (.32 if a.reach>300 and dist>185 else 0.0)
 if a.reach>300:
  fx({2:"magic_arrow",3:"flask",5:"spark_bolt",7:"cold_star"}[a.id],at-Vector2(0,65),157,maxf(.18,delay),a.p-Vector2(0,86))
 var hit={"time":delay,"code":code,"center":center,"rad":maxf(120,rad) if delay>0 else rad,"hostile":hostile,"power":power,"mult":mult,"ultimate":j==3}
 if delay>0:inbound.append(hit)
 else:land_skill(hit)
 snd("slam" if j==3 else ("fire" if a.id==3 else "shockwave"),-17)

func land_skill(hit):
 var targets=team if hit.hostile else foes
 var hostile=hit.hostile
 var code=hit.code
 var power=hit.power
 var mult=hit.mult
 var effect="spark_node" if code=="chain_spark" else code
 fx(effect,hit.center-Vector2(0,103 if hit.ultimate else 57),352 if hit.ultimate else 210,.93 if hit.ultimate else .6)
 for other in targets:
  if other.hp<=0 or other.inv>0 or other.p.distance_to(hit.center)>hit.rad:continue
  if code in ["shield_bash","pinning_shot","ground_breaker","frost_bottle","gust"]:
   other.cast=0
   other.freeze=1 if other.boss else 2
  if code in ["poisoned_blades","fire_bottle","storm_cloud"]:
   other.dot=3.6
   other.tick=power*.49
  var scale=mult
  if not hostile and code=="flurry" and 1 in practice_roster and other.freeze>0:scale+=.5
  hurt(other,power*scale)



func toggle_auto():
 if paused or result!="":return
 auto_attack=not auto_attack
 focus=null
 auto_hold=0.0
 if auto_attack:goal=Vector2.ZERO
 if not team.is_empty():
  team[active].mind=0
  team[active].walk=false

func switch_to(j):
 if j>=team.size() or team[j].hp<=0:return
 if active!=j:
  last_lead=team[active].id
  dodge_left=0.0
 active=j
 team[j].evade_t=0.0
 team[j].mind=0.0
 auto_hold=0.0
 goal=Vector2.ZERO
 focus=null
 say(team[j].id,"start_2",true)
func dodge():
 if paused or result!="" or dodge_cd>0 or next_wave>0:return
 var a=team[active]
 if a.hp<=0 or a.freeze>0 or not foes.any(func(f):return f.hp>0):return
 dodge_left=.18
 dodge_dir=keys_dir()
 if dodge_dir==Vector2.ZERO:dodge_dir=-a.dir
 a.inv=max(.47,a.inv)
 dodge_cd=2.3
 auto_hold=.55
 focus=null
 goal=Vector2.ZERO
 snd("dodge")

# Only explicit click orders set focus. Auto can immediately acquire another
# living target, while a manual order ends as soon as its target falls.
func healing_order(friends):
 var low=1.0
 var hurt_count=0
 var order=[]
 for f in friends:
  if f.hp<=0:
   if order.is_empty():order.append(2)
   continue
  low=minf(low,f.hp/f.maxhp)
  if f.hp<f.maxhp*.84:hurt_count+=1
 if low<.35 or hurt_count>=3:order.append(3)
 if hurt_count>1:order.append(1)
 if low<.78:order.append(0)
 if hurt_count==1 and low<.6:order.append(1)
 if low<.55 and 3 not in order:order.append(3)
 return order

func auto_skill(a,b,hostile=false):
 if a.anim>0 or a.mind>0 or b==null:return
 var friends=foes if hostile else team
 var enemies=team if hostile else foes
 var gap=a.p.distance_to(b.p)
 # Preserve a short footwork window between casts. Interrupts and healing
 # can preempt it. Finish exposed targets with a basic attack when possible.
 if a.id!=7 and b.cast<=0:
  if a.cool>.08:return
  if gap<=a.reach and b.hp<=a.power and b.guard<=0:return
  if b.inv>.12:return
 var order=[]
 var bold=a.stance==1
 var careful=a.stance==2
 if a.id==7:
  order=healing_order(friends)
  if careful and order.is_empty() and friends.any(func(f):return f.hp>0 and f.hp<.89*f.maxhp):order.append(0)
 elif gap<=a.reach+82:
  var crowd=0
  var under_attack=false
  for f in enemies:
   if f.hp<=0:continue
   if f.p.distance_to(b.p)<440:crowd+=1
   if f.cast>0:under_attack=true
  var major=b.boss or crowd>1 or b.hp>a.power*(3.0 if bold else 4.1)
  var opening=playtime-wave_started<1.55
  if opening and not b.boss and not bold:major=false
  var exposed=a.inv<=0 and a.guard<=0
  # Interrupt casts before spending a long ultimate, especially on guard.
  if not bold and b.cast>0 and b.freeze<=0:
   if a.id in [1,2,3,5]:order.append(1)
   if a.id==4:order.append(0)
  if a.id==4:
   if exposed and (under_attack or a.hp<a.maxhp*.55 or careful):order.append(1)
   if exposed and (major or a.hp<a.maxhp*.5):order.append(3)
   if exposed:order.append(2)
   order.append(0)
   if exposed:order.append(1)
  elif b.inv<=0:
   if a.id==6 and exposed and a.hp<a.maxhp*(.78 if careful else .47):order.append(2)
   if major and (not careful or b.boss or crowd>1):order.append(3)
   if a.id in [1,3] and a.boost<=0 and (friends.size()>1 or careful):order.append(2)
   if a.id in [0,2,5] and crowd>1:order.append(2)
   if a.id==6 and gap<a.reach:order.append(1)
   order.append_array([0,1])
   if a.id in [0,2,5]:order.append(2)
 elif a.id in [0,6] and gap<(645 if bold else (405 if careful else 549)):
  order=[1 if a.id==0 else 0]
 for j in order:
  if a.skills[j]>0:continue
  skill(a,j,hostile)
  if a.skills[j]>0:
   a.cool=maxf(a.cool,a.dur+(.17 if bold else .26))
   a.mind=(.83 if bold else (1.28 if careful else 1.03)) + (.17 if hostile else 0.0)
   return
 a.mind=.14

func incoming_point(a,hostile,window):
 for hit in inbound:
  if hit.hostile==hostile or hit.time>window:continue
  if a.p.distance_to(hit.center)<hit.rad:return hit.center
 if not hostile:
  for e in foes:
   if e.hp<=0 or e.cast<=0 or e.cast>window or e.freeze>0:continue
   if e.get("spire_special",false):
    for point in e.spire_marks:
     if a.p.distance_to(point)<e.rad:return point
   elif a.p.distance_to(e.aim)<e.rad:return e.aim
 return Vector2.ZERO

# Compare actual reachable endpoints so nobody rolls into a wall.
func escape_heading(a,point,enemy,hostile=false):
 var away=point.direction_to(a.p)
 if away.is_zero_approx():away=enemy.p.direction_to(a.p)
 if away.is_zero_approx():away=Vector2.RIGHT
 var best=Vector2.ZERO
 var score=-INF
 var hazards=[]
 for hit in inbound:
  if hit.hostile!=hostile and hit.time<.56:hazards.append([hit.center,hit.rad])
 if not hostile:
  for caster in foes:
   if caster.hp<=0 or caster.cast<=0 or caster.cast>.56 or caster.freeze>0:continue
   var centers=caster.spire_marks if caster.get("spire_special",false) else [caster.aim]
   for center in centers:hazards.append([center,caster.rad])
 for i in 8:
  var dir=away.rotated(i*PI/4)
  var dest=(a.p+dir*142).clamp(Vector2(134,floor_limit()),Vector2(1360,682))
  var value=dest.distance_to(point)
  for hazard in hazards:
   if dest.distance_to(hazard[0])<hazard[1]+12:value-=245
  if a.reach>300 or a.stance==2:value+=dest.distance_to(enemy.p)*.36
  else:value-=absf(dest.distance_to(enemy.p)-a.reach*.8)*.32
  if value>score:
   best=dir
   score=value
 return best

func evade_threat(a,enemy,hostile,d,controlled=false):
 if a.evade_t<=0:
  if a.evade_cd>0 or a.inv>0 or a.anim>.15 or a.cast>0:return false
  if controlled and dodge_cd>0:return false
  if a.guard>0 and a.hp>.45*a.maxhp:return false
  var point=incoming_point(a,hostile,[.19,.135,.24][a.stance])
  if point==Vector2.ZERO:return false
  a.evade_dir=escape_heading(a,point,enemy,hostile)
  a.evade_t=.18
  a.evade_cd=[3.9,5.1,3.15][a.stance]+(1.6 if hostile else 0.0)
  a.inv=.31
  a.dodges+=1
  if controlled:
   dodge_cd=2.3
   dodge_dir=a.evade_dir
   snd("dodge",-16)
  # Committed enemies do not roll during a swing or a cast. After an
  # evasion, hold their next attack briefly so players can punish it.
  a.cool=maxf(a.cool,.43)
  a.mind=maxf(a.mind,.43)
 var step=minf(d,a.evade_t)
 move_unit(a,a.evade_dir,step,790)
 a.evade_t-=step
 return true

# Keep the attack lane clear. During recovery, step around a target to give
# allies space or back out to bow range. Keep the same flank until a wall
# blocks it, so attacking from the north never flips to south every frame.
func reposition(a,b,d,speed,hostile=false):
 var gap=a.p.distance_to(b.p)
 var forward=a.p.direction_to(b.p)
 if forward.is_zero_approx():forward=Vector2.RIGHT
 var ranged=a.reach>300
 var ideal=a.reach*([.77,.56,.89][a.stance] if ranged else .80)
 var side=forward.orthogonal()*a.flank
 var limit=floor_limit()
 var next=a.p+side*36
 if next.y<limit or next.y>682 or next.x<134 or next.x>1360:
  var other=a.p-side*36
  if other.y>=limit and other.y<=682 and other.x>=134 and other.x<=1360:
   a.flank=-a.flank
   side=-side
 var squad=foes if hostile else team
 var spread=Vector2.ZERO
 for friend in squad:
  if friend==a or friend.hp<=0:continue
  var apart=a.p.distance_to(friend.p)
  if apart<164:spread+=friend.p.direction_to(a.p)*(1.0-apart/164.0)
 if gap>a.reach:
  # Flankers cut around the front. Others take a straighter line to the fight.
  var angle=.36 if a.id==6 or a.kind in ["shadow_assassin","mountain_wolf","moonfang_wolf"] else .13
  var heading=forward+side*angle+spread*.78
  move_unit(a,heading,d,speed)
  return
 if a.cool<=.055:return
 # A wounded support keeps distance even when its target is stationary.
 var backstep=ranged and gap<ideal-35
 if a.stance==2 and a.hp<a.maxhp*.46 and gap<146:backstep=true
 var adjust=clampf((gap-ideal)/maxf(44.0,ideal*.34),-1,1)
 var heading=side*.85+forward*adjust+spread*1.55
 if backstep:heading=side*.52-forward+spread*.58
 # Move clear of a committed swing even while the dodge is cooling down.
 var threat=incoming_point(a,hostile,.55)
 if threat!=Vector2.ZERO and a.evade_cd>.1:
  heading=escape_heading(a,threat,b,hostile)
 elif a.id==4 and not hostile and squad.size()>1 and not backstep:
  # Torren moves between a vulnerable backliner and the nearest threat.
  var protect=null
  for member in squad:
   if member.hp<=0 or member.reach<=300:continue
   if protect==null or member.p.distance_to(b.p)<protect.p.distance_to(b.p):protect=member
  if protect!=null:
   var guard_at=b.p+b.p.direction_to(protect.p)*ideal
   if guard_at.distance_to(a.p)>30:heading=a.p.direction_to(guard_at)
 # Draw a clean step instead of shuffling against a corner.
 if a.p.x<=137:heading.x=maxf(0,heading.x)
 if a.p.x>=1357:heading.x=minf(0,heading.x)
 if a.p.y<=limit+3:heading.y=maxf(0,heading.y)
 if a.p.y>=679:heading.y=minf(0,heading.y)
 move_unit(a,heading,d,speed*(.72 if ranged else .61))

func controlled_step(a,d):
 var dir=keys_dir()
 var held=Input.is_key_pressed(KEY_SPACE)
 var b=hero_target(a)
 auto_hold=maxf(0.0,auto_hold-d)
 if a.evade_t>0:
  var step=minf(a.evade_t,d)
  move_unit(a,a.evade_dir,step,790)
  a.evade_t-=step
  return
 # A roll lasts 180 ms. Consume the last fractional frame as well,
 # independently of the party's cooldown and the hero's Auto evasions.
 if dodge_left>0:
  var step=minf(dodge_left,d)
  move_unit(a,dodge_dir,step,990)
  dodge_left-=step
  return
 if dir!=Vector2.ZERO:
  goal=Vector2.ZERO
  focus=null
  auto_hold=.32
  move_unit(a,dir,d,342)
  if held:basic(a,hero_target(a))
  return
 if held:goal=Vector2.ZERO
 if goal!=Vector2.ZERO:
  auto_hold=.32
  if a.p.distance_to(goal)<=maxf(10.0,d*340.0):
   a.p=goal
   goal=Vector2.ZERO
  else:move_unit(a,goal-a.p,d,340)
  return
 if b==null:return
 var autonomous=auto_attack and auto_hold<=0 and not held
 if not autonomous and not held and focus==null:return
 if autonomous and evade_threat(a,b,false,d,true):return
 if autonomous and team.size()>1 and not pair_used and paired_skill(true):return
 if autonomous:auto_skill(a,b)
 if a.anim>0 or b.hp<=0:return
 if autonomous:
  reposition(a,b,d,325)
 elif a.p.distance_to(b.p)>a.reach*.92:
  move_unit(a,b.p-a.p,d,325)
 basic(a,b)

func think(a,hostile):
 var target=tactical_target(a,team if hostile else foes)
 if target==null:return
 if evade_threat(a,target,hostile,dt_now):return
 auto_skill(a,target,hostile)
 if a.anim<=0:
  reposition(a,target,dt_now,240,hostile)
  if not a.walk:a.dir=a.p.direction_to(target.p)
  basic(a,target,hostile)
var dt_now=0.0
# Lock impact positions at cast time so moving or dodging can avoid the hit.
func spire_windup(a,target):
 a.spire_special=true
 a.spire_turn+=1
 a.aim=target.p
 a.spire_marks=[a.aim]
 if a.spire_grade==2:
  for member in team:
   if member.hp>0 and member!=target:a.spire_marks.append(member.p)
 a.cast=1.2 if a.spire_grade==2 else .94
 a.rad=117 if a.spire_grade==2 else 137
 snd("cast",-17)

func spire_impact(a):
 var dash=a.spire_grade==1
 if dash:
  a.p=(a.aim-a.dir*63).clamp(Vector2(134,floor_limit()),Vector2(1360,682))
 animate(a,"attack2",.65)
 for mark_pos in a.spire_marks:
  fx("ground_breaker" if dash else SPIRE_BURSTS[tower_theme(tier)],mark_pos-Vector2(0,46),a.rad*1.95,.64)
 for member in team:
  if member.hp<=0:continue
  for mark_pos in a.spire_marks:
   if member.p.distance_to(mark_pos)<a.rad:
    hurt(member,a.power*(1.32 if dash else 1.48))
    break
 snd("slam" if dash else "shockwave",-12)
 a.spire_special=false
 a.spire_marks.clear()
 a.cool=1.15

func monster_step(a,d):
 var target=tactical_target(a,team)
 if target==null:return
 if evade_threat(a,target,true,d):return
 if a.cast>0:
  a.cast-=d
  if a.cast<=0:
   if mode==6 and a.spire_special:
    spire_impact(a)
    return
   animate(a,"attack1",.46)
   fx("shield_bash",a.aim-Vector2(0,46),120,.28)
   for f in team:
    if f.hp>0 and f.p.distance_to(a.aim)<a.rad:
     hurt(f,a.power)
   a.cool=maxf(.58,1.38-.046*tier)
  return
 if a.anim>0:return
 a.dir=a.p.direction_to(target.p)
 if mode==6 and a.spire_grade>0 and a.cool<=0 and a.spire_turn%3==0:
  if a.spire_grade==2 or a.p.distance_to(target.p)<515:
   spire_windup(a,target)
   return
 if a.p.distance_to(target.p)>a.reach or a.cool>0:
  reposition(a,target,d,a.speed,true)
 else:
  # Stagger the pack's windups so a single roll cannot evade the whole pack.
  if foes.any(func(f):return f!=a and f.hp>0 and f.cast>.40 and f.aim.distance_to(target.p)<96):
   a.cool=.23
   return
  if mode==6 and a.spire_grade>0:
   a.spire_turn+=1
   a.spire_special=false
   a.spire_marks.clear()
   a.rad=142 if a.spire_grade==1 else 158
  a.cast=.77 if a.boss else .62
  a.aim=target.p
var advance_in=0.0

func tower_next_tick(dt):
 if screen!="fight" or mode!=6 or result!="Victory" or paused:return
 advance_in=maxf(0,advance_in-dt)
 if advance_in<=.0001:advance_tower()

func advance_tower():
 if screen=="fight" and mode==6 and result=="Victory":
  auto_attack=true
  fight_tower_floor()

func fight_tower_floor():
 advance_in=0.0
 combat(6,save_data.tower)
 returning="arena"

func show_tower_clear():
 var next=save_data.tower
 var style=tower_theme(next)
 panel(Rect2(346,204,908,490),true)
 image_at("spire/spire",800,215,60,141)
 ink("Floor %d cleared"%tier,Vector2(800,322),42,GOLD,true)
 var lines=Array(reward.split("\n"))
 for i in lines.size():txt(lines[i],800,380+38*i,22,LIGHT)
 draw_line(Vector2(435,450),Vector2(1165,450),EDGE,1.2)
 txt("Floor %d    •    "%next+TOWER_NAMES[style],800,488,23,LIGHT,0,true)
 txt("Next battle in %d seconds"%ceili(advance_in) if advance_in>1 else "Next battle in 1 second",800,530,19,GOLD)
 bevel(Rect2(490,557,620,10),4,Color("0d0816"),EDGE,1)
 if advance_in>.02:draw_rect(Rect2(493,560,614*advance_in/5.0,4),TOWER_COLORS[style].lerp(Color.WHITE,.36))
 btn("Quit",604,625,270,["leave"],false,70,24)
 crest_button("continue","Continue",968,625,306,76,["next_floor"])

func defeat_panel():
 var stage=("Floor %d    •    "%tier+TOWER_NAMES[tower_theme(tier)]) if mode==6 else mission_title
 image_at("crests/defeat",800,429,1056,594)
 ink("Defeat",Vector2(800,410),48,Color("ffca93"),true)
 txt(stage,800,465,23,GOLD,0,true)
 txt("Your climb has stopped. Floor %d is still open."%tier if mode==6 else reward,800,514,20,LIGHT)
 if mode==6:
  btn("Quit",625,596,270,["leave"],false,67,24)
  crest_button("retry","Retry Floor",964,596,299,73,["retry_tower"])
 else:
  btn("Village",625,596,252,["go","village"])
  cta("Return",963,596,296,["leave"])

func finish(win):
 if result!="":return
 result="Victory" if win else "Defeat"
 if mode==4:result="Sparring won" if win else "Sparring lost"
 paused=false
 buttons.clear()
 if win:
  snd("quest_complete")
  say(team[active].id,"won_1",true)
  if mode==4:
   reward="Practice only  •  No gold or attempts spent"
   return
  if mode in [1,2,3]:save_data.dungeon_mask=int(save_data.get("dungeon_mask",0))|(1<<(mode-1))
  if mode==0:save_data.quests=int(save_data.quests)|(1<<selected_q)
  if mode==5:
   if win_gold>0:save_data.paid+=1
   save_data.arena=min(100,tier+1)
  if mode==6:
   save_data.tower=tier+1
   advance_in=5.0
  var first_clear=mode==7 and tier>save_data.campaign
  if first_clear:save_data.campaign=tier
  save_data.gold+=win_gold
  save_data.cores+=win_cores
  var gained=[]
  for f in team:
   var lvl=level(f.id)
   save_data.xp[f.id]+=win_xp
   if level(f.id)>lvl:gained.append(NAMES[f.id]+" Lv. "+str(level(f.id)))
  reward="+%d gold    •    +%d XP each" % [win_gold,win_xp]
  if win_cores>0:reward+="    •    +%d "%win_cores+("core" if win_cores==1 else "cores")
  if mode==5 and win_gold==0:reward="Today's three arena rewards are complete."
  if first_clear:
   reward+="\n"+("Aurelis stands. The guild has a home." if tier==CHAPTERS.size() else "Unlocked   •   "+CHAPTERS[tier].name)
  loot_notice=award_loot(mode,tier,win_gold,win_xp,win_cores)
  if gained.size()>0:reward+="\n"+", ".join(gained)
  persist()
 else:
  reward="Use Shift to dodge or switch to another guildmate."
  snd("player_hurt")
func update_combat(d):
 if paused or result!="":return
 dt_now=d
 playtime+=d
 if mode==4 and playtime>=90 and next_wave<=0 and foes.any(func(f):return f.hp>0):
  result="Sparring draw"
  reward="Time is up. Both sides are still standing."
  buttons.clear()
  return
 show_intro-=d
 dodge_cd-=d
 shake-=d
 for e in sparks:e[3]-=d
 sparks=sparks.filter(func(x):return x[3]>0)
 for i in range(inbound.size()-1,-1,-1):
  var hit=inbound[i]
  hit.time-=d
  if hit.time<=0:
   inbound.remove_at(i)
   land_skill(hit)
 if not team.any(func(f):return f.hp>0):
  finish(false)
  return
 if team[active].hp<=0:
  for j in team.size():
   if team[j].hp>0:
    switch_to(j)
    break
 if not foes.any(func(f):return f.hp>0):
  dodge_left=0.0
  if next_wave<=0:next_wave=1.03
  next_wave-=d
  if next_wave<=0:
   if wave==waves:finish(true)
   else:
    wave+=1
    for f in team:
     var first_battle=(mode==0 and selected_q==0) or (mode==7 and tier==1)
     if f.hp>0:heal(f,.06 if first_battle else .18)
    goal=Vector2.ZERO
    spawn_wave()
  return
 for a in team+foes:
  if a.hp<=0:continue
  a.walk=false
  for k in ["freeze","flash","inv","guard","taunt","boost","cool","mind","anim","evade_cd"]:a[k]=maxf(0,a[k]-d)
  for j in 4:a.skills[j]=maxf(0.0,a.skills[j]-d)
  if a.dot>0:
   var old=ceili(a.dot)
   a.dot-=d
   if ceili(a.dot)<old:hurt(a,a.tick)
  if a.freeze>0 or a.hp<=0:continue
  if a.id<0:
   monster_step(a,d)
  elif a==team[active] and a in team:
   controlled_step(a,d)
  else:think(a,a in foes)
 for group in [team,foes]:
  for f in group:
   if f.hp<=0:continue
   for b in group:
    if b==f or b.hp<=0:continue
    var sep=f.p.distance_to(b.p)
    if sep<87:f.p=(f.p+f.p.direction_to(b.p)*(sep-87)*3*d).clamp(Vector2(130,floor_limit()),Vector2(1360,682))
func battle_tap(p):
 if paused or result!="":return
 # Several enemies can share the tap radius. Select the body nearest
 # the pointer, independent of which monster entered the wave first.
 focus=null
 var best=110.0*110.0
 for f in foes:
  if f.hp<=0:continue
  var distance=p.distance_squared_to(f.p-Vector2(0,65))
  if distance<best:
   focus=f
   best=distance
 if focus!=null:
  auto_hold=0.0
  goal=Vector2.ZERO
  return
 goal=p.clamp(Vector2(134,floor_limit()),Vector2(1360,682))
func draw_fighter(a):
 var is_hero=a.id>=0
 var ally=a in team
 var current=ally and a.index==active
 var p=a.p
 var s=1.22 if is_hero else (1.57 if a.boss else .99)
 if mode==6 and a.boss:s=1.25 if a.spire_grade==1 else 1.4
 var anim=a.act if a.anim>0 else ("walk" if a.walk else "stand")
 var t=1.0-a.anim/a.dur if a.anim>0 else -1
 # Let a monster wind up through its own attack frames. There is no
 # targeting overlay, and a player can still move or interrupt the swing.
 if not is_hero:
  if a.cast>0:
   var special=a.get("spire_special",false)
   anim="attack2" if special else "attack1"
   var duration=(1.2 if a.get("spire_grade",0)==2 else .94) if special else (.77 if a.boss else .62)
   t=.36*clampf(1-a.cast/duration,0,1)
  elif a.anim>0 and anim in ["attack1","attack2"]:
   t=.36+.64*t
 var tint=Color(1.7,.58,.52) if a.flash>0 else (Color(.54,.83,1.4) if a.freeze>0 else Color.WHITE)
 if a.hp<=0:
  if ally:hero(a.id,p,Vector2.DOWN,"kneel",.98,s,Color(.65,.57,.64))
  return
 oval(p,61*s,15*s,Color("0905148f"))
 if current:ring(p,76,GOLD)
 if a.guard>0 or a.inv>0:ring(p,65,Color("66e9ff"))
 if is_hero:hero(a.id,p,a.dir,anim,t,s,tint)
 else:
  var row=beasts[a.kind][anim]
  var j=clampi(int(t*row.size()),0,row.size()-1) if t>=0 else int(age*9)%row.size()
  sprite(tex("foes/"+a.kind),row[j],p,s,a.dir.x<0,tint)
 var top=p-Vector2(0,171*s)
 if a.boss:top.y=maxf(top.y,141)
 if not ally:bar(top.x-51,top.y,102,9,a.hp/a.maxhp,GREEN if ally else Color("ea4d42"))
 if current:
  crest_arrow(top+Vector2(0,10))
 if not ally and (a.boss or is_hero):txt(NAMES[a.id] if is_hero else a.kind.capitalize(),top.x,top.y-20,19,GOLD)
func key_badge(x,y,k):
 draw_circle(Vector2(x,y),15,Color("120e19"))
 draw_arc(Vector2(x,y),15,0,TAU,36,EDGE,1.8,true)
 txt(k,x,y,17,GOLD)
func battlefield():
 bg(arena_map)
 if mode==6:tower_art(tower_theme(tier),age,tier)
 if mode in [1,2,3]:dress_floor(mode+4,tier)
 if shake>0:draw_set_transform(Vector2(randf_range(-3,3),randf_range(-2,2)))
 var units=team+foes
 units.sort_custom(func(l,r):return l.p.y<r.p.y)
 for a in units:draw_fighter(a)
 for e in sparks:
  if not art.fx.has(e[0]):continue
  var ar=art.fx[e[0]].at
  var v=1-e[3]/e[4]
  var fr=ar[clampi(int(v*ar.size()),0,ar.size()-1)]
  if fr[2]<3:continue
  var dest=e[1] if e[5]==null else e[5].lerp(e[1],v)
  var w=minf(e[2],fr[2]*2.6)
  var h=w*fr[3]/fr[2]
  var rot=0.0 if e[5]==null else (e[1]-e[5]).angle()
  draw_set_transform(dest,rot)
  draw_texture_rect_region(tex("guild/fx/"+e[0]),Rect2(-w/2,-h/2,w,h),Rect2(fr[0],fr[1],fr[2],fr[3]))
  draw_set_transform(Vector2.ZERO)
 panel(Rect2(20,18,443,91))
 txt(mission_title,43,48,25,LIGHT,-1,true)
 var extra="Wave %d / %d" % [wave,waves]
 if mode in [1,2,3]:extra+="    •    Level %d    •    Run %d / 2" % [tier,save_data.runs[mode-1]]
 if mode==5:extra="Stage "+str(tier)+" / 100"
 if mode==6:extra="Floor "+str(tier)+"   •   "+TOWER_NAMES[tower_theme(tier)]
 if mode==7:extra="Chapter %d    •    "%tier+extra
 if mode==4:extra="No rewards   •   %d seconds left" % ceili(maxf(0,90-playtime))
 txt(extra,45,82,18,GOLD,-1)
 pair_button()
 if mode in [6,7] and foes.size()>0:
  encounter_meter()
 crest_button("pause","Pause",1476,57,205,62,["pause"])
 crest_button("auto","Auto "+("On" if auto_attack else "Off"),1230,57,221,65,["auto"],auto_attack)
 if show_intro>0 and age>=until and mode not in [6,7]:
  image_at("ui/kit/button_fight",800,145,261,57)
  txt("Wave "+str(wave) if waves>1 else "Fight",800,145,24,LIGHT,0,true)
 fade_rect(Rect2(0,654,1600,246),"08051200","060411fc")
 for j in team.size():
  var a=team[j]
  party_portrait(j,team.size(),a.id,level(a.id),a.hp,a.maxhp,1.0-a.skills[3]/CD[3],j==active,["switch",j])
 btn("Dodge" if dodge_cd<=0 else "%.1f s"%dodge_cd,1481,672,186,["dodge"],false,55,21)
 var controlled=team[active]
 for j in 4:
  var x=1504
  var y=172+129*j
  var name=KIT[controlled.id][j]
  var cd=controlled.skills[j]
  var code={"chain_spark":"spark_node"}.get(name,name)
  var frames=art.fx[code].at
  var fr=frames[ICON_FRAME.get(code,0)]
  var box=Rect2(x-82,y-47,164,119)
  var over=box.has_point(get_local_mouse_position())
  draw_rect(Rect2(x-42,y-42,84,84),Color("302538") if over else Color("161524"))
  var sc=65.0/maxf(fr[2],fr[3])
  var size=Vector2(fr[2],fr[3])*sc
  draw_texture_rect_region(tex("guild/fx/"+code),Rect2(Vector2(x,y)-size/2,size),Rect2(fr[0],fr[1],fr[2],fr[3]),Color(1.6,1.6,1.6))
  if cd>0:
   draw_rect(Rect2(x-40,y-40,80,80),Color("0a071ac2"))
   txt("%.1f"%cd,x,y,25,LIGHT)
  frame_square(x,y,93,true,Color(.55,.55,.66) if cd>0 else (Color(1.42,1.38,1.28) if over else Color.WHITE))
  key_badge(x-46,y-32,"QERF"[j])
  var title=name.capitalize()
  var fs=mini(18,floori(18.0*153/maxf(1,sans.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)))
  ink(title,Vector2(x,y+58),fs,LIGHT,false,5)
  mark(box,["skill",j])
 if paused or result!="":
  buttons.clear()
  draw_rect(Rect2(0,0,1600,900),Color("080412ae"))
  if result=="Victory" and loot_notice!="" and (age>=until or toast!=loot_notice):
   var banner_y=746 if mode==6 else 716
   if mode==6:
    panel(Rect2(408,banner_y-29,784,58),true)
    txt(loot_notice,800,banner_y,21,GOLD)
   else:
    panel(Rect2(321,banner_y-32,638,64),true)
    txt(loot_notice,640,banner_y,19,GOLD)
    crest_button("bag_open","Backpack",1126,banner_y,284,68,["open_bag"])
  if result=="Victory" and mode==6:
   show_tower_clear()
   return
  if result=="Defeat":
   defeat_panel()
   return
  panel(Rect2(365,249,870,410),true)
  txt("Paused" if paused else result,800,322,48,GOLD,0,true)
  var lines=["Space to approach and attack   •   Shift to dodge","Q E R F for skills   •   1–4 to switch"] if paused else Array(reward.split("\n"))
  if paused and mode in [1,2,3]:lines.append("Leaving uses the current attempt.")
  for i in lines.size():txt(lines[i],800,408+i*40,21)
  if paused:
   btn("Retreat",601,572,262,["leave"])
   crest_button("resume","Resume",958,572,295,74,["pause"],true)
  else:
   btn("Village",615,572,263,["go","village"])
   cta("Continue",977,572,319,["leave"])

const TOWER_MAPS=["observatory","canopy","rime","clockwork","solarium"]
const TOWER_NAMES=["Astral Observatory","Emerald Canopy","Frost Citadel","Clockwork Forge","Sunlit Sanctum"]
const TOWER_COLORS=[Color("b073ff"),Color("7debaa"),Color("75cdff"),Color("ff6731"),Color("ffd881")]
const TOWER_POINTS=[Vector2(1074,491),Vector2(1205,626),Vector2(1301,385),Vector2(890,662),Vector2(900,381)]

func tower_theme(rank:int) -> int:
 return int((maxi(1,rank)-1)/10.0)%TOWER_MAPS.size()

func tower_strength():
 # A bigger or better-trained party invites sturdier guards. Most of the benefit
 # of training and recruiting stays with the player, especially when solo.
 var companions=save_data.party.size()-1
 var experience=0.0
 for id in save_data.party:
  experience+=combat_level(id)-1
 experience/=save_data.party.size()
 return Vector2((1+.34*companions)*(1+.007*experience),(1+.075*companions)*(1+.0018*experience))

const FLOOR_PROPS=[["atlas","crescent"],["urn","ivy"],["ice","shield"],["wheel","vent"],["sun","laurel"],["chest","bullion"],["lectern","books"],["crystal","orb"]]
const FLOOR_LIGHT=[Color("8871e8"),Color("87c560"),Color("8acfec"),Color("e78433"),Color("ffca71"),Color("ecaf4e"),Color("789bff"),Color("c37bf8")]
const FLOOR_SHADE=[Color("9f99c8"),Color("bdd596"),Color("aac9e3"),Color("c48670"),Color("f8dab3"),Color("b88866"),Color("8582c6"),Color("aa79c8")]

func floor_prop(style,index,anchor,extent,mirror=false):
 var light=FLOOR_LIGHT[style]
 var shade_color=FLOOR_SHADE[style]
 var base=Vector2(anchor.x,anchor.y-extent*.035)
 oval(base,extent*.42,extent*.103,Color(.03,.012,.06,.32))
 oval(base,extent*.32,extent*.062,Color(.02,.01,.06,.36))
 aura(base-Vector2(0,extent*.38),extent*.8,extent*.68,Color(light,.13))
 draw_set_transform(base,0,Vector2(-1 if mirror else 1,1))
 image_at("fixtures/"+FLOOR_PROPS[style][index],0,-extent*.46,extent,extent,shade_color.lerp(Color.WHITE,.22))
 draw_set_transform(Vector2.ZERO)

func dress_floor(style,floor_no):
 # The perimeter changes within each set of ten. The middle is reserved for movement.
 var n=posmod(floor_no-1,10)
 var a=n%2
 var left=[201,296,161,411,249,311,192,458,224,248][n]
 var right=[1316,1273,1338,1220,1320,1238,1327,1176,1280,1320][n]
 var rear=[315,339,331,342,324,298,310,337][style]
 var extent=[98,108,117,112,99,115,113,109][style]
 floor_prop(style,a,Vector2(left,rear),extent)
 floor_prop(style,1-a,Vector2(right,rear),extent,true)
 if n in [1,3,4,6,8,9]:floor_prop(style,1-a,Vector2(left+80,rear+5),extent*.68)
 if n in [2,4,5,7,8,9]:floor_prop(style,a,Vector2(right-79,rear+5),extent*.7,true)
 if n in [4,9]:
  floor_prop(style,0,Vector2(79,681),110,true)
  floor_prop(style,1,Vector2(1349,692),100)
 if n==9:floor_prop(style,1,Vector2(545,rear-7),extent*.85)
 if style>=5:
  floor_prop(style,1-a,Vector2(72,497),122)
  var light=FLOOR_LIGHT[style]
  for i in 33:
   var px=69+fposmod(i*135.34+age*6,1320)
   var py=704-fposmod(i*74.12+age*(12+i%9),535)
   draw_circle(Vector2(px,py),1.3+.61*sin(age+i),Color(light,.49+.27*sin(age*1.4+i)))
  for x in [left,right]:aura(Vector2(x,rear-52),94,81,Color(light,.13+.05*sin(age*2)))

func tower_art(style:int,clock_time:float,floor_no:int):
 dress_floor(style,floor_no)
 for side in [0,1]:
  var x=61 if side==0 else 1518
  var col=TOWER_COLORS[style]
  col.a=.32+.09*sin(clock_time*2.8+side)
  if side==1 and screen=="fight":continue
  var y=520+18*posmod(floor_no-1,5)
  oval(Vector2(x,y),53,12,Color("0b081896"))
  var obj=tex("spire/"+("prism" if style==0 else TOWER_MAPS[style]))
  var w=minf(116,242.0*obj.get_width()/obj.get_height())
  var h=w*obj.get_height()/float(obj.get_width())
  draw_texture_rect(obj,Rect2(x-w*.5,y-h,w,h),false,FLOOR_SHADE[style].lerp(Color.WHITE,.31))
  aura(Vector2(x,y-h*.83),93,88,col)
 if style==0:
  for x in [373,1227]:image_at("spire/banner",x,115,76,135)
 for j in 35:
  var dy=fposmod(j*63.2+clock_time*(8 if style==4 else (36 if style==2 else 17)+j%10),555)
  var p=Vector2(46+fposmod(j*217.7+sin(clock_time+j)*14,1444),dy if style in [1,2] else 555-dy)
  var col=TOWER_COLORS[style].lerp(Color.WHITE,.45)
  col.a=.47+.27*sin(j+clock_time*2)
  if style==4 and j%3==0:jewel(p.x,p.y,3.1,col)
  else:draw_circle(p,1.6+sin(j*18.5+clock_time)*.83,col)
 fade_rect(Rect2(0,0,1600,134),"090517de","09051700")

func encounter_meter():
 # During multi-enemy waves the bar shows remaining combined life.
 var total=0.0
 var remaining=0.0
 var boss_name=""
 var alive=0
 for e in foes:
  total+=e.maxhp
  remaining+=maxf(0,e.hp)
  if e.hp>0:alive+=1
  if e.boss and e.hp>0:boss_name=e.kind.capitalize()
 var ratio=clampf(remaining/maxf(1,total),0,1)
 var title=boss_name if alive==1 and boss_name!="" else ("Tower Guard" if mode==6 else "Enemy Wave")
 if mode==6 and boss_name!="":title=tower_title(tier)
 if alive>1:title+="   •   "+str(alive)+" left"
 if alive==0:title="Floor cleared" if mode==6 else "Wave cleared"
 ink(title,Vector2(793,39),20 if title.length()>32 else 24,Color("ffebbf"),true)
 var x=503
 var w=572
 bevel(Rect2(x,61,w,25),11,Color("180d1b"),GOLD,1.6)
 var span=(w-12)*ratio
 if span>1:
  bevel(Rect2(x+6,66,span,15),minf(span*.49,7),Color("bb123b"),Color.TRANSPARENT)
  if span>16:fade_rect(Rect2(x+13,66,span-14,15),"ff9872","ae1135")
 for t in 3:draw_line(Vector2(x+w*(t+1)/4,66),Vector2(x+w*(t+1)/4,81),Color("230b12ad"),2)
 for at in [x,x+w]:
  jewel(at,73,13,Color("241424"),GOLD,1.8)
  jewel(at,73,7,RED,GOLD,1)
 var stat=str(ceili(ratio*100))+"%"
 ink(stat,Vector2(792,106),17,LIGHT,false,4)

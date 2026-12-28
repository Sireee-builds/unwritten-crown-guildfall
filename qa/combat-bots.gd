extends SceneTree

# Application data and audio are isolated even on a developer machine.
class BotArena:
 extends "res://combat.gd"
 func save_path():
  return "user://qa-no-files-are-written/unused.json"
 func persist():
  pass
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)

var a
var checks=0
var failed=0
var battle_count=0
var dt=.05
func _initialize():
 run.call_deferred()
func expect(value,msg):
 checks+=1
 if not value:
  failed+=1
  print("FAIL ",msg)
func run():
 a=BotArena.new()
 root.add_child(a)
 seed(1340528)
 skill_checks()
 switch_checks()
 quest_checks()
 spar_checks()
 dungeon_checks()
 tower_checks()
 tower_attacks()
 arena_checks()
 endgame_checks()
 print("RESULT checks=",checks," failures=",failed," bot_battles=",battle_count)
 a.queue_free()
 await process_frame
 quit(1 if failed else 0)

# Spend available active skills, lock to nearest enemy by clicking it.
func play(seconds=90,inputs=true):
 battle_count+=1
 for step in range(int(seconds/dt)):
  if not a.result.is_empty():break
  var hero=a.team[a.active]
  if inputs and step%5==0 and hero.hp>0:
   var enemy=a.nearest(hero,a.foes)
   if enemy!=null and enemy.hp>0:
    if a.focus==null or a.focus.hp<=0:
     a.battle_tap(enemy.p-Vector2(0,65))
    var opts=[3,2,1,0]
    if hero.id==7:opts=[2,0,1,3] if hero.hp<hero.maxhp*.6 else [2]
    for j in opts:
     if hero.skills[j]<=0:
      a.skill(hero,j)
      if hero.skills[j]>0:break
  a.update_combat(dt)
 expect(a.team.all(func(u):return u.hp>=0 and u.hp<=u.maxhp+.0001),"party hp outside expected range")
 expect(a.foes.all(func(u):return u.hp>=0 and u.hp<=u.maxhp+.0001),"enemy hp outside expected range")
 expect(a.team.all(func(u):return u.p.is_finite()),"fighter location invalid")
 expect(a.result!="","no resolution within %ss, mode %d hero %d vs %s" % [seconds,a.mode,a.team[0].id,a.foes[0].kind if a.foes[0].id<0 else str(a.foes[0].id)])
 return a.result

func skill_checks():
 for id in 8:
  for idx in 4:
   a.profile(true)
   a.save_data.party=[id,(id+1)%8]
   a.enter("quests")
   a.combat(0)
   var main=a.team[0]
   main.p=a.foes[0].p-Vector2(70,0)
   main.hp*=.33
   if id==7 and idx==2:a.team[1].hp=0
   var ability=a.KIT[id][idx]
   a.skill(main,idx)
   expect(main.skills[idx]>0 and main.anim>0,"unavailable skill "+ability)
   expect(a.art.people[a.rules.heroes[id]].has(main.act),"missing sprite "+main.act)
   var icon={"chain_spark":"spark_node"}.get(ability,ability)
   expect(a.art.fx.has(icon) and a.art.fx[icon].at.size()>a.ICON_FRAME.get(icon,0),"missing icon "+icon)
   for fx in a.sparks:expect(a.art.fx.has(fx[0]),"bad FX "+fx[0])
   var cd=main.skills[idx]
   main.anim=0
   a.skill(main,idx)
   expect(main.anim==0 and main.skills[idx]==cd,"gated skill duplicated "+ability)
   if id==7 and idx==2:expect(a.team[1].hp>0,"revival failed")
 print("Tested all 32 skills, sprites and icon frame references")

func switch_checks():
 a.profile(true)
 a.combat(0)
 for i in [1,2,3,0]:
  a.switch_to(i)
  expect(a.active==i,"manual switch rejected")
 a.team[1].hp=0
 a.switch_to(1)
 expect(a.active==0,"fallen hero switch allowed")
 a.team[0].hp=0
 a.update_combat(dt)
 expect(a.active==2,"hero auto-switch failed")
 a.paused=true
 var timer=a.playtime
 a.update_combat(.7)
 expect(a.playtime==timer,"pause failed")
 a.paused=false
 a.combat(0)
 var dodger=a.team[0]
 var other=a.team[1]
 var start=other.p
 a.dodge()
 a.switch_to(1)
 a.update_combat(dt)
 if other.p.x<start.x:print("TRACE swapped mid-dodge, new hero dx=",other.p.x-start.x," hero.inv=",other.inv," original.inv=",dodger.inv)
 expect(other.p.x>=start.x,"dodge movement applied to wrong hero after switching")
 a.profile(false)
 a.combat(0)
 a.battle_tap(a.team[0].p+Vector2(11.5,0))
 for step in 8:a.update_combat(.07)
 expect(a.goal==Vector2.ZERO,"click target overshot and oscillated at low fps")
 a.profile(false)
 a.combat(0)
 var dir=a.foes[0].p-a.team[0].p
 a.battle_tap(a.team[0].p+dir.normalized()*135)
 for i in 5:a.update_combat(.05)
 expect(a.team[0].p.x>483,"click movement failed")

func quest_checks():
 var wins=0
 for k in 20:
  a.profile(false)
  a.selected_q=0
  a.enter("quests")
  a.combat(0)
  if play(60,false)=="Victory":
   wins+=1
   expect(a.save_data.gold==6400 and a.save_data.xp[0]==350,"first quest payout")
   a.finish(true)
   expect(a.save_data.gold==6400,"duplicate rewards")
   a.combat(0)
   expect(a.win_gold==650,"replay first clear")
 print("First quest Halla auto-only victories ",wins,"/20")
 for q in 3:
  a.profile(true)
  a.selected_q=q
  a.enter("quests")
  a.combat(0)
  var out=play()
  expect(out=="Victory","quest %d not clearable with QA party" % q)
  print("Quest ",q+1," ",out," t=",snapped(a.playtime,.01))
 a.selected_q=0

func spar_checks():
 a.practice_party=false
 var wins=0
 for i in 8:
  var scores=[]
  for j in 8:
   a.profile(false)
   var unchanged=JSON.stringify(a.save_data)
   a.test_hero=i
   a.opponent=j
   a.enter("arena")
   a.combat(4)
   var result=play(120)
   if result=="Sparring won":wins+=1
   expect(JSON.stringify(a.save_data)==unchanged,"sparring changed progress")
   scores.append("+" if result=="Sparring won" else ("-" if result=="Sparring lost" else ("=" if result!="" else "?")))
  print("Solo ",a.NAMES[i]," ","".join(scores))
 print("Solo wins ",wins,"/64")
 a.practice_party=true
 for j in 8:
  a.profile(true)
  a.opponent=j
  a.enter("arena")
  a.combat(4)
  var result=play(120)
  print("Team vs ",a.NAMES[j]," ",result," t=",snapped(a.playtime,.01))

func dungeon_checks():
 for m in [1,2,3]:
  var previous=0
  var wins=[]
  for rank in range(1,11):
   a.profile(true)
   a.enter("dungeons")
   a.combat(m,rank)
   expect(a.multiplier>previous,"non-increasing dungeon strength")
   previous=a.multiplier
   var result=play()
   if result=="Victory":
    wins.append(rank)
    expect(a.wave==3 and a.foes[-1].boss,"missing dungeon boss")
    expect(a.save_data.runs[m-1]==1,"attempt paid twice")
    expect(a.save_data.gold==200000+(850*rank if m==1 else 0),"incorrect gold")
    expect(a.save_data.cores==80+(2+rank if m==3 else 0),"incorrect cores")
    for i in a.save_data.party:
     expect(a.save_data.xp[i]==5400+(1200 if m==2 else 260)*rank,"incorrect experience")
  print("QA dungeon ",m," clear tiers ",wins)
 a.profile(true)
 for m in [1,2,3]:
  for rank in [1,10,5]:
   a.enter("dungeons")
   a.combat(m,rank)
   expect(a.screen==("dungeons" if rank==5 else "fight"),"daily quota bypassed")
 expect(a.save_data.runs==[2,2,2],"shared dungeon counters")
 a.save_data.day="1980-01-01"
 a.reset_day()
 expect(a.save_data.runs==[0,0,0],"next day failed")

func tower_checks():
 var prev_hp=[0.0,0.0,0.0]
 var prev_dmg=[0.0,0.0,0.0]
 var wins=[]
 for floor_no in range(1,51):
  a.profile(true)
  a.enter("arena")
  a.save_data.tower=floor_no
  a.combat(6,floor_no)
  var boss=a.foes[-1]
  var grade=2 if floor_no%10==0 else (1 if floor_no%5==0 else 0)
  var label=" on floor "+str(floor_no)
  expect(a.tower_grade(floor_no)==grade and boss.spire_grade==grade and boss.boss==(grade>0),"tower boss cadence"+label)
  expect(a.foes.size()==mini(5,1+int(floor_no/5.0)),"tower enemy count"+label)
  for guard in a.foes.slice(0,-1):
   expect(not guard.boss and guard.spire_grade==0 and guard.kind in a.SPIRE_GUARDS,"extra tower boss"+label)
  expect(boss.maxhp>prev_hp[grade] and boss.power>prev_dmg[grade],"tower progression by grade"+label)
  if grade>0:expect(boss.maxhp>a.foes[0].maxhp and boss.power>a.foes[0].power,"elite scaling"+label)
  prev_hp[grade]=boss.maxhp
  prev_dmg[grade]=boss.power
  var result=play()
  if result=="Victory":wins.append(floor_no)
  expect(a.save_data.tower==floor_no+(1 if result=="Victory" else 0),"wrong tower rewards")
 print("QA tower cleared ",wins)
func tower_attacks():
 var kinds=[]
 for rank in range(5,51,5):
  a.profile(true)
  a.enter("arena")
  a.combat(6,rank)
  var leader=a.foes.back()
  var full=rank%10==0
  var label=" on floor "+str(rank)
  expect(leader.kind not in kinds and a.beasts.has(leader.kind) and a.beasts[leader.kind].has("attack2"),"unique animated leader"+label)
  kinds.append(leader.kind)
  var origin=Vector2(907,501)
  var starts=[Vector2(600,501),Vector2(596,501),Vector2(258,450),Vector2(367,634)]
  for i in a.team.size():
   a.team[i].hp=1000000
   a.team[i].p=starts[i]
  leader.p=origin
  leader.cool=0
  a.monster_step(leader,.05)
  expect(leader.cast>0 and leader.spire_special and leader.spire_marks.size()==(4 if full else 1),"telegraph"+label)
  a.team[3].p=Vector2(1340,412)
  a.monster_step(leader,leader.cast+.01)
  var damage=roundi(leader.power*(1.48 if full else 1.32))
  expect(leader.act=="attack2" and not leader.spire_special and leader.spire_marks.is_empty(),"special resolution"+label)
  expect((leader.p==origin)==full,"miniboss dash"+label)
  expect(a.team[0].hp==1000000-damage and a.team[1].hp==1000000-damage,"single hit in overlapping zones"+label)
  expect(a.team[2].hp==1000000-(damage if full else 0) and a.team[3].hp==1000000,"eruption and dodge"+label)
  for turn in range(1,4):
   leader.anim=0
   leader.cool=0
   leader.p=Vector2(662,501)
   a.monster_step(leader,.05)
   expect(leader.cast>0 and leader.spire_special==(turn==3),"special cooldown"+label)
   a.monster_step(leader,leader.cast+.01)
   expect(leader.act==("attack2" if turn==3 else "attack1"),"attack rotation"+label)
func arena_checks():
 a.profile(true)
 for rank in range(1,6):
  a.enter("arena")
  var gold=a.save_data.gold
  a.combat(5,rank)
  var result=play()
  expect(result=="Victory","early arena failed")
  expect(a.save_data.paid==min(rank,3),"arena payout limit")
  expect((a.save_data.gold>gold)==(rank<=3),"incorrect arena gold")
 for rank in range(1,101):
  a.combat(5,rank)
  expect(a.foes[-1].boss==(rank%5==0),"boss cadence stage "+str(rank))
  expect(a.foes.all(func(mon):return a.beasts.has(mon.kind)),"arena monster missing")
 print("Arena daily payouts and 100 encounter lineups checked")


func endgame_checks():
 var cleared=0
 for m in [1,2,3]:
  for rank in range(1,11):
   a.profile(true)
   for attr in ["weapon","armor","talent"]:a.save_data[attr].fill(15)
   a.save_data.xp.fill(59400)
   a.enter("dungeons")
   a.combat(m,rank)
   var result=play()
   expect(result=="Victory","Max-level party could not clear dungeon "+str(m)+" tier "+str(rank))
   if result=="Victory":cleared+=1
   expect(a.level(0)==100,"level cap exceeded")
 print("Endgame dungeon wins ",cleared,"/30")
 for rank in [60,80,100]:
  a.profile(true)
  for attr in ["weapon","armor","talent"]:a.save_data[attr].fill(15)
  a.save_data.xp.fill(59400)
  a.save_data.arena=rank
  a.enter("arena")
  a.combat(5,rank)
  var result=play()
  if rank==100:expect(a.playtime>8.0,"Final arena boss dies on opening burst")
  print("Max party vs Arena stage ",rank," ",result," t=",snapped(a.playtime,.01))
  expect(a.save_data.arena==min(100,rank+(1 if result=="Victory" else 0)),"arena rank")


 # Probe the final stage under different crit rolls with the same maxed party.
 var final_wins=0
 var elapsed=0.0
 for sample in 12:
  seed(100+sample)
  a.profile(true)
  for attr in ["weapon","armor","talent"]:a.save_data[attr].fill(15)
  a.save_data.xp.fill(59400)
  a.save_data.arena=100
  a.enter("arena")
  a.combat(5,100)
  if play()=="Victory":final_wins+=1
  elapsed+=a.playtime
 expect(final_wins>0,"No final arena wins")
 expect(elapsed/12>8,"Final stage consistently too fast")
 print("Arena 100 repeat trials ",final_wins,"/12 wins, mean duration ",snapped(elapsed/12,.01)," seconds")

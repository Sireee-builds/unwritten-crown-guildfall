extends SceneTree

# Exercise the release scene with deterministic steps and no user saves.
class Trial:
 extends "res://main.gd"
 func persist():pass
 func save_path():return "user://guildfall-tests/no-controls-file.json"
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)

var a
var checks=0
var failures=0
var views=0
const DT=.05

func _initialize():
 run.call_deferred()

func verify(ok,description):
 checks+=1
 if not ok:
  failures+=1
  if failures<=24:print("FAIL ",description)

func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 views+=1
 var screen=Rect2(0,0,1600,900)
 verify(a.buttons.size()>0,"No clickable controls on "+a.screen)
 for i in a.buttons.size():
  var rect=a.buttons[i][0]
  verify(screen.encloses(rect) and rect.has_area(),str("Invalid hitbox ",a.buttons[i][1]))
  for j in i:
   verify(not rect.intersects(a.buttons[j][0]),str("Control overlap ",a.buttons[i][1]," ",a.buttons[j][1]))

func click(action):
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 verify(false,str("Missing ",action," on ",a.screen," ",a.result))
 return false

func tick(n):
 # Let the live scene choose the active timer, including the tower countdown.
 for i in n:a._process(DT)

func start_quest():
 a.profile(false)
 a.enter("quests")
 a.selected_q=0
 a.execute(["start",0])
 verify(a.mode==0 and a.screen=="fight" and a.team.size()==1,"Solo starter battle")
 await frame()
 if a.auto_attack:
  click(["auto"])
  await frame()
 verify(not a.auto_attack,"Cannot disable Auto")

func test_disabled():
 await start_quest()
 var hero=a.team[0]
 var start=hero.p
 tick(8)
 verify(start==hero.p,"Auto off moved the idle player")
 # Place a foe in range for long enough to catch unrequested basic attacks or skills.
 var enemy=a.foes[0]
 enemy.p=hero.p+Vector2(92,0)
 var hp=enemy.hp
 tick(38)
 verify(start==hero.p,"Auto off moved the player when an enemy approached")
 verify(enemy.hp==hp and hero.skills.all(func(cd):return cd==0),"Auto off attacked without an order")
 a.tap(enemy.p-Vector2(0,65))
 tick(8)
 verify(enemy.hp<hp,"Explicit target command failed with Auto off")

func test_auto():
 await start_quest()
 var hero=a.team[0]
 var initial=hero.p
 var distance=initial.distance_to(a.foes[0].p)
 verify(distance>hero.reach,"Auto approach fixture already in reach")
 click(["auto"])
 verify(a.auto_attack,"Cannot enable Auto")
 var attacked=false
 var cast=false
 var moved=false
 var waves_seen={}
 var damaged={}
 # Do not use any additional orders or preselect an enemy.
 for frame_id in 1800:
  if a.result!="":break
  waves_seen[a.wave]=true
  tick(1)
  moved=moved or hero.p.x>initial.x+24
  attacked=attacked or hero.act=="attack"
  cast=cast or hero.skills.any(func(cd):return cd>0)
  for j in a.foes.size():
   var foe=a.foes[j]
   if foe.hp<foe.maxhp:damaged[Vector2i(a.wave,j)]=true
 verify(moved,"Auto did not close the initial gap")
 verify(attacked,"Auto never used a basic attack")
 verify(cast,"Auto never activated a hero skill")
 verify(damaged.has(Vector2i(1,0)) and damaged.has(Vector2i(1,1)),"Auto did not hit both opening enemies")
 verify(waves_seen.size()==2 and damaged.has(Vector2i(2,0)),"Auto did not find the next wave")
 verify(a.result=="Victory" and a.save_data.gold==6400,"Auto did not win the starter quest and collect its reward")
 print("Hands-free Halla: ",a.result," in ",snapped(a.playtime,.01)," s, basic=",attacked," skill=",cast," enemies hit=",damaged.size())

func test_pause_and_override():
 await start_quest()
 click(["auto"])
 tick(3)
 var hero=a.team[0]
 var destination=Vector2(220,603)
 var gap=hero.p.distance_to(destination)
 a.tap(destination)
 tick(4)
 verify(hero.p.distance_to(destination)<gap-15,"Ground click did not override auto pursuit")
 await frame()
 click(["pause"])
 await frame()
 verify(a.paused,"Pause did not engage")
 var time=a.playtime
 var party=a.team.duplicate(true)
 var enemies=a.foes.duplicate(true)
 var goal=a.goal
 var auto_state=a.auto_attack
 var target=a.foes[0].p
 var cooldown=a.dodge_cd
 a.tap(Vector2(160,497))
 tick(120)
 verify(a.paused and a.playtime==time,"Pause advanced the combat clock")
 verify(a.team==party and a.foes==enemies,"Fighter HP, movement or abilities changed during pause")
 verify(goal==a.goal and cooldown==a.dodge_cd and auto_state==a.auto_attack,"Pause leaked a command")
 click(["pause"])
 tick(5)
 verify(not a.paused and a.playtime>time,"Resume did not restart combat")
 verify(a.foes[0].p!=target or hero.p!=party[0].p,"Movement stayed frozen after Resume")
 print("Manual targeting, ground movement and six paused seconds checked")

func floor_start(rank):
 a.enter("arena")
 a.arena_tab=2
 a.save_data.tower=rank
 a.combat(6,rank)

func test_floors():
 a.profile(true)
 var used_maps={}
 for rank in range(1,101):
  floor_start(rank)
  var label="Tower floor "+str(rank)
  var expected_theme=int((rank-1)/10.0)%5
  var expected_size=mini(5,1+floori(rank/5.0))
  verify(a.tower_theme(rank)==expected_theme,label+" incorrect theme")
  verify(a.arena_map==a.TOWER_MAPS[expected_theme],label+" incorrect battlefield")
  used_maps[a.arena_map]=true
  verify(a.foes.size()==expected_size,label+" incorrect enemy count")
  verify(a.mode==6 and a.tier==rank,label+" incorrect mode or rank")
  for i in a.foes.size():
   var unit=a.foes[i]
   verify(unit.maxhp>0 and unit.power>0 and a.beasts.has(unit.kind),label+" invalid enemy")
   verify(unit.p.is_finite() and unit.p.x<=1360 and unit.p.y>=a.floor_limit() and unit.p.y<=682,label+" enemy outside playable area")
   for j in i:verify(unit.p.distance_to(a.foes[j].p)>60,label+" enemies spawned together")
  if rank in [1,4,5,9,10,11,14,15,19,20,21,30,31,40,41,50,51,100]:await frame()
 verify(used_maps.size()==5,"Expected five distinct tower maps")
 print("100 floor layouts, five maps and two complete theme cycles verified")

func scaled_pack(size,lv):
 a.profile(true)
 a.save_data.party=[0,1,2,7].slice(0,size)
 a.save_data.xp.fill((lv-1)*600)
 floor_start(20)
 return a.foes.map(func(unit):return [unit.kind,unit.maxhp,unit.power])

func compare_packs(small,big,note):
 verify(small.size()==5 and big.size()==5,note+" expected five guards")
 for i in mini(small.size(),big.size()):
  verify(small[i][0]==big[i][0],note+" guard identity changed")
  verify(small[i][1]<big[i][1],note+" health did not increase")
  verify(small[i][2]<big[i][2],note+" damage did not increase")

func test_scaling():
 for count in range(1,4):
  compare_packs(scaled_pack(count,10),scaled_pack(count+1,10),"Party size "+str(count)+" -> "+str(count+1))
 for count in [1,4]:
  compare_packs(scaled_pack(count,1),scaled_pack(count,40),"Higher level, party of "+str(count))
 print("Compared health and damage for all five guards by party size and level")

func test_continuous_tower():
 a.profile(true)
 floor_start(10)
 a.finish(true)
 var payout=a.save_data.duplicate(true)
 verify(a.result=="Victory" and payout.tower==11,"Tower victory failed to unlock the next floor")
 tick(97)
 verify(a.tier==10 and a.result=="Victory","Tower advanced before five seconds")
 tick(6)
 verify(a.screen=="fight" and a.mode==6 and a.tier==11 and a.result=="","Tower did not auto-advance after five seconds")
 verify(a.arena_map==a.TOWER_MAPS[1],"Tower auto-advance missed the theme transition")
 # Starting the new floor can reveal its new creatures. All old notes and
 # every other field (including XP, currency, gear and tower rank) must match.
 var entered=payout.duplicate(true)
 for enemy in a.foes:
  if enemy.kind in entered.journal:continue
  var note=a.save_data.journal.get(enemy.kind,{})
  verify(not note.is_empty() and note.place==a.mission_title and note.loot=="" and note.counter=="","Auto-advance must record only first sightings")
  entered.journal[enemy.kind]=note
 verify(a.save_data==entered,"Auto-advance duplicated the previous payout")
 a.finish(true)
 await frame()
 click(["next_floor"])
 verify(a.screen=="fight" and a.mode==6 and a.tier==12 and a.result=="","Next floor did not launch immediately")
 a.finish(true)
 await frame()
 click(["leave"])
 var stopped=a.save_data.duplicate(true)
 tick(120)
 verify(a.screen=="arena" and a.save_data==stopped and stopped.tower==13,"Leave did not cancel auto-advance")
 floor_start(13)
 a.finish(false)
 await frame()
 tick(120)
 verify(a.tier==13 and a.result=="Defeat" and a.save_data==stopped,"Defeat advanced the tower or paid rewards")
 verify(not a.buttons.any(func(b):return b[1]==["next_floor"]),"Defeat exposed Next Floor")
 print("Tower countdown, immediate climb, leave and defeat verified")

func inspect_tour():
 a.profile(true)
 a.enter("arena")
 a.arena_tab=2
 await frame()
 click(["tour"])
 await frame()
 verify(a.screen=="floor_tour","Missing floor guide")
 var original=a.save_data.duplicate(true)
 for style in 8:
  click(["tour_room",style])
  await frame()
  for j in 10:
   var lev=1+j+(style*10 if style<5 else 0)
   click(["tour_level",lev])
   await frame()
   verify(a.tour_room==style and a.tour_floor==lev,"Wrong room")
   for key in a.FLOOR_PROPS[style]:verify(a.tex("fixtures/"+key)!=null,"Missing floor decoration "+key)
 click(["go","arena"])
 verify(a.screen=="arena" and original==a.save_data,"Preview charged the player")
 print("50 floor previews and 30 dungeon levels verified")

func run():
 seed(41722)
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 await test_disabled()
 await test_auto()
 await test_pause_and_override()
 await test_floors()
 test_scaling()
 await test_continuous_tower()
 await inspect_tour()
 print("Controls views=",views," checks=",checks," failures=",failures)
 a.queue_free()
 await process_frame
 quit(int(failures>0))

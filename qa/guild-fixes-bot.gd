extends SceneTree

# Exercise the production encounter and journal handlers without opening a Journey.
class Trial:
 extends "res://main.gd"
 var last_save={}
 var meter=-1.0
 var objective_progress=false
 func _draw():
  if screen=="fight" and mode==7 and tier>1:_task_hud()
 func status_meter(x,y,w,h,pct,purple=false):
  meter=pct
  objective_progress=purple
  super.status_meter(x,y,w,h,pct,purple)
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(true)
  screen="campaign"
  auto_attack=false
 func save_path():return "user://guildfall-tests/no-guild-fixes-profile.json"
 func persist():
  sync_honors()
  last_save=save_data.duplicate(true)

var a
var checks=0
var failures=0

func _initialize():run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",why)

func begin(rank,party):
 a.enter("campaign")
 a.save_data.party=party
 a.save_data.campaign=8
 a.combat(7,rank)

func journal_counter():
 # An area hit can strike an unprotected leader and a protected second hero.
 # Only defenses in range, active when the committed swing lands, count.
 for defense in ["guard","inv"]:
  a.save_data.journal.clear()
  begin(1,[0,1])
  var foe=a.foes[0]
  var first=a.team[0]
  var second=a.team[1]
  var entry=a.save_data.journal[foe.journal_id]
  var center=Vector2(675,510)
  first.p=center
  second.p=center+Vector2(foe.rad+10,0)
  second[defense]=1.0
  foe.aim=center
  foe.cast=.04
  a.monster_step(foe,.05)
  check(entry.counter.is_empty(),"out-of-reach defense counted")
  second.p=center+Vector2(60,0)
  var before=second.hp
  foe.cast=.08
  a.monster_step(foe,.05)
  check(entry.counter.is_empty(),"windup credited before impact")
  a.monster_step(foe,.05)
  check(second.hp==before if defense=="inv" else second.hp<before,"swing reached second hero")
  var verb="evaded" if defense=="inv" else "guard"
  check(entry.counter.contains(a.NAMES[1]) and entry.counter.contains(verb),"second hero missing "+defense+" credit")
  check(a.honor_progress("tactician")==1,"defense did not count toward Counterplay")
  a.enter("campaign")
  check(a.last_save.journal[foe.journal_id].counter!="" and a.last_save.journal[foe.journal_id].counter==entry.counter,"saved journal lost "+defense+" credit")

func scout_windup():
 # A raider winds up on the scout. The rescue succeeds before the impact.
 # That old cast cannot become a free attack on whoever helped the scout.
 begin(2,[0])
 var raider=a.foes[0]
 for other in a.foes.slice(1):other.hp=0
 var hero=a.team[0]
 hero.p=a.task_at
 raider.p=a.task_at+Vector2(94,0)
 raider.cool=0.0
 a.task_charge=.7
 a.update_combat(.05)
 check(raider.get("attacking_target",false) and raider.cast>0,"raider did not target scout")
 for i in 7:a.update_combat(.05)
 check(a._mission_done(),"scout was not rescued")
 check(not raider.get("attacking_target",false),"enemy still targeting rescued scout")
 var original=hero.hp
 for i in 10:a.update_combat(.05)
 check(hero.hp==original,"rescued scout's incoming hit transferred to rescuer")
 check(a.task_hp==a.task_max_hp,"scout took damage after rescue")
 for i in 60:a.update_combat(.05)
 check(hero.hp<original,"raider failed to resume ordinary attacks")
 # If the party is too late, the scout must still take damage.
 begin(2,[0])
 raider=a.foes[0]
 a.team[0].p=Vector2(310,535)
 raider.p=a.task_at+Vector2(94,0)
 raider.cool=0.0
 for i in 18:a.update_combat(.05)
 check(a.task_hp<a.task_max_hp and not a._mission_done(),"uncanceled scout attack did no damage")

func objective_meter():
 for rank in [2,3,4,5,6,7,8]:
  begin(rank,[0])
  a.task_charge=.25
  a.task_hp=a.task_max_hp*.75
  if rank==3:a.task_caches.pop_front()
  var defense=rank in [4,8]
  var expected=.75 if defense else (.5 if rank==3 else .25)
  a.meter=-1
  a.queue_redraw()
  await process_frame
  await process_frame
  check(is_equal_approx(a.meter,expected),"bar disagrees with Chapter %d objective (%s)"%[rank,a._task_line()])
  check(a.objective_progress!=defense,"wrong progress or health color in Chapter "+str(rank))
  if rank==7:
   a.task_at.x=a.WAGON_END
   a.task_charge=1.0
   a.team[0].p=Vector2(200,400)
   check(a._mission_done() and not a._task_line().contains("Return"),"complete escort sends party back to wagon")

func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 a.set_process_input(false)
 journal_counter()
 scout_windup()
 await objective_meter()
 a.queue_free()
 await process_frame
 print("GUILD FIXES checks=",checks," failures=",failures)
 quit(1 if failures else 0)

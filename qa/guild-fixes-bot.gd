extends SceneTree

# Exercise the production encounter and journal handlers without opening a Journey.
class Trial:
 extends "res://main.gd"
 var last_save={}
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

func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 a.set_process_input(false)
 journal_counter()
 a.queue_free()
 await process_frame
 print("GUILD FIXES checks=",checks," failures=",failures)
 quit(1 if failures else 0)

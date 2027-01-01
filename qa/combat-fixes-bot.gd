extends SceneTree

# Drive production controls and skills with a fresh, memory-only party.
class Trial:
 extends "res://main.gd"
 func save_path():return "user://guildfall-tests/no-combat-fixes-profile.json"
 func persist():pass
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
 func _process(_delta):pass

var a
var checks=0
var failures=0

func _initialize():run.call_deferred()

func check(ok,message):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",message)

func prepare(ids):
 a.save_data.party=ids.duplicate()
 a.save_data.owned=ids.duplicate()
 a.save_data.slots=ids.size()
 a.auto_attack=false
 a.enter("quests")
 a.combat(0)
 for foe in a.foes:foe.freeze=60.0

func targeting():
 prepare([0])
 var left=a.foes[0]
 var right=a.foes[1]
 left.p=Vector2(660,500)
 right.p=Vector2(750,500)
 a.battle_tap(right.p-Vector2(0,65))
 check(is_same(a.focus,right),"direct hit on second enemy in overlapping circles")
 check(is_same(a.hero_target(a.team[0]),right),"manual order attacks the selected enemy")
 a.foes.reverse()
 a.battle_tap(left.p-Vector2(0,65))
 check(is_same(a.focus,left),"reversing the array preserves the closest pick")
 left.hp=0
 a.battle_tap(left.p-Vector2(0,65))
 check(is_same(a.focus,right),"ignore fallen enemies")
 var point=Vector2(320,371)
 a.battle_tap(point)
 check(a.focus==null and a.goal==point,"ground click clears focus")

func run():
 a=Trial.new()
 root.add_child(a)
 targeting()
 a.queue_free()
 await process_frame
 print("COMBAT FIXES checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)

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

func manual_rolls():
 for dt in [1.0/120,1.0/60,1.0/30,1.0/24,.05,.07]:
  prepare([0])
  var hero=a.team[0]
  var start=hero.p
  a.dodge()
  var elapsed=0.0
  while elapsed<.31:
   a.update_combat(dt)
   elapsed+=dt
  var travel=start.x-hero.p.x
  check(absf(travel-990*.18)<.01,"roll dt %.5f moved %.2f px instead of 178.2"%[dt,travel])
  check(absf(a.dodge_cd-(2.3-elapsed))<.0001,"shared cooldown length")
  var remaining=a.dodge_cd
  a.dodge()
  check(a.dodge_cd==remaining,"repeat input blocked")
 prepare([0,1])
 var other=a.team[1]
 var origin=other.p
 a.dodge()
 a.switch_to(1)
 a.update_combat(.04)
 check(other.p==origin,"changing leader does not transfer roll")
 check(absf(a.dodge_cd-2.26)<.0001,"changing leader does not shorten the cooldown")
 prepare([0])
 a.team[0].freeze=1
 a.dodge()
 check(a.dodge_cd<=0 and a.team[0].inv<=0,"frozen hero does not spend dodge without moving")
 a.team[0].freeze=0
 for f in a.foes:f.hp=0
 a.update_combat(.04)
 a.dodge()
 check(a.dodge_cd<=0 and a.team[0].inv<=0,"no delayed roll during wave break")

func run():
 a=Trial.new()
 root.add_child(a)
 targeting()
 manual_rolls()
 a.queue_free()
 await process_frame
 print("COMBAT FIXES checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)

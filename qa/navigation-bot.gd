extends SceneTree

# Follow real menu routes in a temporary party without reading a personal Journey.
class Trial:
 extends "res://main.gd"
 func persist():pass
 func save_path():return "user://guildfall-tests/no-navigation-profile.json"
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(true)
  enter("village")
  setup_world()

var a
var checks=0
var errors=0

func _initialize():run.call_deferred()

func check(ok,message):
 checks+=1
 if not ok:
  print("FAIL ",message)
  errors+=1

func press(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 a._input(e)

func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 test_bakehouse()
 a.queue_free()
 await process_frame
 print("NAVIGATION checks=",checks," failures=",errors)
 quit(1 if errors else 0)

func test_bakehouse():
 a.pos=Vector2(618,1074)
 a.save_data.mill=false
 check(a.nearest_stop()!="mill","No stall before the repairs")
 a.save_data.mill=true
 check(a.nearest_stop()=="mill","E should offer the reopened bakehouse at its door")
 press(KEY_E)
 for tick in 50:
  if a.screen!="village" or a.npc_id>=0:break
  a.travel(.05)
 check(a.screen=="mill" and a.mill_origin=="village","Enter Mara’s bakehouse on foot")
 press(KEY_ESCAPE)
 check(a.screen=="village","Leave the stall for the street")
 a.enter("village")
 a.pos=a.outdoor[0].p
 check(a.nearest_stop()=="0","Mara still answers E when she is closer")

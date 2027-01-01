extends SceneTree

# Exercise the live menu and HUD using disposable Journey files.
class Trial:
 extends "res://main.gd"
 var folder=""
 var meter=-1.0
 func slots_path():return folder.path_join("journeys.cfg")
 func journey_path(n):return folder.path_join("journey.json" if n==1 else "journey%d.json"%n)
 func snapshot_path(n):return folder.path_join("checkpoint%d.json"%n)
 func audio_path():return folder.path_join("music.cfg")
 func save_path():return folder.path_join("lab.json") if qa else journey_path(journey)
 func bar(x,y,w,h,pct,col):
  if x==134 and y==87:meter=pct
  super.bar(x,y,w,h,pct,col)
 func _draw():
  if screen=="village":village_overlay()

var a
var folder=""
var checks=0
var failures=0
func _initialize():run.call_deferred()

func check(ok,reason):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",reason)

func boot(group):
 if is_instance_valid(a):
  a.queue_free()
  await process_frame
 a=Trial.new()
 a.folder=folder.path_join(group)
 if not DirAccess.dir_exists_absolute(a.folder):
  check(DirAccess.make_dir_recursive_absolute(a.folder)==OK,"create fixture")
 root.add_child(a)
 a.set_process(false)
 a.set_process_input(false)

func xp_meter():
 await boot("meter")
 a.enter("village")
 for id in [0,7]:
  a.save_data.party=[id]
  for test in [[0,0.0],[300,.5],[59100,.5],[59400,1.0],[59550,1.0],[60600,1.0]]:
   a.meter=-1.0
   a.save_data.xp[id]=test[0]
   a.queue_redraw()
   await process_frame
   await process_frame
   check(is_equal_approx(a.meter,test[1]),"hero %d at %d XP has %.2f meter, expected %.2f"%[id,test[0],a.meter,test[1]])

func run():
 var base=OS.get_environment("GUILDFALL_QA_DIR")
 if base.is_empty():base=OS.get_user_data_dir()
 folder=base.path_join("journey-fixes-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
 var mute=AudioServer.is_bus_mute(0)
 await xp_meter()
 a.queue_free()
 await process_frame
 AudioServer.set_bus_mute(0,mute)
 print("JOURNEY FIXES checks=",checks," failures=",failures)
 quit(1 if failures else 0)

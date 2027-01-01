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

func recover_slots():
 for group in ["no-index","stale-index"]:
  await boot(group)
  var first={"begun":true,"party":[0],"gold":892,"day":Time.get_date_string_from_system()}
  var second={"begun":true,"party":[1],"owned":[1],"starter":1,"gold":498,"day":first.day}
  check(a.write_checkpoint(a.journey_path(1),first),"write first autosave")
  check(a.write_checkpoint(a.journey_path(2),second),"write second autosave")
  if group=="stale-index":a.choose_journey(1)
  await boot(group)
  check(a.journey_count==2,group+" finds both Journeys")
  check(a.journey==(2 if group=="no-index" else 1),group+" chooses right autosave")
  a.execute(["saves"])
  check(a.journey_previews.get(2,{}).get("gold")==498,group+" previews the recovered file")
  a.execute(["title"])
  a.execute(["new_game"])
  a.execute(["preview_starter",7])
  a.execute(["begin_journey"])
  check(a.journey==3 and a.screen=="intro" and a.save_data.party==[7],group+" can start a new Journey")
  check(a.read_journey(a.journey_path(1)).gold==892 and a.read_journey(a.journey_path(2)).gold==498,group+" preserves earlier progress")
 await boot("orphan-checkpoint")
 check(a.write_checkpoint(a.snapshot_path(3),{"begun":true,"party":[0],"gold":74}),"write disconnected checkpoint")
 await boot("orphan-checkpoint")
 check(a.journey_count==3,"recover a checkpoint without an autosave")
 a.view_journey(3)
 check(a.manual_preview.get("gold")==74,"recovered checkpoint can be previewed")

func damaged_save():
 await boot("damaged")
 var path=a.journey_path(1)
 var checkpoint=a.snapshot_path(1)
 check(a.write_checkpoint(checkpoint,{"party":[0],"gold":521}),"write backup")
 check(a.write_checkpoint(path,[]),"write damaged autosave")
 await boot("damaged")
 check(not a.save_data.begun,"damaged autosave cannot activate Continue")
 check(FileAccess.get_file_as_string(path)=="[]","day rollover preserves damaged file")
 a.execute(["saves"])
 check(a.manual_preview.get("gold")==521,"valid checkpoint remains accessible")
 a.execute(["title"])
 a.execute(["new_game"])
 a.execute(["begin_journey"])
 check(a.screen=="intro" and a.journey==2,"New Game gets a fresh slot")
 check(FileAccess.get_file_as_string(path)=="[]","starting again preserves damaged file")
 a.view_journey(1)
 a.load_journey(true)
 check(a.screen=="village" and a.journey==3 and a.save_data.gold==521,"restore into a separate slot")
 for patch in [{"party":[2.5]},{"party":[0,0]},{"party":[-1]},{"xp":[180]},{"runs":[]},{"boots":[0]},{"backpack":[[0,3]]},{"vault":[[8,2,1]]},{"gold":"?"}]:
  var bad={"party":[0],"begun":true}
  bad.merge(patch,true)
  check(a.write_checkpoint(checkpoint,bad),"write damaged fixture")
  check(a.read_journey(checkpoint).is_empty(),"reject broken checkpoint "+str(patch))
 check(a.write_checkpoint(checkpoint,{"party":[7],"owned":[7],"backpack":[[7,1,3]]}),"write legacy checkpoint")
 check(not a.read_journey(checkpoint).is_empty(),"legacy three-field items still load")

 await boot("truncated")
 var broken=FileAccess.open(a.journey_path(1),FileAccess.WRITE)
 broken.store_string('{"begun":true,')
 broken.close()
 await boot("truncated")
 check(not a.save_data.begun and a.title_actions()[1][1]==["no_journey"],"no Continue on truncated data")
 check(FileAccess.get_file_as_string(a.journey_path(1))=='{"begun":true,',"parser failure preserves original bytes")
 check(a.write_checkpoint(a.journey_path(1),{"party":[],"begun":true}),"write broken roster")
 await boot("truncated")
 check(not a.save_data.begun and a.save_data.party==[0],"an empty party cannot break the title HUD")

func run():
 var base=OS.get_environment("GUILDFALL_QA_DIR")
 if base.is_empty():base=OS.get_user_data_dir()
 folder=base.path_join("journey-fixes-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
 var mute=AudioServer.is_bus_mute(0)
 await xp_meter()
 await recover_slots()
 await damaged_save()
 a.queue_free()
 await process_frame
 AudioServer.set_bus_mute(0,mute)
 print("JOURNEY FIXES checks=",checks," failures=",failures)
 quit(1 if failures else 0)

extends SceneTree
# Run headlessly with the game project loaded. GUILDFALL_QA_DIR is optional.
# All preferences, journey metadata, autosaves and manual saves stay inside
# a fresh test directory. This trial deliberately keeps the production _ready.
class Trial:
 extends "res://main.gd"
 var folder=""
 func audio_path() -> String:
  return folder.path_join("preferences.cfg")
 func slots_path() -> String:
  return folder.path_join("slots.cfg")
 func journey_path(n) -> String:
  return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n) -> String:
  return folder.path_join("manual-%d.json"%n)
 func save_path() -> String:
  return folder.path_join("lab.json") if qa else journey_path(journey)

var a
var folder=""
var checks=0
var errors=0
var views=0
var initial_mute=false
var inspected={}
func _initialize():
 run.call_deferred()

func check(ok,what):
 checks+=1
 if not ok:
  errors+=1
  print("FAIL ",what)
 return ok

func refresh():
 a.queue_redraw()
 await process_frame
 await process_frame
 if a.screen not in ["title","settings","credits","saves","music","starter","rest","exit_prompt"]:return
 # Check every distinct layout, including the developer controls, the
 # blank/new title, the active title, and pickers with and without snapshots.
 var signature=a.screen+str(a.buttons)
 if inspected.has(signature):return
 inspected[signature]=true
 views+=1
 check(not a.buttons.is_empty(),a.screen+" has no controls")
 for j in a.buttons.size():
  var entry=a.buttons[j]
  var rect=entry[0]
  var why=a.screen+" "+str(entry[1])
  check(Rect2(0,0,1600,900).encloses(rect),why+" off screen")
  check(rect.size.x>=28 and rect.size.y>=36,why+" too small "+str(rect))
  for i in j:
   check(not rect.intersects(a.buttons[i][0]),why+" overlaps "+str(a.buttons[i][1]))

func boot():
 if is_instance_valid(a):
  a.queue_free()
  await process_frame
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 a.set_process_input(false)
 a.at_title=2.0
 await refresh()
 check(a.screen=="title","fresh process starts on title")
 for path in [a.audio_path(),a.slots_path(),a.journey_path(1),a.snapshot_path(1),a.save_path()]:
  check(path.get_base_dir()==folder,"isolated fixture "+path)

func has(action):
 return a.buttons.any(func(b):return b[1]==action)

func click(action,target=""):
 var matches=a.buttons.filter(func(b):return b[1]==action)
 if not check(matches.size()==1,str("expected a single ",action," in ",a.screen,", got ",matches.size())):return false
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.position=matches[0][0].get_center()
 e.pressed=true
 a._input(e)
 await refresh()
 return target=="" or check(a.screen==target,str(action," opened ",a.screen,", expected ",target))

func esc(target):
 var ev=InputEventKey.new()
 ev.pressed=true
 ev.keycode=KEY_ESCAPE
 a._input(ev)
 await refresh()
 return check(a.screen==target,"Esc expected "+target+", got "+a.screen)

func read_file(path):
 if not check(FileAccess.file_exists(path),"missing "+path.get_file()):return ""
 return FileAccess.get_file_as_string(path)

func require_title(active):
 for action in [["new_game"],["saves"],["save_game"],["settings"],["credits"],["music_menu"]]:
  check(has(action),"title needs "+str(action))
 if active:check(has(["launch",false]),"active journey needs Continue")

func check_soundtrack(expected:int, silent:bool=false):
 # Trigger the same unlock as the first browser input. Let all fades settle
 # and check real player streams, not just the title caption.
 var event=InputEventKey.new()
 event.keycode=KEY_SHIFT
 event.pressed=true
 a._input(event)
 for tick in 16:a.music_update(.05)
 check(a.music_choice==expected,"correct track selected for scene "+str(a.backdrop))
 var track_names=["theme_1","theme_2","festival_1","festival_2"]
 var live=a.music_players.filter(func(channel):return channel.playing)
 if silent:
  check(live.is_empty(),"no music plays after a muted or zero-volume launch")
 elif check(live.size()==1,"one playing stream for scene "+str(a.backdrop)):
  check(live[0].stream.resource_path.ends_with("/"+track_names[expected]+".ogg"),"audible track matches artwork")
  check(live[0].volume_db>-80,"matched track faded in")
 var cfg=ConfigFile.new()
 check(cfg.load(a.audio_path())==OK and cfg.get_value("audio","theme",-1)==expected,"stored track matches scene")

func visits():
 check(a.backdrop==-1,"first visit uses layered village")
 check_soundtrack(0)
 for expected in [0,1,2,3,-1]:
  await boot()
  check(a.backdrop==expected,"rotate title scene once per visit")
  check_soundtrack(maxi(0,expected))
 a.set_music_volume(0)
 await boot()
 await boot()
 check(a.backdrop==1 and a.music_volume==0,"zero music volume survives a scene change")
 check_soundtrack(1,true)
 a.set_music_volume(7)
 check_soundtrack(1)
 if not await click(["music_menu"],"music"):return
 for i in 4:
  if not await click(["choose_music",i],"music"):return
  check(a.backdrop==i and a.music_choice==i,"select cover for soundtrack "+str(i))
 if not await click(["village_scene"],"title"):return
 check(a.backdrop==-1 and a.music_choice==3,"village scene keeps music preference")

func first_open():
 require_title(false)
 check(not a.save_data.begun,"fresh title has no active journey")
 a.developer_tools=true
 await refresh()
 check(has(["launch",true]),"QA launcher available in developer layout")
 a.developer_tools=false
 await refresh()
 if not await click(["saves"],"saves"):return
 check(has(["new_game"]) and not has(["load_slot"]) and not has(["restore_save"]),"empty load screen offers a new game")
 if not await esc("title"):return
 var old=a.toast
 if not await click(["save_game"],"title"):return
 check(a.until>a.age and a.toast!=old and a.toast.strip_edges().length()>=8,"Save before New Game explains why it cannot save")
 check(not a.save_data.begun and not FileAccess.file_exists(a.snapshot_path(1)),"no phantom manual save")
 if not await click(["credits"],"credits"):return
 if not await click(["title"],"title"):return
 if not await click(["credits"],"credits"):return
 if not await esc("title"):return
 if not await click(["music_menu"],"music"):return
 if not await click(["music_back"],"title"):return
 if not await click(["settings"],"settings"):return
 if not await esc("title"):return
 if not await click(["settings"],"settings"):return
 for action in [["music_level",0],["volume_fx",0],["volume_voice",0],["music_level",10],["volume_fx",10],["volume_voice",10],["music_level",3],["volume_fx",6],["volume_voice",8]]:
  var expected=[a.music_volume,a.fx_volume,a.voice_volume]
  expected[["music_level","volume_fx","volume_voice"].find(action[0])]=action[1]
  if not await click(action,"settings"):return
  check([a.music_volume,a.fx_volume,a.voice_volume]==expected,"independent settings "+str(action))
 if not await click(["music_menu"],"music"):return
 if not await click(["choose_music",2],"music"):return
 if not await click(["music_back"],"settings"):return
 if not await click(["music_menu"],"music"):return
 if not await esc("settings"):return
 if not await click(["mute"],"settings"):return
 check(a.muted and AudioServer.is_bus_mute(0),"settings mute master")
 if not await click(["title"],"title"):return
 check(FileAccess.file_exists(a.audio_path()),"preferences saved")
 await boot()
 check([a.music_choice,a.music_volume,a.fx_volume,a.voice_volume,a.muted]==[3,3,6,8,true],"track advances with the illustration while mix levels and mute persist")
 check_soundtrack(3,true)
 check(not a.save_data.begun,"settings do not start a journey")
 print("Title, credits, audio navigation and settings reload completed.")

func saved_beat(beat):
 var data=JSON.parse_string(read_file(a.journey_path(a.journey)))
 if not check(data is Dictionary,"read persisted story progress"):return false
 if beat<0:
  return check(not data.has("intro_beat") and not a.save_data.has("intro_beat"),"finished Journey has no prologue marker")
 return check(a.screen=="intro" and a.oath_beat==beat and a.save_data.get("intro_beat")==beat and data.get("intro_beat")==beat,"live and saved beat "+str(beat))

func follow_story(start=0,end=10):
 for beat in range(start,end):
  if not saved_beat(beat):return false
  if beat==3:a.execute(["skip_battle"])
  else:a.intro_update(a.oath_lines[beat][0]+.001)
 if end<10:return saved_beat(end)
 return check(a.screen=="village","story ends in Willowbrook") and saved_beat(-1)

func fresh_journey(n):
 if not await click(["new_game"],"starter"):return false
 if not await click(["begin_journey"],"intro"):return false
 if not await esc("intro"):return false
 if not follow_story():return false
 check(a.journey==n and a.journey_count==n and a.save_data.begun,"fresh journey "+str(n))
 check(a.save_data.gold==0 and a.save_data.party==[0] and a.save_data.backpack.is_empty(),"new journey blank inventory")
 return true

func choose(n):
 # The picker can paginate or keep the selected slot near the center.
 for step in a.journey_count+1:
  if has(["pick_slot",n]):break
  var direction=-1 if n<a.slot_view else 1
  if not await click(["browse",direction],"saves"):return false
 if not await click(["pick_slot",n],"saves"):return false
 return check(a.slot_view==n,"picker selected journey "+str(n))

func campaigns():
 if not await fresh_journey(1):return
 var s=a.save_data
 s.gold=8075
 s.cores=28
 s.slots=2
 s.owned=[0,1]
 s.party=[1,0]
 s.xp[1]=3000
 s.weapon[1]=7
 s.campaign=3
 s.runs=[1,0,2]
 s.backpack=[[1,2,3,10]]
 s.vault=[[0,4,1,3]]
 a.persist()
 var frozen=JSON.stringify(s)
 if not await esc("title"):return
 require_title(true)
 a.developer_tools=true
 await refresh()
 a.developer_tools=false
 await refresh()
 if not await click(["save_game"],"title"):return
 var archive=read_file(a.snapshot_path(1))
 if not check(not archive.is_empty(),"persistent manual snapshot"):return
 if not await click(["saves"],"saves"):return
 if not await choose(1):return
 check(has(["load_slot"]) and has(["restore_save"]),"autosave and manual save independently available")
 if not await click(["title"],"title"):return
 await boot()
 if not await click(["launch",false],"village"):return
 check(JSON.stringify(a.save_data)==frozen,"Continue loaded exact initial save")
 a.save_data.gold=442
 a.save_data.campaign=5
 a.save_data.runs=[2,1,2]
 a.save_data.vault.clear()
 a.save_data.backpack.append([1,4,4,15])
 a.persist()
 var advanced=JSON.stringify(a.save_data)
 var live_first=read_file(a.journey_path(1))
 check(archive==read_file(a.snapshot_path(1)),"later autosave does not overwrite snapshot")
 if not await esc("title"):return
 if not await fresh_journey(2):return
 a.save_data.gold=993
 a.persist()
 var live_second=read_file(a.journey_path(2))
 if not await esc("title"):return
 await boot()
 check(a.journey==2 and a.journey_count==2 and a.save_data.gold==993,"newest journey selected on restart")
 if not await click(["saves"],"saves"):return
 if not await choose(1):return
 check(a.journey==2 and a.save_data.gold==993,"preview does not change active journey")
 if not await esc("title"):return
 if not await click(["saves"],"saves"):return
 if not await choose(1):return
 if not await click(["load_slot"],"village"):return
 check(a.journey==1 and JSON.stringify(a.save_data)==advanced,"Load Game uses current autosave, not stale snapshot")
 if not await esc("title"):return
 if not await click(["saves"],"saves"):return
 if not await choose(2):return
 if not await click(["load_slot"],"village"):return
 check(a.journey==2 and a.save_data.gold==993,"second autosave loads independently")
 if not await esc("title"):return
 if not await click(["saves"],"saves"):return
 if not await choose(1):return
 if not await click(["restore_save"],"village"):return
 check(a.journey==3 and a.journey_count==3,"restore creates a fresh third journey")
 check(JSON.stringify(a.save_data)==frozen,"restore includes exact party, gear, dungeon usage and resources")
 check(live_first==read_file(a.journey_path(1)) and live_second==read_file(a.journey_path(2)),"restore preserves both autosaves")
 check(archive==read_file(a.snapshot_path(1)),"restore is non-destructive")
 await boot()
 check(a.journey==3 and JSON.stringify(a.save_data)==frozen,"restored journey selected after restart")
 if not await click(["launch",false],"village"):return
 a.save_data.gold=711
 a.persist()
 check(live_first==read_file(a.journey_path(1)) and archive==read_file(a.snapshot_path(1)),"editing restored copy leaves source intact")
 if not await esc("title"):return
 print("Autosaves, independent snapshots, load, restore to copy and restarts completed.")
 # More journeys than fit on one page. Use production slot metadata paths.
 for n in range(4,9):
  a.choose_journey(n)
  a.save_data.begun=true
  a.save_data.gold=1000+n
  a.persist()
 await boot()
 check(a.journey==8 and a.journey_count==8,"all eight journey entries persisted")
 if not await click(["saves"],"saves"):return
 for n in [1,2,3,4,5,6,7,8]:
  if not await choose(n):return
  check(a.journey==8 and a.save_data.gold==1008,"preview "+str(n)+" remains independent")
 if not await choose(4):return
 if not await click(["load_slot"],"village"):return
 check(a.journey==4 and a.save_data.gold==1004,"load across pages")
 check([a.music_choice,a.music_volume,a.fx_volume,a.voice_volume,a.muted]==[maxi(0,a.backdrop),3,6,8,true],"matched music and mix settings survive journey changes")
 if not await esc("title"):return
 if not await click(["launch",false],"village"):return
 a.enter("help")
 await refresh()
 if not await click(["save_game"],"help"):return
 check(JSON.parse_string(read_file(a.snapshot_path(4))).gold==1004,"Field Guide saves selected journey")
 a.save_data.gold+=11
 if not await click(["save_game"],"help"):return
 check(JSON.parse_string(read_file(a.snapshot_path(4))).gold==1015,"second manual save updates selected checkpoint")
 check(archive==read_file(a.snapshot_path(1)),"updating another checkpoint preserves original")

func preview_choices():
 var original=a.journey
 var data=JSON.stringify(a.save_data)
 if not await click(["new_game"],"starter"):return
 for i in 8:
  if not await click(["preview_starter",i],"starter"):return
  check(a.starter_pick==i and JSON.stringify(a.save_data)==data,"preview leaves Journey untouched")
 if not await esc("title"):return
 check(a.journey==original and JSON.stringify(a.save_data)==data,"cancel starter without new save")
 if not await click(["new_game"],"starter"):return
 if not await click(["preview_starter",7],"starter"):return
 if not await click(["begin_journey"],"intro"):return
 check(a.oath_starter==7 and a.oath_lines[0][1]=="Liora","prologue follows starter")
 if not await esc("intro"):return
 if not follow_story():return
 check(a.save_data.party==[7] and a.save_data.owned==[7],"Liora starts alone")
 await boot()
 check(a.journey==original+1 or a.journey==a.journey_count,"fresh slot")
 check(a.save_data.starter==7 and a.save_data.party==[7],"chosen starter reloads")
 if not await click(["exit_prompt"],"exit_prompt"):return
 if not await esc("title"):return
 if not await click(["exit_prompt"],"exit_prompt"):return
 if not await click(["exit_game"],"rest"):return
 if not await click(["title"],"title"):return
 check(a.save_data.starter==7 and a.save_data.begun,"reopen preserves Journey")

func interrupted():
 # Recreate the entire scene on each interruption. Load through the same
 # title, autosave and checkpoint controls that a returning player uses.
 if not await click(["new_game"],"starter"):return
 if not await click(["preview_starter",5],"starter"):return
 a.name_input.text="Ari"
 if not await click(["begin_journey"],"intro"):return
 var source=a.journey
 if not saved_beat(0):return
 await boot()
 if not await click(["launch",false],"intro"):return
 if not follow_story(0,3):return
 a.intro_update(2.25)
 await boot()
 if not await click(["saves"],"saves"):return
 if not await choose(source):return
 if not await click(["load_slot"],"intro"):return
 if not saved_beat(3):return
 check(a.oath_party.size()==4 and not a.duel_freeze and a.oath_starter==5,"resume builds the correct battle")
 if not await click(["skip_battle"],"intro"):return
 if not follow_story(4,5):return
 await boot()
 if not await click(["save_game"],"title"):return
 var manual=read_file(a.snapshot_path(source))
 check(JSON.parse_string(manual).get("intro_beat")==5,"manual save contains mandatory collapse")
 if not await click(["launch",false],"intro"):return
 if not follow_story(5,7):return
 check(a.oath_lines[6][2].begins_with("Ari,"),"rescue remembers player on Continue")
 await boot()
 if not await click(["saves"],"saves"):return
 if not await choose(source):return
 if not await click(["restore_save"],"intro"):return
 check(a.journey!=source and a.oath_starter==5,"unfinished manual save restored to independent Journey")
 if not follow_story(5):return
 check(read_file(a.snapshot_path(source))==manual and JSON.parse_string(read_file(a.journey_path(source))).get("intro_beat")==7,"restoring a checkpoint preserves unfinished source")
 await boot()
 if not await click(["launch",false],"village"):return
 if not saved_beat(-1):return
 if not await esc("title"):return
 if not await click(["saves"],"saves"):return
 if not await choose(source):return
 if not await click(["load_slot"],"intro"):return
 if not follow_story(7,9):return
 await boot()
 if not await click(["launch",false],"intro"):return
 if not follow_story(9):return
 # Legacy saves have no marker, including players who never won a fight.
 var old={"begun":true,"party":[1],"owned":[1],"starter":1,"gold":125}
 var slot=a.journey_count+1
 if not check(a.write_checkpoint(a.journey_path(slot),old),"legacy fixture write"):return
 a.choose_journey(slot)
 await boot()
 if not await click(["launch",false],"village"):return
 check(a.save_data.gold==125 and a.save_data.party==[1] and not a.save_data.has("intro_beat"),"older Journeys do not replay the story")
 print("Interrupted opening, battle, collapse, rescue and final dialogue resumed from independent saves.")

func run():
 # Fail closed if someone launches this test against an earlier build
 # that still opens or writes profile files at hard-coded paths.
 var base=load("res://base.gd")
 var methods=base.get_script_method_list().map(func(m):return str(m.name))
 for method in ["audio_path","save_path","slots_path","snapshot_path","journey_path"]:
  if not methods.has(method):
   print("Menu tests require production path hooks. Missing ",method)
   quit(2)
   return
 var dir=OS.get_environment("GUILDFALL_QA_DIR")
 if dir.is_empty():dir=OS.get_user_data_dir()
 folder=dir.path_join("guildfall-menu-%d-%d-%d"%[OS.get_process_id(),Time.get_unix_time_from_system(),Time.get_ticks_usec()]).simplify_path()
 if not folder.is_absolute_path() or DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  print("Could not create an isolated test fixture folder.")
  quit(2)
  return
 initial_mute=AudioServer.is_bus_mute(0)
 await boot()
 await visits()
 await first_open()
 if a.screen=="title":await campaigns()
 if a.screen=="help":
  await esc("village")
  await esc("title")
  await preview_choices()
 if a.screen=="title":await interrupted()
 if is_instance_valid(a):a.queue_free()
 await process_frame
 AudioServer.set_bus_mute(0,initial_mute)
 print("MENU layouts=",views," checks=",checks," failed=",errors)
 quit(1 if errors else 0)

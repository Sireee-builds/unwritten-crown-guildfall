extends SceneTree

# Run with the game's actual startup, LineEdit, Journey selector and file I/O.
# Redirect every writable path, including the soundtrack rotation on startup.
class Trial:
 extends "res://main.gd"
 var folder=""
 func audio_path() -> String:return folder.path_join("preferences.cfg")
 func slots_path() -> String:return folder.path_join("slots.cfg")
 func journey_path(n) -> String:return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n) -> String:return folder.path_join("manual-%d.json"%n)
 func save_path() -> String:return folder.path_join("lab.json") if qa else journey_path(journey)

var a
var folder=""
var checks=0
var errors=0

func _initialize():
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  print("FAIL ",label)
 return ok

func refresh():
 a.queue_redraw()
 await process_frame
 await process_frame

func boot():
 if is_instance_valid(a):
  a.queue_free()
  await process_frame
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 a.muted=true
 a.at_title=2.0
 await refresh()
 check(a.screen=="title","boot at title")
 check(a.save_path().get_base_dir()==folder and a.slots_path().get_base_dir()==folder,"disposable Journey")

func key(code,character=0):
 for down in [true,false]:
  var event=InputEventKey.new()
  event.keycode=code
  event.unicode=character if down else 0
  event.pressed=down
  root.push_input(event,true)
 await refresh()

func click_at(position):
 for down in [true,false]:
  var event=InputEventMouseButton.new()
  event.button_index=MOUSE_BUTTON_LEFT
  event.position=position
  event.global_position=position
  event.pressed=down
  root.push_input(event,true)
 await refresh()

func click(action):
 var hits=a.buttons.filter(func(b):return b[1]==action)
 if check(hits.size()==1,"button "+str(action)+" on "+a.screen):
  await click_at(hits[0][0].get_center())

func raw(path):
 return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

func stored_name(path):
 var content=JSON.parse_string(raw(path))
 return content.get("player_name") if content is Dictionary else null

func current():
 return a.save_data.get("player_name")

func hidden_field():
 check(not is_instance_valid(a.name_input) or (not a.name_input.is_visible_in_tree() and not a.name_input.has_focus()),"name field hidden on "+a.screen)

func new_game():
 a.execute(["new_game"])
 await refresh()
 if not check(a.screen=="starter" and a.name_input is LineEdit,"new game opens a real name editor"):return false
 var field=a.name_input
 check(field.is_visible_in_tree() and field.editable and field.text.is_empty(),"fresh editable name")
 check(field.max_length==16,"16-character editor limit")
 var area=field.get_global_rect()
 check(Rect2(0,0,1600,900).encloses(area) and area.has_area(),"name editor on screen")
 for b in a.buttons:
  if b[1][0] in ["preview_starter","begin_journey","title"]:
   check(not area.intersects(b[0]),"name field clear of "+str(b[1]))
 return true

func canceled(first):
 var original=JSON.stringify(a.save_data)
 var files=[a.slots_path(),a.journey_path(a.journey),a.snapshot_path(a.journey),a.journey_path(a.journey_count+1)]
 var prior=files.map(raw)
 var slot=[a.journey,a.journey_count]
 if not await new_game():return
 await key(KEY_TAB)
 check(a.name_input.has_focus(),"Tab focuses editor")
 await key(KEY_2,50)
 await key(KEY_SPACE,32)
 await key(KEY_LEFT)
 check(a.screen=="starter" and a.starter_pick==0,"editing suppresses hero shortcuts")
 check(a.name_input.text=="2 ","LineEdit receives digits and spaces")
 a.name_input.text="Discard me"
 await key(KEY_ESCAPE)
 check(a.screen=="starter" and not a.name_input.has_focus(),"first Escape leaves editing only")
 check(a.name_input.text=="Discard me","Escape retains in-progress name")
 await key(KEY_RIGHT)
 check(a.starter_pick==1,"hero shortcuts resume after editing")
 if first:await key(KEY_ESCAPE)
 else:
  await key(KEY_TAB)
  await click(["title"])
 check(a.screen=="title","cancel returns to title")
 hidden_field()
 check(slot==[a.journey,a.journey_count] and JSON.stringify(a.save_data)==original,"cancel preserves active Journey")
 check(files.map(raw)==prior,"cancel writes no Journey, checkpoint or slot changes")

func begin(id,expected,by_click=false):
 var slot=a.journey_count+1 if a.save_data.begun else a.journey
 if by_click:await click(["begin_journey"])
 else:a.execute(["begin_journey"])
 await refresh()
 check(a.screen=="intro" and a.journey==slot and a.save_data.begun,"one new Journey enters prologue")
 hidden_field()
 check(a.save_data.starter==id and a.save_data.party==[id] and a.save_data.owned==[id],"hero unchanged by name")
 check(current()==expected,"expected name "+expected+", got "+str(current()))
 check(a.oath_lines[6][2].begins_with(expected+","),"healer addresses "+expected+" in the prologue")
 check(stored_name(a.save_path())==expected,"name persisted before prologue")
 a.execute(["begin_journey"])
 check(a.journey==slot and a.journey_count==slot,"second start ignored")
 for beat in a.OATH_CUES.size():
  check(a.screen=="intro" and a.oath_beat==beat,"player follows story beat "+str(beat))
  if beat==3:a.execute(["skip_battle"])
  else:a.intro_update(a.oath_lines[beat][0]+.001)
 check(not a.save_data.has("intro_beat"),"cleared marker after the final exchange")
 check(a.screen=="village" and current()==expected,"name reaches Willowbrook")
 hidden_field()

func first_journey():
 if not await new_game():return
 var field=a.name_input
 await click_at(field.get_global_rect().get_center())
 check(field.has_focus(),"click focuses editor")
 field.insert_text_at_caret("  Zoë   天星  ")
 await key(KEY_ENTER)
 check(a.screen=="starter" and not field.has_focus(),"Return blurs without beginning")
 await key(KEY_TAB)
 await click(["preview_starter",6])
 check(a.starter_pick==6 and field.text.strip_edges()=="Zoë   天星","click preview keeps draft")
 await click(["preview_starter",5])
 await begin(5,"Zoë 天星",true)
 a.execute(["save_game"])
 check(stored_name(a.snapshot_path(1))=="Zoë 天星","manual save keeps Unicode name")
 a.save_data.gold=40000
 a.enter("roster")
 for action in [["unlock"],["select",0],["recruit"],["lead",1]]:a.execute(action)
 check(a.save_data.party==[0,5] and a.save_data.starter==5,"leader switched")
 check(current()=="Zoë 天星" and stored_name(a.save_path())=="Zoë 天星","leader does not rename player")
 a.execute(["title"])
 await boot()
 check(a.journey==1 and current()=="Zoë 天星" and a.save_data.party==[0,5],"autosave and leader survive restart")
 a.execute(["launch",false])
 check(a.screen=="village" and current()=="Zoë 天星","Continue uses saved player")
 a.execute(["title"])

func switching():
 var original=raw(a.journey_path(1))
 var checkpoint=raw(a.snapshot_path(1))
 if not await new_game():return
 await key(KEY_TAB)
 # Insert the whole paste in one operation, without changing the OS clipboard.
 var pasted="Éowyn雪12345678901234567890"
 a.name_input.insert_text_at_caret(pasted)
 check(a.name_input.text==pasted.left(16),"pasted text limited by character count")
 await click(["preview_starter",4])
 await begin(4,pasted.left(16))
 a.execute(["title"])
 await boot()
 check(a.journey==2 and current()==pasted.left(16),"new name independent after reboot")
 a.execute(["saves"])
 a.execute(["pick_slot",1])
 check(a.journey==2 and current()==pasted.left(16),"browsing leaves active player alone")
 check(a.journey_previews[1].get("player_name")=="Zoë 天星" and a.manual_preview.get("player_name")=="Zoë 天星","both previews keep original name")
 a.execute(["load_slot"])
 check(a.journey==1 and current()=="Zoë 天星" and a.save_data.party==[0,5],"switch to first autosave")
 a.execute(["title"])
 a.execute(["saves"])
 a.execute(["pick_slot",1])
 a.execute(["restore_save"])
 check(a.journey==3 and current()=="Zoë 天星" and a.save_data.party==[5],"restore checkpoint in independent Journey")
 check(raw(a.journey_path(1))==original and raw(a.snapshot_path(1))==checkpoint,"restore keeps original autosave and manual file")
 check(stored_name(a.journey_path(2))==pasted.left(16) and stored_name(a.journey_path(3))=="Zoë 天星","new and restored Journeys keep separate names")
 await boot()
 check(a.journey==3 and current()=="Zoë 天星","restored name survives reboot")
 a.execute(["launch",true])
 check(a.qa and current()!="Zoë 天星","QA player independent")
 a.execute(["title"])
 check(not a.qa and current()=="Zoë 天星","return from QA restores current player")

func defaults():
 for id in a.NAMES.size():
  if not await new_game():return
  a.execute(["preview_starter",id])
  check(a.name_input.placeholder_text==a.NAMES[id],"placeholder follows "+a.NAMES[id])
  if id%2:a.name_input.text="    "
  await begin(id,a.NAMES[id])
  a.execute(["title"])

func migration():
 for data in [{},{"player_name":null},{"player_name":123},{"player_name":[]},{"player_name":"  "},
   {"player_name":"  Éda\t  Moon\n  "},{"player_name":"12345678901234567890"},{"starter":-1}]:
  var expected=a.NAMES[7]
  if data.has("starter"):expected=a.NAMES[0]
  elif data.get("player_name") is String and not data.player_name.strip_edges().is_empty():
   expected="Éda Moon" if data.player_name.contains("Moon") else "1234567890123456"
  var legacy={"begun":true,"starter":7,"party":[0,7],"owned":[0,7],"slots":2,"gold":921,"campaign":4}
  legacy.merge(data,true)
  var slot=a.journey_count+1
  check(a.write_checkpoint(a.journey_path(slot),legacy),"write disposable legacy save")
  a.choose_journey(slot)
  check(current()==expected,"legacy migration "+JSON.stringify(data)+" -> "+expected)
  check(a.save_data.party==[0,7] and a.save_data.gold==921 and a.save_data.campaign==4,"migration preserves party and progress")
  a.persist()
  var first=raw(a.save_path())
  a.profile(false)
  a.persist()
  check(current()==expected and stored_name(a.save_path())==expected and raw(a.save_path())==first,"name migration is idempotent")

func run():
 var base=OS.get_environment("GUILDFALL_QA_DIR")
 if base.is_empty():base=OS.get_user_data_dir()
 folder=base.path_join("names-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(2)
  return
 await boot()
 await canceled(true)
 if not errors:await first_journey()
 if not errors:await canceled(false)
 if not errors:await switching()
 if not errors:await defaults()
 if not errors:migration()
 a.queue_free()
 await process_frame
 print("PLAYER NAMES checks=",checks," failures=",errors)
 quit(int(errors>0))

extends SceneTree

# Use the shipped combat, journal, navigation and disk serialization, with
# all files redirected into a brand-new disposable fixture.
class Trial:
 extends "res://main.gd"
 var folder=""
 func audio_path():return folder.path_join("audio.cfg")
 func slots_path():return folder.path_join("slots.cfg")
 func journey_path(n):return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n):return folder.path_join("snapshot-%d.json"%n)
 func save_path():return folder.path_join("lab.json") if qa else journey_path(journey)
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)
  screen="title"

var a
var folder=""
var checks=0
var failures=0
var views=0
var battles=0

func _initialize():run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  if failures<=25:print("FAIL ",why)
 return ok

func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 views+=1
 check(not a.buttons.is_empty(),"no controls on "+a.screen)
 for i in a.buttons.size():
  var b=a.buttons[i]
  check(Rect2(0,0,1600,900).encloses(b[0]) and b[0].size.y>=36,"invalid "+str(b[1]))
  for j in i:
   check(not b[0].intersects(a.buttons[j][0]),"overlap "+str(b[1])+" "+str(a.buttons[j][1]))

func click(action):
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 return check(false,"missing "+str(action)+" on "+a.screen)

func tick():
 a.age+=.05
 a.update_combat(.05)

func play():
 battles+=1
 a.auto_attack=true
 for i in 4000:
  if a.result!="":break
  tick()
 return check(a.result==("Sparring won" if a.mode==4 else "Victory"),"could not win "+a.mission_title+" ("+a.result+")")

func setup_party(ids):
 var s=a.save_data
 s.begun=true
 s.slots=ids.size()
 s.party=ids.duplicate()
 s.owned=ids.duplicate()
 s.starter=ids[0]
 s.xp.fill(60*600)
 for prop in ["armor","weapon","talent"]:s[prop].fill(15)

func reload_notes():
 var saved=a.save_data.journal.duplicate(true)
 var bag=a.save_data.backpack.duplicate(true)
 var path=a.save_path()
 check(FileAccess.file_exists(path),"expected a physical autosave")
 # Do not call persist here. Discoveries must have been saved by real gameplay.
 a.profile(a.qa)
 check(a.save_data.journal==saved and a.save_data.backpack==bag,"notes or loot lost on reload")
 check(a.battle_entries.is_empty() and not a.notes_changed and a.journal_pick==0,"transient journal state carried between profiles")

func open_journal():
 a.enter("village")
 a.execute(["ledger","ledger"])
 await frame()
 if not click(["ledger","journal"]):return false
 await frame()
 return check(a.screen=="journal" and a.journal_origin=="ledger","ledger did not open journal")

func empty_and_practice():
 check(a.save_data.journal=={},"new journey already has sightings")
 if not await open_journal():return
 check(a.buttons.size()==2 and a.buttons.any(func(b):return b[1]==["find_foes","bestiary"]) and not a.buttons.any(func(b):return b[1][0]=="page"),"empty journal links the monster guide without recorded entries")
 click(["go","ledger"])
 check(a.screen=="ledger","journal must return to the ledger")
 setup_party([4])
 a.enter("arena")
 a.test_hero=4
 a.opponent=7
 a.combat(4)
 check(a.battle_entries.is_empty() and a.save_data.journal.is_empty(),"sparring opened a monster entry")
 # A friendly duel may end in a draw, but it must never add a monster.
 for i in 1850:
  if a.result!="":break
  tick()
 check(a.result.begins_with("Sparring") and a.save_data.journal.is_empty(),"sparring wrote a monster entry")
 check(a.foes.all(func(f):return not f.has("journal_id")),"guildmate received a monster key")

func campaign():
 a.enter("campaign")
 a.auto_attack=false
 a.combat(7,1)
 var logbook=a.save_data.journal
 if not check(logbook.keys()==["field_hound"] and a.foes.size()==2,"same-species pack should produce one sighting"):return
 var hound=logbook.field_hound
 check(hound.place==a.CHAPTERS[0].name and hound.style!="" and hound.counter=="" and hound.loot=="","new entry must be descriptive but blank for counter and loot")
 a.skill(a.team[0],2)
 for i in 96:
  if hound.counter!="":break
  tick()
 check(hound.counter.contains(a.NAMES[4]) and hound.counter.contains("guard"),"Shield Wall did not record a real defended hit")
 a.execute(["leave"])
 check(a.screen=="campaign" and a.save_data.campaign==0 and a.save_data.backpack.is_empty(),"retreat changed rewards")
 reload_notes()
 a.combat(7,1)
 if not play():return
 logbook=a.save_data.journal
 if not check(logbook.size()==2 and "mountain_wolf" in logbook and a.save_data.backpack.size()==1,"wave two or loot not recorded"):return
 var item=a.save_data.backpack[0]
 var item_text=a.LOOT_GRADE[item[2]]+" "+a.loadout_name(item[0],item[1])
 for key in logbook:
  check(logbook[key].loot.contains(item_text) and logbook[key].loot.contains(a.CHAPTERS[0].name),"not the actual battle drop on "+key)
 var first=logbook.field_hound.duplicate(true)
 reload_notes()
 var s=a.save_data
 while s.backpack.size()<a.bag_capacity():s.backpack.append([0,0,0,0])
 var full=s.backpack.duplicate(true)
 a.enter("campaign")
 a.combat(7,2)
 if not play():return
 check(s.backpack==full and a.loot_notice.to_lower().contains("full"),"full bag should refuse a new drop")
 check(s.journal.field_hound==first,"repeated encounter replaced first place, counter or loot")
 for kind in ["orc_fighter","orc_shaman"]:
  check(s.journal.has(kind) and s.journal[kind].loot=="","full bag invented loot for "+kind)
 reload_notes()
 setup_party([0,1,2,7])
 for rank in range(3,9):
  a.enter("campaign")
  a.combat(7,rank)
  if not play():return
  for pack in a.CHAPTERS[rank-1].waves:
   for kind in pack:check(a.save_data.journal.has(kind),"missing "+kind+" after Chapter "+str(rank))
 check(a.save_data.journal.size()==12 and a.save_data.backpack==full,"expected twelve campaign species with the original items")
 a.enter("arena")
 a.combat(6,1)
 if not play():return
 check(a.save_data.journal.size()>12,"tower should add a third journal page")
 reload_notes()

func pagination():
 var snapshot=a.save_data.duplicate(true)
 if not await open_journal():return
 var count=a.save_data.journal.size()
 if not check(count>12,"expected three pages"):return
 var offset=0
 while offset<count:
  var rows=a.buttons.filter(func(b):return b[1][0]=="page" and b[0].position.y<740)
  check(rows.size()==mini(6,count-offset),"incorrect page size at "+str(offset))
  for i in rows.size():
   var entry=rows[i]
   check(entry[1]==["page",offset+i],"wrong page row")
   a.tap(entry[0].get_center())
   check(a.journal_pick==offset+i,"selection did not follow click")
   await frame()
  offset+=6
  a.tap(Vector2(447,785))
  check(a.journal_pick==(offset if offset<count else 0),"Next did not wrap or move to next page")
  await frame()
 a.tap(Vector2(198,785))
 check(a.journal_pick==count-1,"Prev did not wrap to final monster")
 await frame()
 a.tap(Vector2(198,785))
 check(a.journal_pick==6,"Prev skipped middle page")
 a.execute(["page",-1])
 check(a.journal_pick==0,"negative index not clamped")
 a.execute(["page",count])
 check(a.journal_pick==count-1,"oversize index not clamped")
 click(["go","ledger"])
 check(a.screen=="ledger" and a.save_data==snapshot,"browsing changed the save or lost the ledger route")
 a.enter("village")
 a.npc_talk(4)
 a.npc_answer(4)
 await frame()
 check(a.screen=="journal","Oren did not open his journal")
 click(["go","village"])
 check(a.screen=="village","journal should return directly to Oren’s village")

func bell():
 a.profile(true)
 check(a.save_data.journal.is_empty(),"campaign discoveries leaked into the test journey")
 a.save_data.campaign=6
 setup_party([4])
 a.auto_attack=false
 a.enter("chronicle")
 a.combat(a.BELL_MODE)
 var book=a.save_data.journal
 if not check(book.keys()==["bell_keeper"],"Bell Keeper preview created false chapter or sprite sightings"):return
 check(book.bell_keeper.style.contains("stun") and book.bell_keeper.loot=="","boss notes missing counter hint or gave premature prize")
 for i in 100:
  if a.bell_impact>0:break
  tick()
 a.skill(a.team[0],0)
 tick()
 check(a.bell_interrupts==1 and book.bell_keeper.counter.contains("stun"),"actual interrupt not recorded")
 check(book.size()==1,"stopped toll created a false discovery")
 for i in 175:
  if a.bell_rings>0:break
  tick()
 if not check(book.size()==2 and book.has("undead_knight"),"real guard did not receive its own entry"):return
 a.execute(["leave"])
 reload_notes()
 setup_party([0,1,2,7])
 a.combat(a.BELL_MODE)
 if not play():return
 book=a.save_data.journal
 check(book.size()==2 and book.undead_knight.loot=="","legendary bounty mistakenly awarded to guard")
 check(book.bell_keeper.loot.contains("legendary") and a.save_data.bell_gear_due and a.save_data.backpack.is_empty(),"one pending legendary choice should belong to Keeper")
 reload_notes()
 var cleared=a.save_data.duplicate(true)
 a.enter("chronicle")
 a.combat(a.BELL_MODE)
 if not play():return
 check(a.save_data==cleared,"replayed Keeper issued unearned loot or progression")
 if await open_journal():
  click(["page",0])
  await frame()
  click(["page",1])
  await frame()

func run():
 seed(2245)
 var directory=OS.get_environment("GUILDFALL_QA_DIR")
 if directory.is_empty():directory=OS.get_cache_dir()
 folder=directory.path_join("guildfall-journal-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  print("FAIL cannot create isolated journal fixture")
  quit(2)
  return
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 await empty_and_practice()
 campaign()
 await pagination()
 await bell()
 a.queue_free()
 await process_frame
 print("JOURNAL checks=",checks," battles=",battles," views=",views," failures=",failures)
 quit(1 if failures else 0)

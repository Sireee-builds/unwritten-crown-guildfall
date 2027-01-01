extends SceneTree

# Follow real menu routes in a temporary party without reading a personal Journey.
class Trial:
 extends "res://main.gd"
 var talk_labels=0
 func ink(s,p,fs,color,fancy=false,width=4):
  if s=="E   Talk":talk_labels+=1
  super.ink(s,p,fs,color,fancy,width)
 func _draw():
  talk_labels=0
  super._draw()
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
 test_campaign_pick()
 test_armory_target()
 test_quest_return()
 await test_street_prompt()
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

func test_campaign_pick():
 a.save_data.campaign=5
 a.enter("campaign")
 check(a.campaign_index==5,"Entering from town offers the next chapter")
 a.execute(["chapter",1])
 press(KEY_P)
 press(KEY_ESCAPE)
 check(a.screen=="campaign" and a.campaign_index==1,"Change Party should preserve a replay chapter")
 a.execute(["chapter",7])
 a.execute(["go","roster"])
 a.execute(["go","campaign"])
 check(a.campaign_index==7,"A locked chapter preview survives a roster visit")
 a.execute(["start",7])
 check(a.screen=="campaign","A preserved locked preview cannot start a battle")
 a.enter("village")
 a.enter("campaign")
 check(a.campaign_index==5,"A fresh visit still highlights the next chapter")
 a.enter("village")

func test_armory_target():
 a.enter("roster")
 a.execute(["select",7])
 a.execute(["reserve"])
 check(7 not in a.save_data.party,"Liora is in reserve")
 a.execute(["go","shop"])
 check(a.selected==7,"Armory should keep the owned hero selected on the roster")
 var party=a.save_data.party.duplicate()
 var leader_weapon=a.item_rank(party[0],0)
 var old_weapon=a.item_rank(7,0)
 a.execute(["forge","item",0])
 a.execute(["forge","buy"])
 check(a.item_rank(7,0)==old_weapon+1,"Upgrade the selected reserve hero")
 check(a.item_rank(party[0],0)==leader_weapon and a.save_data.party==party,"Leave the leader and formation unchanged")
 a.enter("village")
 a.enter("roster")
 a.execute(["select",6])
 a.execute(["go","shop"])
 check(a.selected==party[0],"An unowned selection cannot be upgraded")
 a.enter("village")
 a.enter("shop")
 check(a.selected==party[0],"Visiting the smith directly selects the leader")
 a.enter("village")

func test_quest_return():
 a.enter("guild")
 a.execute(["go","quests"])
 a.execute(["choose",1])
 a.execute(["go","roster"])
 press(KEY_ESCAPE)
 check(a.screen=="quests" and a.selected_q==1,"Return to the selected contract")
 check(a.nav_origin=="guild","The quest board should still remember the Guild Hall")
 press(KEY_ESCAPE)
 check(a.screen=="guild","Back should return to the hall after managing the quest party")
 a.enter("village")
 a.execute(["go","quests"])
 a.execute(["go","roster"])
 a.execute(["go","shop"])
 a.execute(["go","quests"])
 press(KEY_ESCAPE)
 check(a.screen=="village","An unrelated quest visit must not inherit the hall")

func test_street_prompt():
 a.enter("village")
 a.save_data.mill=true
 a.pos=a.BAKEHOUSE_DOOR
 a.queue_redraw()
 await process_frame
 await process_frame
 check(a.talk_labels==0,"No talk prompt when E will open the bakehouse")
 a.pos=a.outdoor[0].p
 a.queue_redraw()
 await process_frame
 await process_frame
 check(a.talk_labels==1,"Show a talk prompt when E will speak to Mara")

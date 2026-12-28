extends SceneTree

# Only the expedition clock is virtual. Earn and claim on isolated Journeys,
# exercising the same battles, profile migration and disk writes as gameplay.
class Trial:
 extends "res://main.gd"
 var folder=""
 var now=1800000000
 var fail_writes=false
 var write_attempts=0
 func write_checkpoint(path,data):
  write_attempts+=1
  if fail_writes:return false
  return super.write_checkpoint(path,data)
 func trip_time() -> int:
  return now
 func slots_path():
  return folder.path_join("slots.cfg")
 func journey_path(n):
  return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n):
  return folder.path_join("checkpoint-%d.json"%n)
 func save_path():
  return folder.path_join("qa.json") if qa else journey_path(journey)
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="village"

const KEYS=["road","contracts","signal","crossing","silence","aurelis","recruit","squad","reunion","mill","voyage","scholar","steel","armor","depths","arena","spire","sky"]
var a
var checks=0
var failures=0
var fights=0

func _initialize():
 run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  if failures<=16:print("FAIL ",why)
 return ok

func state(key):
 return a.save_data.honors.get(key,0)

func expect_status(key,value):
 var actual=state(key)
 check(actual==value and (value!=0 or not a.save_data.honors.has(key)),"%s status %s, wanted %d"%[key,actual,value])

func disk():
 return FileAccess.get_file_as_string(a.save_path())

func reload_save(note):
 var before=JSON.stringify(a.save_data)
 check(disk()==before,note+" written to disk")
 a.profile(false)
 check(JSON.stringify(a.save_data)==before,note+" restored exactly")

func reject(action,note):
 var frozen=JSON.stringify(a.save_data)
 var file=disk()
 a.execute(action)
 check(JSON.stringify(a.save_data)==frozen and disk()==file,note)

func fixture(data):
 a.journey+=1
 a.journey_count=a.journey
 var file=FileAccess.open(a.journey_path(a.journey),FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()
 a.profile(false)
 a.enter("village")

func check_catalog():
 check(a.HONORS.size()==KEYS.size(),"18 honors")
 for i in mini(a.HONORS.size(),KEYS.size()):
  var row=a.HONORS[i]
  if not check(row.size()==6 and row[0]==KEYS[i],"stable achievement id "+str(i)):continue
  check(row[1]!="" and row[2]!="" and row[3]>0,"description and target "+row[0])
  check(row[4]>=0 and row[5]>=0 and row[4]+row[5]>0,"nonnegative payout "+row[0])
  expect_status(row[0],0)
 check(a.save_data.dungeon_mask==0 and a.save_data.expeditions_done==0,"no lifetime wins or expeditions at start")

func legacy():
 for broken in [null,"road",[],{"fake":1,"voyage":"1","armor":-1,"road":1.75,"contracts":true,"sky":3}]:
  fixture({"begun":true,"honors":broken,"expeditions_done":-3,"dungeon_mask":15})
  check(a.save_data.honors.is_empty(),"malformed or unknown honors ignored")
  check(a.save_data.expeditions_done==0 and a.save_data.dungeon_mask==0,"invalid counters cannot issue achievements")
  a.execute(["honors"])
  reject(["claim_honor","fake"],"unknown catalog entry ignored")
 var notes={}
 for i in 10:notes[a.MOBS[i]]={"place":"Forest","style":"Ranged","counter":"","loot":""}
 var old={"begun":true,"day":"2001-01-01","owned":[0,1,2,3,4,5,6,7],"slots":4,"party":[1,5,6,7],
  "campaign":8,"quests":7,"mill":true,"bell_trophy":true,"journal":notes,"arena":11,"tower":51,
  "gold":211,"cores":4,"weapon":[0,0,0,0,0,3,0,0],"armor":[0,0,0,0,0,0,0,3],"runs":[1,1,1],"departures":2}
 fixture(old)
 for k in KEYS:expect_status(k,0 if k in ["voyage","depths"] else 1)
 check(a.save_data.gold==211 and a.save_data.cores==4,"legacy discovery does not auto-pay")
 a.persist()
 reload_save("retroactive honors")
 # Neither a spent attempt nor a departure proves a successful trip.
 old.day=Time.get_date_string_from_system()
 old.dispatch_day=old.day
 fixture(old)
 check(a.save_data.runs==[1,1,1] and a.save_data.departures==2,"spent daily counters loaded")
 expect_status("voyage",0)
 expect_status("depths",0)
 for k in ["road","armor","steel","reunion"]:expect_status(k,1)
 fixture({"begun":true,"quests":6,"campaign":5,"party":[0],"owned":[0],"slots":4,"tower":10,"arena":10,
  "armor":[3,15,0,0,0,0,0,0],"boots":[0,-1,-1,-1,-1,-1,-1,-1],"weapon":[2,15,0,0,0,0,0,0],"dungeon_mask":6})
 for key in KEYS:expect_status(key,0)
 fixture({"begun":true,"quests":1,"campaign":6,"honors":{"road":2,"unknown":1},"dungeon_mask":7,"expeditions_done":1,"gold":117})
 expect_status("road",2)
 expect_status("signal",1)
 expect_status("depths",1)
 expect_status("voyage",1)
 check(a.save_data.gold==117,"previously paid save not paid on load")
 a.execute(["honors"])
 reject(["claim_honor","road"],"old claim cannot pay twice")
 reject(["claim_honor","unknown"],"unknown key cannot pay")

func smith_and_roster():
 fixture({"begun":true,"gold":400000,"cores":2000})
 a.enter("roster")
 for id in [1,2,7,3,4,5,6]:
  a.execute(["select",id])
  a.execute(["recruit"])
  expect_status("recruit",1)
  expect_status("reunion",1 if id==6 else 0)
  expect_status("squad",0)
 for i in 3:a.execute(["unlock"])
 expect_status("squad",0)
 for id in [1,2,7]:
  a.execute(["select",id])
  a.execute(["deploy"])
  expect_status("squad",1 if id==7 else 0)
 a.execute(["reserve"])
 check(a.save_data.party.size()==3,"reserve after completing team")
 expect_status("squad",1)
 a.execute(["deploy"])
 a.enter("shop")
 a.selected=0
 for rank in range(1,4):
  a.execute(["gear",0])
  expect_status("steel",int(rank==3))
  a.execute(["gear",1])
  expect_status("armor",int(rank==3))
 var s=a.save_data
 s.backpack=[[0,0,0,0],[0,1,0,0]]
 check(a.equip_loot(false,0) and a.equip_loot(false,1),"legitimate downgrade")
 check(a.equipment_reduction(0)==2 and a.item_rank(0,0)==0,"both thresholds no longer currently met")
 expect_status("armor",1)
 expect_status("steel",1)
 reload_save("single and full-team milestones")
 expect_status("armor",1)
 expect_status("steel",1)

func voyage():
 a.execute(["ledger","expeditions"])
 a.execute(["dispatch",3,0])
 reject(["claim"],"early return cannot earn achievement")
 a.execute(["recall"])
 check(a.save_data.expeditions_done==0,"recalled hero does not count")
 expect_status("voyage",0)
 a.execute(["dispatch",3,0])
 a.now+=600
 a.profile(false)
 a.execute(["ledger","expeditions"])
 expect_status("voyage",0)
 a.execute(["claim"])
 check(a.save_data.expeditions_done==1,"successful expedition counted")
 expect_status("voyage",1)
 reject(["claim"],"no second expedition settlement")
 reload_save("successful voyage")

func battle(mode,tier,win=true):
 a.enter("quests" if mode==0 else ("dungeons" if mode in [1,2,3] else ("campaign" if mode==7 else "arena")))
 a.auto_attack=true
 a.combat(mode,tier)
 fights+=1
 if not check(a.screen=="fight" and a.mode==mode,"battle opened "+str([mode,tier])):return
 if not win:
  for hero in a.team:hero.hp=0
 for i in 4800:
  if a.result!="":break
  a.update_combat(.05)
 check(a.result==("Victory" if win else "Defeat"),"battle result "+str([mode,tier,a.result]))
 var frozen=JSON.stringify(a.save_data)
 for i in 4:a.finish(true)
 check(frozen==JSON.stringify(a.save_data),"repeated finish cannot award again "+str([mode,tier]))

func battles():
 var s=a.save_data
 s.xp.fill(59400)
 for key in ["weapon","armor","talent"]:s[key].fill(15)
 s.helm.fill(-1)
 s.boots.fill(-1)
 s.home_rank=3
 a.selected_q=0
 battle(0,1,false)
 expect_status("road",0)
 for q in 3:
  a.selected_q=q
  battle(0,1)
  expect_status("road",1)
  expect_status("contracts",int(q==2))
  expect_status("scholar",int(s.journal.size()>=10))
 a.execute(["ledger","mill"])
 expect_status("mill",0)
 a.execute(["repair"])
 expect_status("mill",1)
 reject(["repair"],"repeated mill interaction")
 battle(1,1,false)
 check(s.dungeon_mask==0,"defeat never awards dungeon credit")
 battle(1,1)
 check(s.dungeon_mask==1,"gold dungeon bit")
 battle(2,1)
 battle(2,1)
 check(s.dungeon_mask==3,"repeat XP win cannot replace core dungeon")
 expect_status("depths",0)
 s.day="2001-03-04"
 a.reset_day()
 check(s.runs==[0,0,0] and s.dungeon_mask==3,"lifetime wins persist across midnight")
 battle(3,1)
 check(s.dungeon_mask==7,"all three dungeons")
 expect_status("depths",1)
 for chapter in range(1,9):
  battle(7,chapter)
  expect_status("signal",int(chapter>=6))
  expect_status("crossing",int(chapter>=7))
  expect_status("aurelis",int(chapter>=8))
  expect_status("scholar",int(s.journal.size()>=10))
 battle(a.BELL_MODE,1,false)
 expect_status("silence",0)
 battle(a.BELL_MODE,1)
 expect_status("silence",1)
 s.arena=10
 a.persist()
 expect_status("arena",0)
 battle(5,10)
 expect_status("arena",1)
 s.tower=10
 a.persist()
 expect_status("spire",0)
 battle(6,10)
 expect_status("spire",1)
 s.tower=50
 a.persist()
 expect_status("sky",0)
 battle(6,50)
 expect_status("sky",1)
 expect_status("scholar",1)
 a.enter("village")
 reload_save("completed challenges")
 for k in KEYS:expect_status(k,1)

func claims():
 reject(["claim_honor","road"],"village cannot directly pay an honor")
 a.execute(["honors"])
 if not check(a.screen=="honors","book accessible from village"):return
 check(a.rewards_ready()==18,"18 rewards ready")
 for tab in 3:check(a.rewards_ready(tab)==6,"six rewards on tab "+str(tab))
 reject(["claim_honor",""],"empty key rejected")
 reject(["claim_honor","Road"],"wrong key rejected")
 var before=a.write_attempts
 a.fail_writes=true
 reject(["claim_honor","road"],"unavailable save refuses claim without changing progress")
 check(a.write_attempts>before,"save failure exercised")
 expect_status("road",1)
 a.fail_writes=false
 var original=a.save_data.duplicate(true)
 var claimed=0
 var total_gold=0
 var total_cores=0
 for row in a.HONORS:
  var key=row[0]
  expect_status(key,1)
  var expected=a.save_data.duplicate(true)
  expected.gold+=row[4]
  expected.cores+=row[5]
  expected.honors[key]=2
  check(a.honor_tab==int(claimed/6),"first unclaimed tab selected")
  a.execute(["claim_honor",key])
  claimed+=1
  check(a.rewards_ready()==18-claimed,"badge count after "+key)
  check(a.save_data==expected,"exact one-time payment for "+key)
  expect_status(key,2)
  for i in 3:reject(["claim_honor",key],"repeated claim "+key)
  total_gold+=row[4]
  total_cores+=row[5]
  reload_save("paid "+key)
  a.enter("village")
  a.execute(["honors"])
  reject(["claim_honor",key],"duplicate after save "+key)
 check(a.save_data.gold==original.gold+total_gold and a.save_data.cores==original.cores+total_cores,"catalog total paid exactly once")
 var paid=JSON.stringify(a.save_data)
 for attempt in 3:
  a.persist()
  a.profile(false)
 check(JSON.stringify(a.save_data)==paid,"rescans do not reset claims")
 a.execute(["honor_back"])
 check(a.screen=="village","book returns to village")
 a.enter("ledger")
 a.execute(["honors"])
 check(a.screen=="honors","book accessible from ledger")
 for key in KEYS:
  reject(["claim_honor",key],"paid honor cannot be reissued from ledger")
 a.execute(["honor_back"])
 check(a.screen=="ledger","book returns to ledger")
 var source=a.journey
 a.enter("village")
 a.save_checkpoint()
 a.view_journey(source)
 a.load_journey(true)
 check(a.journey!=source and JSON.stringify(a.save_data)==paid,"checkpoint recreates the same paid record")
 a.execute(["honors"])
 reject(["claim_honor","sky"],"paid checkpoint cannot pay again")
 var balance=[a.save_data.gold,a.save_data.cores]
 a.selected_q=0
 battle(0,1)
 check(a.save_data.gold==balance[0]+a.CONTRACTS[0].repeat and a.save_data.cores==balance[1],"repeated victory only pays the replay bounty")
 a.enter("village")
 a.execute(["honors"])
 expect_status("road",2)
 check(a.rewards_ready()==0,"repeating a milestone does not renew a receipt")
 reject(["claim_honor","road"],"repeated contract cannot pay an honor twice")
 a.profile(true)
 expect_status("road",0)
 expect_status("sky",0)
 a.choose_journey(source)
 check(JSON.stringify(a.save_data)==paid,"QA save independent")
 a.choose_journey(a.journey_count+1)
 for key in KEYS:expect_status(key,0)

func run():
 var base=OS.get_environment("GUILDFALL_QA_DIR")
 if base.is_empty():base=OS.get_user_data_dir()
 var folder=base.path_join("achievements-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(2)
  return
 seed(31021)
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 check_catalog()
 a.save_data.begun=true
 a.persist()
 a.execute(["honors"])
 for key in KEYS:reject(["claim_honor",key],"locked "+key)
 legacy()
 smith_and_roster()
 voyage()
 battles()
 if failures==0:claims()
 a.queue_free()
 await process_frame
 print("ACHIEVEMENTS battles=",fights," checks=",checks," failures=",failures)
 quit(int(failures>0))

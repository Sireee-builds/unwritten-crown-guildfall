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

const KEYS=[
 "road","contracts","signal","crossing","silence","aurelis",
 "recruit","squad","reunion","mill","voyage","scholar",
 "steel","armor","depths","arena","spire","sky",
 "first_ascent","canopy","frost","forge","highrise","pinnacle",
 "tracks","raiders","crypt","patrol","lords","bestiary",
 "veteran","edge","champion","estate","scout","tactician"]
const CLEARS={5:"first_ascent",10:"spire",20:"canopy",30:"frost",40:"forge",50:"sky",75:"highrise",100:"pinnacle"}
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
 check(a.HONORS.size()==KEYS.size(),"36 honors")
 check(a.HONOR_TABS.size()==6 and a.HONOR_PAGE_SIZE==6,"six books of six")
 for i in mini(a.HONORS.size(),KEYS.size()):
  var row=a.HONORS[i]
  if not check(row.size()==6 and row[0]==KEYS[i],"stable achievement id "+str(i)):continue
  check(row[1]!="" and row[2]!="" and row[3]>0,"description and target "+row[0])
  check(row[4]>=0 and row[5]>=0 and row[4]+row[5]>0,"nonnegative payout "+row[0])
  expect_status(row[0],0)
 check(a.save_data.dungeon_mask==0 and a.save_data.expeditions_done==0,"no lifetime wins or expeditions at start")

func legacy():
 for broken in [null,"road",[],{"fake":1,"voyage":"1","armor":-1,"road":1.75,"contracts":true,"sky":3,
  "bestiary":"1","pinnacle":[],"scout":1.1,"tracks":true,"edge":0,"estate":{}}]:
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
 for k in KEYS.slice(0,18):expect_status(k,0 if k in ["voyage","depths"] else 1)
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
 for key in KEYS:expect_status(key,int(key=="first_ascent"))
 fixture({"begun":true,"quests":1,"campaign":6,"honors":{"road":2,"unknown":1},"dungeon_mask":7,"expeditions_done":1,"gold":117})
 expect_status("road",2)
 expect_status("signal",1)
 expect_status("depths",1)
 expect_status("voyage",1)
 check(a.save_data.gold==117,"previously paid save not paid on load")
 a.execute(["honors"])
 reject(["claim_honor","road"],"old claim cannot pay twice")
 reject(["claim_honor","unknown"],"unknown key cannot pay")
 # A veteran Journey may already have claimed the first edition of the book.
 var paid={}
 for k in KEYS.slice(0,18):paid[k]=2
 old.merge({"honors":paid,"tower":101,"arena":51,"journal":notes_for(a.beasts.keys()+["bell_keeper"],5),
  "xp":[0,26400,0,0,0,0,0,0],"weapon":[0,15,0,0,0,0,0,0],"home_rank":3,"chest_rank":3,
  "dungeon_mask":7,"expeditions_done":10},true)
 fixture(old)
 for i in 3:
  for k in KEYS:expect_status(k,2 if paid.has(k) else 1)
  check(a.save_data.gold==211 and a.save_data.cores==4,"no payout during upgrade or reload")
  check(a.rewards_ready()==18,"only new rewards pending after migration")
  reload_save("migrated 18 receipts")
 a.execute(["honors"])
 check(a.honor_tab==3,"jump past the claimed tabs")
 for k in paid:reject(["claim_honor",k],"migrated receipt still paid "+k)

func notes_for(ids,counters=0):
 var entries={}
 for id in ids:
  entries[id]={"place":"Forest","style":"Ranged","counter":"Stunned" if entries.size()<counters else "","loot":""}
 return entries

func evidence():
 var all=a.beasts.keys()+["bell_keeper"]
 check(all.size()==26,"25 beasts plus the Bell Keeper")
 var fake=[]
 for i in 26:fake.append("other_"+str(i))
 fixture({"begun":true,"journal":notes_for(fake,26)})
 for k in ["scholar","tracks","raiders","crypt","patrol","lords","bestiary","tactician"]:
  expect_status(k,0)
  check(a.honor_progress(k)==0,"unknown foes excluded from "+k)
 fixture({"begun":true,"journal":notes_for(all.slice(0,9)+[fake.front()])})
 expect_status("scholar",0)
 a.save_data.journal.merge(notes_for([all[9]]))
 a.persist()
 expect_status("scholar",1)
 var groups={"tracks":["field_hound","mountain_wolf"],"raiders":["orc_fighter","orc_shaman","troll_chief"],
  "crypt":["skeleton_warrior","shadow_assassin","fallen_champion","forgotten_king"],
  "patrol":a.SPIRE_GUARDS,"lords":a.SPIRE_BOSSES,"bestiary":all}
 for k in groups:
  var ids=groups[k]
  for missing in ids:
   var partial=notes_for(ids+[fake.front()])
   partial.erase(missing)
   fixture({"begun":true,"journal":partial})
   expect_status(k,0)
   check(a.honor_progress(k)==ids.size()-1,k+" needs "+missing)
   a.save_data.journal.merge(notes_for([missing]))
   a.persist()
   expect_status(k,1)
   check(a.honor_progress(k)==ids.size(),k+" complete with "+missing)
 var notes=notes_for(all,4)
 notes.merge(notes_for([fake.front()],1))
 notes[all[4]].counter="   "
 notes[all[5]].counter=42
 fixture({"begun":true,"journal":notes})
 expect_status("tactician",0)
 check(a.honor_progress("tactician")==4,"known counters only")
 a.save_data.journal[all[4]].counter="Guarded"
 a.persist()
 expect_status("tactician",1)
 fixture({"begun":true,"xp":[26399,59400,0,0,0,0,0,0],"weapon":[14,15,0,0,0,0,0,0],
  "backpack":[[0,0,4,15]],"home_rank":2,"chest_rank":3,"expeditions_done":9})
 for k in ["edge","veteran","estate","scout"]:expect_status(k,0)
 check(a.honor_progress("edge")==14 and a.honor_progress("veteran")==44,"ignore unrecruited heroes and stored equipment")
 a.save_data.xp[0]+=1
 a.persist()
 expect_status("veteran",1)
 check(a.equip_loot(false,0),"equip legendary weapon")
 expect_status("edge",1)
 reload_save("mastery at the exact threshold")

func press(code):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 a._input(event)

func hunt_navigation():
 # Navigation is read-only, including from the last page of the complete index.
 var before=JSON.stringify(a.save_data)
 for id in a.beasts.keys()+["bell_keeper"]:
  var hint=a.encounter_hint(id)
  check(hint!="" and hint!="Location unknown","encounter location for "+id)
  if id in a.SPIRE_GUARDS+a.SPIRE_MINIBOSSES+a.SPIRE_BOSSES:
   var stage=int(hint.get_slice("Floor ",1))
   check(stage>=a.save_data.tower and stage<a.save_data.tower+50 and id in a.encounter_pack(true,stage),"reachable next tower encounter for "+id)
 a.execute(["find_foes","tracks"])
 check(a.screen=="village","bestiary requires journal or book")
 press(KEY_B)
 check(a.screen=="honors" and a.honor_tab==0,"keyboard opens first unpaid tab")
 press(KEY_LEFT)
 check(a.honor_tab==5,"keyboard wraps to Mastery")
 press(KEY_RIGHT)
 check(a.honor_tab==0,"keyboard wraps to Story")
 press(KEY_ESCAPE)
 check(a.screen=="village","keyboard closes book")
 for origin in ["honors","journal"]:
  if origin=="honors":
   a.execute(["honors"])
   a.execute(["honor_tab",4])
  else:a.enter("journal")
  a.execute(["find_foes","unknown"])
  check(a.screen==origin,"unknown category ignored")
  for key in ["tracks","raiders","crypt","patrol","lords","bestiary"]:
   a.execute(["find_foes",key])
   if not check(a.screen=="sightings" and a.sight_category==key and a.sight_page==0,origin+" opens "+key):continue
   var pages=a.sight_pages()
   check(pages==(3 if key=="bestiary" else 1),"index pages for "+key)
   for page in pages:
    a.execute(["sight_page",page])
    check(a.sight_page==page,"index page "+str(page))
   a.execute(["sight_page",pages])
   check(a.sight_page==0,"wrap to first page")
   a.execute(["sight_page",-1])
   check(a.sight_page==pages-1,"wrap to last page")
   reject(["claim_honor","bestiary"],"cannot claim from index")
   if key=="bestiary":
    press(KEY_RIGHT)
    check(a.sight_page==0,"keyboard wraps forward in guide")
    press(KEY_LEFT)
    check(a.sight_page==pages-1,"keyboard wraps back in guide")
    press(KEY_ESCAPE)
   else:a.execute(["sight_back"])
   check(a.screen==origin,"index returns to "+origin)
   if origin=="honors":check(a.honor_tab==4,"keeps Journal tab")
  a.enter("village")
 check(JSON.stringify(a.save_data)==before and disk()==before,"sightings are read-only")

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
 for rank in range(4,16):
  a.execute(["gear",0])
  expect_status("edge",int(rank==15))
 var s=a.save_data
 s.backpack=[[0,0,0,0],[0,1,0,0]]
 check(a.equip_loot(false,0) and a.equip_loot(false,1),"legitimate downgrade")
 check(a.equipment_reduction(0)==2 and a.item_rank(0,0)==0,"both thresholds no longer currently met")
 expect_status("armor",1)
 expect_status("steel",1)
 expect_status("edge",1)
 for home in [true,false]:
  for step in 2:
   check(a.holdings_upgrade(home),"estate upgrade")
   expect_status("estate",int(not home and step==1))
 reload_save("single and full-team milestones")
 expect_status("armor",1)
 expect_status("steel",1)
 expect_status("edge",1)
 expect_status("estate",1)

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
 a.execute(["ledger","expeditions"])
 for n in range(2,11):
  if a.save_data.departures==2:
   a.save_data.dispatch_day="2001-01-01"
   a.reset_trips()
  a.execute(["dispatch",3,0])
  a.now+=600
  expect_status("scout",0)
  a.execute(["claim"])
  check(a.save_data.expeditions_done==n,"count only successful trips")
  expect_status("scout",int(n==10))
  reject(["claim"],"duplicate trip claim "+str(n))
 reload_save("tenth expedition")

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
 s.xp.fill(26399)
 for key in ["weapon","armor","talent"]:s[key].fill(15)
 s.helm.fill(-1)
 s.boots.fill(-1)
 a.selected_q=0
 battle(0,1,false)
 expect_status("road",0)
 expect_status("veteran",0)
 for q in 3:
  a.selected_q=q
  battle(0,1)
  expect_status("veteran",1)
  expect_status("road",1)
  expect_status("contracts",int(q==2))
  expect_status("tracks",1)
  expect_status("raiders",int(q>=1))
  expect_status("crypt",0)
  expect_status("scholar",int(s.journal.size()>=10))
 s.xp.fill(59400)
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
 s.arena=50
 a.persist()
 expect_status("champion",0)
 battle(5,50,false)
 expect_status("champion",0)
 battle(5,50)
 expect_status("champion",1)
 # Include all five tower champions and lords so all notes come from combat.
 for stage in [5,10,15,20,25,30,35,40,45,50,75,100]:
  s.tower=stage
  a.persist()
  if stage in CLEARS:
   expect_status(CLEARS[stage],0)
   check(a.honor_progress(CLEARS[stage])==stage-1,"unbeaten floor excluded "+str(stage))
  if stage==100:
   battle(6,stage,false)
   expect_status("pinnacle",0)
  battle(6,stage)
  if stage in CLEARS:expect_status(CLEARS[stage],1)
  expect_status("lords",int(stage>=50))
 for key in a.beasts.keys()+["bell_keeper"]:check(s.journal.has(key),"encountered "+key)
 check(s.journal.size()==26,"all entries from encounters")
 expect_status("scholar",1)
 expect_status("tactician",1)
 a.enter("village")
 reload_save("completed challenges")
 for k in KEYS:expect_status(k,1)

func claims():
 reject(["claim_honor","road"],"village cannot directly pay an honor")
 a.execute(["honors"])
 if not check(a.screen=="honors","book accessible from village"):return
 check(a.rewards_ready()==KEYS.size(),"all rewards ready")
 for tab in range(5,-1,-1):
  check(a.rewards_ready(tab)==6,"six rewards on tab "+str(tab))
  a.execute(["honor_tab",tab])
  check(a.honor_tab==tab,"tab accessible "+str(tab))
 for wrong in [-1,6]:
  a.execute(["honor_tab",wrong])
  check(a.honor_tab==0,"invalid tab ignored")
 reject(["claim_honor",""],"empty key rejected")
 reject(["claim_honor","Road"],"wrong key rejected")
 var before=a.write_attempts
 a.fail_writes=true
 reject(["claim_honor","road"],"unavailable save refuses claim without changing progress")
 reject(["claim_honor","pinnacle"],"save failure keeps late rewards unpaid")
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
  check(a.rewards_ready()==KEYS.size()-claimed,"badge count after "+key)
  check(a.rewards_ready(a.honor_tab)==6-((claimed-1)%6+1),"tab count after "+key)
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
 print("ACHIEVEMENTS receipts=",claimed," gold=",total_gold," cores=",total_cores)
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
 reject(["claim_honor","bestiary"],"journal receipt retained in checkpoint")
 reject(["claim_honor","pinnacle"],"tower receipt retained in checkpoint")
 reject(["claim_honor","tactician"],"mastery receipt retained in checkpoint")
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
 evidence()
 smith_and_roster()
 voyage()
 battles()
 if failures==0:
  hunt_navigation()
  claims()
 a.queue_free()
 await process_frame
 print("ACHIEVEMENTS battles=",fights," checks=",checks," failures=",failures)
 quit(int(failures>0))

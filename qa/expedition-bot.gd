extends SceneTree

# A deterministic clock replaces elapsed real time only in this trial.
# Every save path points to a unique scratch directory.
class Trial:
 extends "res://main.gd"
 var folder=""
 var now=0
 var labels=[]
 func _draw():
  labels.clear()
  super._draw()
 func txt(s,x,y,size=22,col=LIGHT,align=0,fancy=false):
  labels.append(str(s))
  super.txt(s,x,y,size,col,align,fancy)
 func outlined(s,x,y,fs,front=LIGHT):
  labels.append(str(s))
  super.outlined(s,x,y,fs,front)
 func trip_time() -> int:
  return now
 func slots_path():
  return folder.path_join("slots.cfg")
 func journey_path(n):
  return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n):
  return folder.path_join("snapshot-%d.json"%n)
 func save_path():
  return folder.path_join("qa.json") if qa else journey_path(journey)
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="village"

var a
var checks=0
var errors=0
const ROUTES=[[0,600,400,120,0],[3,1800,800,240,1],[7,5400,1500,420,2]]

func _initialize():
 run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  errors+=1
  print("FAIL ",why)
 return ok

func disk():
 return FileAccess.get_file_as_string(a.save_path())

func resume(note):
 var before=JSON.stringify(a.save_data)
 check(disk()==before,note+" persisted")
 a.profile(false)
 if not check(JSON.stringify(a.save_data)==before,note+" survived reload"):
  print("Saved trip ",JSON.parse_string(before).expedition," loaded trip ",a.save_data.expedition)

func snapshot():
 var s=a.save_data
 return [s.gold,s.cores,s.xp.duplicate(),s.party.duplicate(),s.owned.duplicate(),s.slots,s.runs.duplicate(),s.paid]

func reject(action,why):
 var before=JSON.stringify(a.save_data)
 var stored=disk()
 a.execute(action)
 check(JSON.stringify(a.save_data)==before and disk()==stored,why)

func fresh(chapter=7):
 a.journey+=1
 a.profile(false)
 var s=a.save_data
 s.begun=true
 s.campaign=chapter
 s.gold=7000
 s.cores=8
 s.owned=[0,1,2,3,4]
 s.party=[0,1]
 s.slots=2
 s.presets[0]=[2,0]
 s.xp=[600,3600,0,0,9000,0,0,0]
 s.runs=[1,2,1]
 s.paid=2
 a.persist()
 a.execute(["ledger","expeditions"])

func dispatch(hero,route):
 var old=snapshot()
 a.execute(["dispatch",hero,route])
 var trip=a.save_data.expedition
 if not check(trip.get("hero",-1)==hero and trip.get("route",-1)==route,"dispatched hero %d on route %d"%[hero,route]):return false
 check(trip.ends==a.now+ROUTES[route][1],"exact route duration")
 check(a.is_away(hero) and snapshot()==old,"reserve leaves without up-front rewards")
 resume("dispatch")
 return true

func restrictions():
 fresh(0)
 reject(["dispatch",0,0],"leader cannot leave")
 reject(["dispatch",1,0],"deployed ally cannot leave")
 reject(["dispatch",7,0],"unrecruited hero cannot leave")
 reject(["dispatch",2,-1],"negative route rejected")
 reject(["dispatch",2,3],"out-of-range route rejected")
 reject(["claim"],"cannot claim without a route")
 reject(["recall"],"cannot recall without a route")
 reject(["dispatch",2,1],"second route locked initially")
 reject(["dispatch",2,2],"third route locked initially")
 if not dispatch(2,0):return
 reject(["dispatch",3,0],"parallel trip denied")
 reject(["dispatch",2,0],"duplicate departure denied")
 a.execute(["orders","presets"])
 reject(["use_plan",0],"preset cannot deploy an away reserve")
 a.enter("roster")
 a.selected=2
 reject(["swap"],"leader swap cannot deploy an away reserve")
 a.save_data.slots=3
 a.persist()
 reject(["deploy"],"an open slot cannot deploy an away reserve")
 a.execute(["ledger","expeditions"])
 var old=snapshot()
 a.execute(["recall"])
 check(a.save_data.expedition.is_empty() and not a.is_away(2) and snapshot()==old,"recall returns hero without rewards")
 resume("recall")
 reject(["claim"],"a recalled trip has no payout")
 a.execute(["orders","presets"])
 a.execute(["use_plan",0])
 check(a.save_data.party==[2,0],"recalled hero is available again")
 a.execute(["ledger","expeditions"])
 if not dispatch(3,0):return
 a.execute(["recall"])
 resume("second recall")
 reject(["dispatch",4,0],"recall does not refund either daily departure")

func routes():
 for route in ROUTES.size():
  var spec=ROUTES[route]
  fresh(maxi(0,spec[0]-1))
  if spec[0]>0:
   reject(["dispatch",2,route],"chapter gate before route "+str(route))
   a.save_data.campaign=spec[0]
   a.persist()
  var expected=snapshot()
  if not dispatch(2,route):return
  var due=a.now+spec[1]
  a.now-=1
  reject(["claim"],"clock rollback cannot pay early")
  a.now=due-1
  reject(["claim"],"one second before deadline")
  resume("in progress")
  check(a.is_away(2),"unclaimed traveler remains unavailable")
  a.now=due
  a.profile(false)
  check(snapshot()==expected,"elapsed time alone cannot duplicate payouts")
  a.execute(["ledger","expeditions"])
  a.execute(["claim"])
  expected[0]+=spec[2]
  expected[1]+=spec[4]
  expected[2][2]+=spec[3]
  check(snapshot()==expected,"exact gold, cores and traveler-only XP for route "+str(route))
  check(a.save_data.expedition.is_empty() and not a.is_away(2),"claim returns reserve")
  reject(["claim"],"cannot double-claim")
  resume("claim")
  reject(["claim"],"cannot double-claim after reload")
  if not dispatch(3,route):return
  a.now+=spec[1]+15
  a.execute(["claim"])
  resume("late claim")
  reject(["dispatch",2,0],"daily limit shared across heroes and routes")

func training():
 fresh(6)
 reject(["train",2],"training locked before chapter seven")
 a.save_data.campaign=7
 a.save_data.gold=1199
 a.persist()
 reject(["train",2],"insufficient gold")
 a.save_data.gold=6000
 a.persist()
 reject(["train",0],"cannot train leader")
 reject(["train",1],"cannot train deployed hero")
 reject(["train",7],"cannot train unrecruited hero")
 reject(["train",4],"cannot train above deployed level")
 if not dispatch(2,0):return
 reject(["train",2],"cannot train away hero")
 var expected=snapshot()
 a.execute(["train",3])
 expected[0]-=1200
 expected[2][3]+=300
 check(snapshot()==expected and a.is_away(2),"only the chosen home reserve gains 300 XP")
 resume("training")
 a.execute(["recall"])
 # The level-7 deployed ally outranks the level-2 leader. The higher
 # level-16 reserve does not count toward the training ceiling.
 a.save_data.xp[2]=2925
 a.persist()
 expected=snapshot()
 a.execute(["train",2])
 expected[0]-=1200
 expected[2][2]=3000
 check(snapshot()==expected and a.level(2)==6,"partial lesson reaches one level below best deployed ally")
 reject(["train",2],"cannot pay for XP at the cap")
 a.save_data.party=[0]
 a.persist()
 reject(["train",3],"benching the strongest ally lowers the training ceiling")
 resume("training cap")

func rollover():
 fresh()
 if not dispatch(3,2):return
 var s=a.save_data
 # Simulate a previous saved date without changing the computer clock.
 s.day="2001-09-15"
 s.dispatch_day=s.day
 s.departures=2
 a.persist()
 var trip=s.expedition.duplicate()
 a.age=2.99
 a._process(.05)
 check(s.departures==0 and s.dispatch_day==s.day,"new day refills expedition departures")
 check(s.expedition==trip and a.is_away(3),"day change does not interrupt a traveler")
 a.profile(false)
 check(a.save_data.departures==0 and a.save_data.expedition==trip,"day reset survives reload")
 a.now=trip.ends
 a.execute(["claim"])
 check(a.save_data.departures==0,"yesterday's trip uses no new departure on claim")
 for id in [2,3]:
  if not dispatch(id,0):return
  a.execute(["recall"])
 reject(["dispatch",4,0],"two departures again after rollover")
 var current=disk()
 a.profile(true)
 check(a.save_data.departures==0 and a.save_data.expedition.is_empty(),"QA departures independent")
 a.profile(false)
 check(disk()==current and a.save_data.departures==2,"switching profiles cannot refill")

func migration():
 fresh()
 var valid={"hero":2,"route":0,"ends":a.now+600}
 var initial={"begun":true,"party":[0],"owned":[0,2],"gold":45,"campaign":7}
 var cases=[null,12,[],{},{"hero":2,"route":0},{"route":0,"ends":123},{"hero":2,"ends":123}]
 for spec in [["hero",0],["hero",1],["hero",-1],["hero",8],["hero","2"],["hero",2.5],["route",-1],["route",3],["route",.25],["ends",-1],["ends","4"]]:
  var broken=valid.duplicate()
  broken[spec[0]]=spec[1]
  cases.append(broken)
 for invalid in cases:
  var input=initial.duplicate()
  input.expedition=invalid
  input.departures="bad"
  var file=FileAccess.open(a.save_path(),FileAccess.WRITE)
  file.store_string(JSON.stringify(input))
  file.close()
  a.profile(false)
  check(a.save_data.expedition.is_empty() and a.save_data.departures==0,"invalid trip cleared "+str(invalid))
  check(a.save_data.gold==45 and a.save_data.party==[0] and 2 in a.reserves(),"no phantom reward or lost recruit")

func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 var seen=[]
 for b in a.buttons:
  var r=b[0]
  check(Rect2(0,0,1600,900).encloses(r) and r.size.y>=40,"size "+str(b[1]))
  for other in seen:
   if other[0].intersects(r):check(false,"overlap "+str(b[1])+" vs "+str(other[1]))
  seen.append(b)

func has(action):
 return a.buttons.any(func(b):return b[1]==action)

func click(action):
 await frame()
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 return check(false,"missing "+str(action)+" on "+a.screen)

func controls():
 fresh()
 a.save_data.owned=[0,1,2,3,4,5,6,7]
 a.save_data.party=[0]
 await frame()
 for id in 8:check(has(["reserve_pick",id])==(id>0),"reserve selection "+str(id))
 if not await click(["reserve_pick",7]):return
 if not await click(["route",2]):return
 if not await click(["dispatch",7,2]):return
 check(a.trip_clock()=="01:30:00" and a.is_away(7),"send button and countdown")
 await frame()
 check(has(["recall"]) and not has(["claim"]) and not has(["route",1]),"active route controls")
 a.enter("roster")
 if not await click(["select",7]):return
 await frame()
 check(not has(["deploy"]) and not has(["swap"]),"away roster action replaces deploy")
 if not await click(["ledger","expeditions"]):return
 if not await click(["go","roster"]):return
 check(a.screen=="roster","View Expedition returns to roster")
 if not await click(["select",7]):return
 if not await click(["ledger","expeditions"]):return
 a.now+=5399
 check(a.trip_clock()=="00:00:01","last second")
 await frame()
 check(not has(["claim"]) and has(["recall"]),"no early claim by click")
 a.now+=1
 await frame()
 check(has(["claim"]) and not has(["recall"]),"claim replaces recall at deadline")
 if not await click(["claim"]):return
 check(a.save_data.gold==8500 and a.save_data.cores==10 and a.save_data.xp[7]==420,"UI reward")
 if not await click(["reserve_pick",2]):return
 if not await click(["route",0]):return
 if not await click(["dispatch",2,0]):return
 if not await click(["recall"]):return
 check(a.save_data.departures==2 and not a.is_away(2),"UI recall consumes remaining departure")
 var key=InputEventKey.new()
 key.keycode=KEY_ESCAPE
 key.pressed=true
 a._input(key)
 check(a.screen=="roster","Esc returns to roster")
 fresh(0)
 a.save_data.owned=[0,1]
 await frame()
 check(a.ready_hero()==-1 and not has(["reserve_pick",0]) and not has(["reserve_pick",1]),"no reserve UI")
 reject(["dispatch",-1,0],"cannot dispatch an empty selection")

func dialogue(id,answer):
 var origin="home" if id==0 else "village"
 if id==0:a.open_home(0)
 else:a.enter("village")
 a.npc_talk(id)
 await frame()
 check(a.VILLAGERS[id][0] in a.labels,"resident name rendered")
 check(" ".join(a.labels).contains(a.resident_line(id,0,a.VILLAGERS[id][2])),"current resident greeting rendered")
 if not await click(["npc_choice",answer]):return
 check(a.npc_reply==answer+1,"mill resident answers")
 if not await click(["npc_choice",4]):return
 check(a.npc_id==-1 and a.screen=="mill" and a.mill_origin==origin,"visit mill from "+origin)
 if not await click(["go",origin]):return
 check(a.screen==origin and a.npc_id==-1,"back to "+origin)

func council():
 fresh(6)
 a.enter("guild")
 await frame()
 check("Willowbrook Guild Hall" in a.labels and "Aurelis Guild Hall" not in a.labels,"distinct original hall title")
 for target in ["village","roster","quests","shop"]:
  check(has(["go",target]),"original guild hall link "+target)
 if not await click(["ledger","ledger"]):return
 await frame()
 check("Guild Ledger" in a.labels and has(["go","guild"]),"ledger opened from original guild hall")
 for page in ["council","journal","mill","expeditions"]:check(has(["ledger",page]),"ledger link "+page)
 if not await click(["ledger","council"]):return
 check(a.screen=="ledger","council blocked until chapter seven")
 a.save_data.campaign=7
 a.save_data.party=[1]
 a.save_data.owned=[0,1,2,3,4,5,6,7]
 if not await click(["ledger","council"]):return
 check(a.screen=="council" and a.guild_page=="hall","council opened")
 await frame()
 check("Aurelis Guild Hall" in a.labels and "Willowbrook Guild Hall" not in a.labels,"distinct new hall title")
 for action in [["facility","hall"],["facility","trophies"],["facility","yard"],["chronicle","bell"],["go","ledger"]]:
  check(has(action),"hall control "+str(action))
 for id in 8:
  check(has(["reserve_pick",id])==(id!=1),"council seat for each reserve")
 for phase in 2:
  a.save_data.campaign=7+phase
  for id in 8:
   # Rotate the leader so each of the eight can visit the hall as a reserve.
   a.save_data.party=[(id+1)%8]
   if not await click(["reserve_pick",id]):return
   await frame()
   var expected=a.HALL_STORIES[id][phase]
   check(a.ready_hero()==id and a.NAMES[id] in a.labels and expected in a.labels,"actual reserve dialogue "+str([id,phase]))
   check(a.HALL_STORIES[id][1-phase] not in a.labels,"only current chapter dialogue")
   check(a.sans.get_string_size(expected,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<1470,"reserve chat fits")
 a.save_data.party=[1]
 check(a.ready_hero()==7,"selected a reserve from the back row")
 if not await click(["facility","trophies"]):return
 check(a.guild_page=="trophies","trophy tab")
 await frame()
 check("Shield of Aurelis" in " ".join(a.labels) and "Best tower floor" in " ".join(a.labels),"actual trophy summary")
 if not await click(["facility","yard"]):return
 check(a.guild_page=="yard" and a.ready_hero()==7,"training yard preserves selection")
 await frame()
 check("Training Yard" in a.labels and "Liora" in a.labels and "1,200 gold" in " ".join(a.labels),"training yard title, hero and cost")
 if not await click(["train",7]):return
 check(a.save_data.xp[7]==300 and a.save_data.gold==5800,"training UI XP and charge")
 if not await click(["reserve_pick",4]):return
 if not await click(["train",4]):return
 check(a.save_data.xp[4]==9000 and a.save_data.gold==5800,"capped reserve cannot be charged")
 if not await click(["facility","hall"]):return
 if not await click(["go","ledger"]):return
 if not await click(["ledger","expeditions"]):return
 if not await click(["reserve_pick",7]):return
 if not await click(["dispatch",7,0]):return
 if not await click(["go","ledger"]):return
 if not await click(["ledger","council"]):return
 await frame()
 check(not has(["reserve_pick",7]),"traveling reserve absent from council")
 if not await click(["facility","yard"]):return
 await frame()
 check(not has(["reserve_pick",7]) and not has(["train",7]),"traveling reserve absent from training yard")
 fresh(7)
 a.save_data.owned=[0,1]
 a.enter("ledger")
 if not await click(["ledger","council"]):return
 await frame()
 check(a.ready_hero()==-1 and "reserve" in " ".join(a.labels),"hall empty-state guidance")
 if not await click(["facility","yard"]):return
 await frame()
 check(not a.buttons.any(func(b):return b[1][0]=="train"),"no training available without reserve")

func mill():
 fresh(0)
 a.setup_world()
 check(not a.save_data.mill and a.save_data.last_bread=="","mill closed initially")
 var old_name=a.world_name("home0")
 var first_nell=a.resident_line(0,0,"")
 var first_mara=a.resident_line(8,0,"")
 check("axle" in first_nell and "mill" in first_mara,"initial mill dialogue")
 await dialogue(0,1)
 await dialogue(8,0)
 a.enter("village")
 var key=InputEventKey.new()
 key.keycode=KEY_G
 key.pressed=true
 a._input(key)
 check(a.screen=="ledger","G opens ledger in village")
 if not await click(["ledger","mill"]):return
 reject(["repair"],"gold alone does not repair the mill")
 reject(["bread"],"no bread before repairs")
 a.selected_q=2
 if not await click(["north_road"]):return
 check(a.screen=="quests" and a.selected_q==0,"mill links to The North Road")
 a.save_data.gold=0
 a.auto_attack=true
 if not await click(["start",0]):return
 for step in 1200:
  if a.result!="":break
  a._process(.05)
 if not check(a.result=="Victory" and (a.save_data.quests&1)!=0 and a.save_data.gold==6400,"quest supplies repair funds"):return
 check("4,800" in a.resident_line(0,2,""),"Nell requests repairs after contract")
 a.enter("ledger")
 if not await click(["ledger","mill"]):return
 a.save_data.gold=4799
 a.persist()
 reject(["repair"],"insufficient repair funds")
 a.save_data.gold=6400
 var before=snapshot()
 if not await click(["repair"]):return
 before[0]-=4800
 check(a.save_data.mill and snapshot()==before,"repair charges 4,800 exactly once")
 reject(["repair"],"no second payment")
 resume("mill repaired")
 check(a.world_name("home0")!=old_name and "Mill" in a.world_name("home0"),"map reflects new mill name")
 check(a.resident_line(0,0,"")!=first_nell and "bread" in a.resident_line(0,2,""),"Nell acknowledges repairs")
 check(a.resident_line(8,0,"")!=first_mara and "Nell" in a.resident_line(8,0,""),"Mara acknowledges new flour")
 await dialogue(0,1)
 await dialogue(8,0)
 a.enter("map")
 a.town_tap(a.MAP_OFFSET+Vector2(603,885)*a.MAP_FACTOR,true)
 check(a.stop_name=="mill","restored bakehouse map target")
 for step in 500:
  if a.screen!="village":break
  a.travel(.05)
 if not check(a.screen=="mill" and a.mill_origin=="village","walking from map reaches bakehouse"):return
 before=snapshot()
 if not await click(["bread"]):return
 for id in a.save_data.party:before[2][id]+=75
 check(snapshot()==before and a.save_data.last_bread==a.save_data.day,"bread gives 75 XP to deployed heroes only")
 reject(["bread"],"no double bread today")
 resume("daily bread")
 a.save_data.party=[3,2]
 a.persist()
 reject(["bread"],"switching party cannot claim twice")
 a.save_data.last_bread="2001-01-01"
 a.save_data.day="2001-01-01"
 a.reset_day()
 before=snapshot()
 if not await click(["bread"]):return
 for id in [2,3]:before[2][id]+=75
 check(snapshot()==before,"new day gives bread to current team")
 resume("next day bread")
 reject(["bread"],"once per day after reload")
 if not await click(["go","village"]):return
 check(a.screen=="village","bakehouse exits to village")

func run():
 var work=OS.get_environment("GUILDFALL_QA_DIR")
 if work.is_empty():work=OS.get_user_data_dir()
 var dir=work.path_join("expeditions-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(dir)!=OK:
  quit(2)
  return
 a=Trial.new()
 a.folder=dir
 a.now=int(Time.get_unix_time_from_system()/86400)*86400+43200
 root.add_child(a)
 a.set_process(false)
 if check(a.save_data.get("expedition",null) is Dictionary,"expeditions initialized"):
  restrictions()
  routes()
  training()
  rollover()
  migration()
  await controls()
  await mill()
  await council()
 a.queue_free()
 await process_frame
 print("EXPEDITIONS checks=",checks," failures=",errors)
 quit(1 if errors else 0)

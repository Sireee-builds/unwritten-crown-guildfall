extends SceneTree

# Exercise real taps and the production Journey/restore code without opening
# any of the player's settings, autosaves or checkpoints.
class Trial:
 extends "res://main.gd"
 var folder=""
 func slots_path():
  return folder.path_join("slots.cfg")
 func journey_path(n):
  return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n):
  return folder.path_join("snapshot-%d.json"%n)
 func save_path():
  return folder.path_join("lab.json") if qa else journey_path(journey)
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="village"

var a
var checks=0
var errors=0
const ALL=[0,1,2,3,4,5,6,7]
const PLANS=[[6,2,7,0],[4,1,5],[3,0]]
const TACTICS=[0,1,2,1,2,0,2,1]

func _initialize():
 run.call_deferred()
func expect(ok,msg):
 checks+=1
 if not ok:
  print("FAIL ",msg)
  errors+=1
 return ok
func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 var seen=[]
 for button in a.buttons:
  var box=button[0]
  expect(Rect2(0,0,1600,900).encloses(box) and box.size.y>=40,"control size "+str(button[1]))
  for other in seen:
   if other[0].intersects(box):expect(false,"overlap "+str(button[1])+" / "+str(other[1]))
  seen.append(button)
func has(action):
 return a.buttons.any(func(b):return b[1]==action)
func click(action):
 await frame()
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 return expect(false,"missing "+str(action)+" on "+a.screen)
func esc():
 var key=InputEventKey.new()
 key.keycode=KEY_ESCAPE
 key.pressed=true
 a._input(key)
func fixture(data):
 var f=FileAccess.open(a.save_path(),FileAccess.WRITE)
 f.store_string(JSON.stringify(data))
 f.close()
 a.profile(false)
func disk():
 return FileAccess.get_file_as_string(a.save_path())
func roundtrip(note):
 var expected=JSON.stringify(a.save_data)
 expect(disk()==expected,note+" persisted immediately")
 a.profile(false)
 expect(JSON.stringify(a.save_data)==expected,note+" reloaded")
func defaults():
 expect(a.save_data.tactics==[0,0,0,0,0,0,0,0],"all heroes default to Adaptive")
 expect(a.save_data.presets==[[],[],[]],"three empty plans")
func migration():
 defaults()
 fixture({"party":[2,0],"slots":2,"gold":532,"owned":[0,2],"quests":1})
 defaults()
 expect(a.save_data.begun and a.save_data.party==[2,0] and a.save_data.gold==532 and a.save_data.quests==1,"legacy progress preserved")
 for bad in [null,42,true,"bad",{"one":1}]:
  fixture({"tactics":bad,"presets":bad})
  defaults()
 fixture({"tactics":[2,1],"presets":[[0]]})
 expect(a.save_data.tactics==[2,1,0,0,0,0,0,0] and a.save_data.presets==[[0],[],[]],"partial orders padded")
 for bad in [null,0,"bad",{},[4,4],[0,1,2,3,4],[1,-1],[0,8],[2,1.2],[false,3],[null,5],[1,"2"],[3,[2]]]:
  fixture({"tactics":[2,1,"1",false,null,{},-7,99,1],"presets":[[3,2],bad,[0],[7,5]]})
  expect(a.save_data.presets==[[3,2],[],[0]],"discard only malformed row "+str(bad))
  expect(a.save_data.tactics.size()==8 and a.save_data.tactics.slice(0,6)==[2,1,0,0,0,0],"ignore invalid settings")
  expect(a.save_data.tactics.all(func(v):return v is int and v in [0,1,2]),"rules stay valid")
  expect(a.save_data.party==[0] and a.save_data.owned==[0],"invalid presets cannot recruit heroes")
 a.persist()
 roundtrip("normalized presets")

func tactics():
 fixture({"begun":true,"owned":[0,4],"party":[4],"gold":4330})
 a.enter("roster")
 if not await click(["orders","tactics"]):return
 expect(a.screen=="orders" and a.orders_tab=="tactics","roster opens tactics")
 await frame()
 for id in ALL:
  for rule in 3:expect(has(["rule",id,rule])==(id in [0,4]),"owned rule controls")
 var before=JSON.stringify(a.save_data)
 for invalid in [[7,2],[0,-1],[4,3],[0,42]]:a.execute(["rule",invalid[0],invalid[1]])
 expect(before==JSON.stringify(a.save_data),"unrecruited and invalid tactics rejected")
 if not await click(["rule",0,2]):return
 expect(a.tactic_for(0)==2 and a.save_data.party==[4],"reserve tactics independent")
 esc()
 expect(a.screen=="roster","Esc returns to roster")
 a.save_data.owned=ALL.duplicate()
 a.save_data.slots=4
 if not await click(["orders","tactics"]):return
 for id in ALL:
  for delta in [1,2,0]:
   var rule=(TACTICS[id]+delta)%3
   var expected=a.save_data.tactics.duplicate()
   expected[id]=rule
   if not await click(["rule",id,rule]):return
   expect(a.save_data.tactics==expected and a.tactic_for(id)==rule,"individual rule "+str([id,rule]))
   expect(disk()==JSON.stringify(a.save_data),"rule saved "+str([id,rule]))
 expect(a.save_data.tactics==TACTICS and a.save_data.party==[4],"all tactics assigned independently")
 roundtrip("hero orders")
 if not await click(["orders","presets"]):return
 expect(a.orders_tab=="presets","tactics to presets")
 if not await click(["go","roster"]):return
 expect(a.screen=="roster","roster back control")

func blocked(index,why):
 var before=JSON.stringify(a.save_data)
 var previous=disk()
 a.toast=""
 if not await click(["use_plan",index]):return
 expect(a.toast!="" and a.plan_warning(a.save_data.presets[index])==a.toast,"explain "+why)
 expect(JSON.stringify(a.save_data)==before and disk()==previous,"no partial deployment for "+why)

func presets():
 if not await click(["orders","presets"]):return
 expect(a.screen=="orders" and a.orders_tab=="presets","roster opens presets")
 await blocked(0,"empty preset")
 for i in 3:
  a.save_data.party=PLANS[i].duplicate()
  if not await click(["save_plan",i]):return
  expect(a.save_data.presets[i]==PLANS[i],"saved in deployment order "+str(i))
  a.lead(1)
  expect(a.save_data.presets[i]==PLANS[i],"new leader does not rewrite preset")
 roundtrip("all formations")
 expect(a.save_data.presets==PLANS,"all independent preset rows")
 for i in 3:
  if not await click(["use_plan",i]):return
  expect(a.save_data.party==PLANS[i],"deploy all slots in saved order")
  roundtrip("deployed "+a.FORMATIONS[i])
  a.combat(0)
  expect(a.team.size()==PLANS[i].size() and a.team[a.active].id==PLANS[i][0],"first hero leads combat")
  for j in a.team.size():
   var hero=PLANS[i][j]
   expect(a.team[j].id==hero and a.team[j].stance==TACTICS[hero],"deployed tactics and order in battle")
  a.enter("orders")
  a.lead(1)
  expect(a.save_data.presets==PLANS,"deployed copy is independent")
 var s=a.save_data
 s.party=[4]
 for unlocked in [1,2,3]:
  s.slots=unlocked
  await blocked(0,"locked party slots")
 s.slots=4
 s.owned.erase(7)
 await blocked(0,"unrecruited Liora")
 expect("Liora" in a.toast,"missing hero named")
 s.owned.append(7)
 s.expedition={"hero":2}
 await blocked(0,"Kestrel on expedition")
 expect("Kestrel" in a.toast,"away hero named")
 a.selected=2
 for op in ["deploy","swap"]:
  a.execute([op])
  expect(s.party==[4],"cannot bypass expedition restriction with "+op)
 s.expedition={}
 if not await click(["use_plan",0]):return
 expect(s.party==PLANS[0] and s.slots==4 and s.gold==4330,"available team deploys without new charges")
 s.party=[1]
 if not await click(["save_plan",2]):return
 expect(s.presets==[PLANS[0],PLANS[1],[1]],"only one preset replaced")
 if not await click(["use_plan",0]):return
 roundtrip("replaced formation")

func isolation():
 a.save_checkpoint()
 var initial=disk()
 a.profile(true)
 defaults()
 a.execute(["orders","tactics"])
 a.execute(["rule",0,2])
 a.execute(["save_plan",0])
 a.profile(false)
 expect(disk()==initial and a.save_data.tactics==TACTICS,"QA settings independent")
 a.choose_journey(2)
 defaults()
 a.save_data.begun=true
 a.persist()
 a.view_journey(1)
 a.load_journey(true)
 expect(a.journey==3 and a.save_data.party==PLANS[0],"restored into new Journey")
 expect(a.save_data.tactics==TACTICS and a.save_data.presets==[PLANS[0],PLANS[1],[1]],"checkpoint restores tactics and deployment order")
 expect(FileAccess.get_file_as_string(a.journey_path(1))==initial,"source autosave unchanged")

func run():
 var work=OS.get_environment("GUILDFALL_QA_DIR")
 if work.is_empty():work=OS.get_user_data_dir()
 var folder=work.path_join("orders-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(2)
  return
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 migration()
 await tactics()
 if errors==0:await presets()
 if errors==0:isolation()
 a.queue_free()
 await process_frame
 print("ORDERS checks=",checks," failures=",errors)
 quit(1 if errors else 0)

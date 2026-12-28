extends SceneTree

class Trial:
 extends "res://main.gd"
 var scratch=""
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)
 func save_path():
  return "user://qa-no-files-are-written/solo-starter-probe.json" if scratch.is_empty() else scratch
 func persist():
  if not scratch.is_empty():super.persist()

var a
var checks=0
var fails=0
func expect(cond,msg):
 checks+=1
 if not cond:
  print("FAIL ",msg)
  fails+=1

func _initialize():
 run.call_deferred()

func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 a.profile(true)
 expect(not a.set_starter(2) and a.save_data.party==[0,1,2,7] and a.save_data.slots==4,"QA guard")
 a.profile(false)
 expect(not a.set_starter(-1) and not a.set_starter(8) and a.save_data.party==[0],"reject out of range")
 var path=OS.get_environment("GUILDFALL_QA_DIR").path_join("starter-%d.json"%Time.get_ticks_usec()) if not OS.get_environment("GUILDFALL_QA_DIR").is_empty() else ""
 for id in 8:
  a.scratch=""
  a.profile(false)
  expect(a.set_starter(id),"accept "+str(id))
  expect(a.save_data.party==[id] and a.save_data.owned==[id] and a.save_data.slots==1 and a.save_data.gold==0 and a.save_data.starter==id,"setup "+str(id))
  a.save_data.begun=true
  expect(not a.set_starter((id+1)%8),"preserve started journey")
  a.enter("roster")
  a.execute(["select",id])
  a.execute(["recruit"])
  expect(a.save_data.gold==0 and a.save_data.owned==[id],"avoid rebuy")
  var other=1 if id==0 else 0
  var cost=2400 if id==0 else 1800
  a.execute(["select",other])
  a.save_data.gold=cost-1
  a.execute(["recruit"])
  expect(a.save_data.gold==cost-1 and a.save_data.owned==[id],"insufficient funds")
  a.save_data.gold=6400
  a.execute(["recruit"])
  expect(a.save_data.gold==6400-cost and a.save_data.owned==[id,other] and a.save_data.party==[id],"first recruit reserve")
  a.execute(["unlock"])
  a.execute(["deploy"])
  a.execute(["lead",1])
  expect(a.save_data.party==[other,id] and a.save_data.starter==id and a.save_data.slots==2,"purchased second slot")
  if not path.is_empty():
   a.scratch=path
   a.persist()
   a.profile(false)
   expect(a.save_data.starter==id and a.save_data.starter is int and a.save_data.party==[other,id] and a.save_data.slots==2,"reload with alternate leader")
 if not path.is_empty():
  a.save_data.erase("starter")
  a.persist()
  a.profile(false)
  expect(a.save_data.starter==0 and a.save_data.party==[0,7],"legacy save")
  a.scratch=""
 print("Roster, recruitment and load checks=",checks," failures=",fails)
 for mode in [0,7]:
  for id in 8:
   var wins=0
   var timeout=0
   var max_t=0.0
   var lowest_hp=100.0
   for i in 24:
    seed(54219+7919*i)
    a.profile(false)
    a.set_starter(id)
    a.save_data.begun=true
    a.auto_attack=true
    a.selected_q=0
    a.enter("quests" if mode==0 else "campaign")
    a.combat(mode,1)
    var dt=[1.0/60.0,1.0/30.0,.05][i%3]
    for frame in range(int(100.0/dt)):
     if not a.result.is_empty():break
     a.age+=dt
     a.update_combat(dt)
    if a.result=="Victory":
     wins+=1
     expect(a.save_data.gold==6400 and a.save_data.xp[id]==(350 if mode==0 else 720),"clear payout")
    elif a.result=="":timeout+=1
    max_t=maxf(max_t,a.playtime)
    lowest_hp=minf(lowest_hp,a.team[0].hp*100/a.team[0].maxhp)
   expect(wins==24 and timeout==0,"Starter can clear first battle with Auto")
   print("Mode ",mode," ",a.NAMES[id],": ",wins,"/24 won, ",timeout," stalled, max time ",snapped(max_t,.01),"s, lowest end HP ",snapped(lowest_hp,.1),"%")
 print("Final checks=",checks," failures=",fails)
 a.queue_free()
 await process_frame
 quit(1 if fails else 0)

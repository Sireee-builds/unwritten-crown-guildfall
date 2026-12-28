extends SceneTree
class Trial:
 extends "res://main.gd"
 var directory=""
 var strings=[]
 func save_path():return directory.path_join("quest-trial.json")
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
 func txt(s,x,y,fs=22,color=LIGHT,alignment=0,fancy=false):
  strings.append(str(s))
  super.txt(s,x,y,fs,color,alignment,fancy)

var a
var checks=0
var failed=0
var fights=0
func _initialize():run.call_deferred()
func verify(ok,message):
 checks+=1
 if not ok:
  print("FAIL ",message)
  failed+=1

func paint():
 a.strings.clear()
 a.queue_redraw()
 await process_frame
 await process_frame

func click(action):
 await paint()
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return
 verify(false,"Missing button "+str(action))

func run():
 var dir=OS.get_environment("GUILDFALL_QA_DIR")
 if dir=="":dir=OS.get_user_data_dir()
 dir=dir.path_join("contracts-%d"%Time.get_ticks_usec())
 if DirAccess.make_dir_recursive_absolute(dir)!=OK:
  quit(2)
  return
 a=Trial.new()
 a.directory=dir
 root.add_child(a)
 a.set_process(false)
 seed(5591)
 a.save_data.begun=true
 a.save_data.party=[0,1,2,7]
 a.save_data.owned=[0,1,2,4,7]
 a.save_data.slots=4
 a.save_data.xp.fill(5400)
 a.auto_attack=true
 var bosses=["mountain_wolf","troll_chief","fallen_champion"]
 var xp=[350,550,750]
 var gold=[[6400,2800,4100],[650,1050,1475]]
 a.enter("quests")
 a.execute(["start",0])
 a.finish(false)
 verify(a.save_data.quests==0 and a.save_data.gold==0 and a.save_data.backpack.is_empty(),"defeat paid a bounty")
 for pass_id in 2:
  for i in 3:
   var label=a.QUESTS[i]
   a.enter("quests")
   await click(["choose",i])
   await paint()
   verify(a.selected_q==i and label in a.strings and a.CONTRACTS[i].goal in a.strings,"board selection "+label)
   var payout=gold[pass_id][i]
   var text=("First clear" if pass_id==0 else "Replay")+"   •   %d gold"%payout
   verify(text in a.strings and "%d XP per hero"%xp[i] in a.strings,"board payout "+label)
   a.enter("guild")
   await paint()
   verify(label in a.strings and str(payout) in a.strings and ("%d XP"%xp[i]) in a.strings,"desk payout "+label)
   var old=a.save_data.duplicate(true)
   var source="guild" if pass_id else "quests"
   a.enter(source)
   await click(["start",0])
   verify(a.screen=="fight" and a.mission_title==label and a.returning==source,"wrong encounter or source")
   verify(a.win_gold==payout and a.win_xp==xp[i] and a.waves==2,"battle reward mismatch")
   var seen=0
   for tick in 2700:
    if a.result!="":break
    if seen!=a.wave:
     seen=a.wave
     var enemies=a.foes.map(func(foe):return foe.kind)
     verify(enemies==a.CONTRACTS[i].waves[seen-1],"incorrect wave")
     if seen==2:verify(a.foes.back().kind==bosses[i] and a.foes.back().boss,"boss mismatch")
    a.update_combat(1.0/30)
   fights+=1
   verify(a.result=="Victory" and seen==2,"victory "+label)
   verify(a.save_data.gold==old.gold+payout and a.save_data.quests==(old.quests | (1<<i)),"payout or flags")
   verify(a.save_data.backpack.size()==old.backpack.size()+1 and a.save_data.campaign==0 and a.save_data.runs==old.runs,"gear, campaign or daily attempt side effect")
   for id in 8:
    verify(a.save_data.xp[id]==old.xp[id]+(xp[i] if id in old.party else 0),"incorrect XP "+label)
   var settled=a.save_data.duplicate(true)
   a.finish(true)
   verify(settled==a.save_data,"double reward")
   a.profile(false)
   verify(a.save_data.quests==settled.quests and a.save_data.xp==settled.xp and a.save_data.gold==settled.gold,"save alignment "+label)
 a.enter("guild")
 await paint()
 verify("Replay missions" in a.strings,"mission count after all contracts")
 verify("Three contracts" in a.resident_line(12,2,""),"warden follow-up")
 a.enter("campaign")
 for i in 8:
  await click(["chapter",i])
  await paint()
  verify(a.campaign_objective(i) in a.strings and a.CHAPTERS[i].name in a.strings,"chapter briefing "+str(i+1))
  verify(a.strings.any(func(t):return t.begins_with("Chapter ") and ("Lv. "+str(a.CHAPTERS[i].level)) in t),"recommended level")
 a.queue_free()
 await process_frame
 print("CONTRACTS fights=",fights," checks=",checks," failures=",failed)
 quit(1 if failed else 0)

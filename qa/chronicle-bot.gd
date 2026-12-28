extends SceneTree

# Exercise the campaign encounter layer directly. No preferences or real saves.
class Trial:
 extends "res://chronicle.gd"
 var last_save={}
 func persist():last_save=save_data.duplicate(true)
 func save_path():return "user://guildfall-tests/unused-chronicle.json"
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)
 func _draw():
  buttons.clear()
  if screen=="chronicle":chronicle_screen()
  if screen=="fight":battlefield()
 func execute(action):
  if action[0]=="chronicle":chronicle_action(action)
  else:super.execute(action)

var a
var checks=0
var failures=0
var views=0
func _initialize():run.call_deferred()
func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",why)
 return ok

func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 views+=1
 check(not a.buttons.is_empty(),"no controls on "+a.screen)
 for i in a.buttons.size():
  var b=a.buttons[i]
  var r=b[0]
  check(Rect2(0,0,1600,900).encloses(r) and r.size.y>=40,"invalid "+str(b[1]))
  for k in i:
   check(not r.intersects(a.buttons[k][0]),"overlap "+str(b[1])+" "+str(a.buttons[k][1]))
func click(op,n=-1):
 var action=["chronicle",op]
 if n>=0:action.append(n)
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 return check(false,"button missing "+str(action))
func strong():
 a.profile(true)
 a.save_data.xp.fill(60*600)
 for k in ["weapon","armor","talent"]:a.save_data[k].fill(15)
 a.auto_attack=true
 a.enter("campaign")

func tick():
 a.age+=.05
 a.update_combat(.05)

func play():
 for t in 3600:
  if a.result!="":break
  tick()
 print(a.mission_title," ",a.result," after ",snappedf(a.playtime,.05)," s")
 return check(a.result=="Victory","winning party could not finish "+a.mission_title)

func road():
 a.chronicle_action(["chronicle","ending"])
 check(a.screen!="chronicle","locked epilogues")
 a.chronicle_action(["chronicle","bell"])
 check(a.screen!="chronicle","locked bell")
 a.combat(a.BELL_MODE)
 check(a.screen!="fight","direct challenge cannot bypass gate")
 strong()
 a.save_data.starter=7
 for rank in range(1,9):
  a.enter("campaign")
  a.combat(7,rank)
  if not check(a.screen=="fight","launch "+str(rank)):return
  check(not a.campaign_objective(rank-1).is_empty(),"missing objective")
  await frame()
  a.paused=true
  var prev=[a.task_hp,a.task_at,a.task_charge,a.playtime]
  tick()
  check(prev==[a.task_hp,a.task_at,a.task_charge,a.playtime],"paused mission advanced")
  a.paused=false
  var start=a.task_at
  if not play():return
  check(a.save_data.campaign==rank and a._mission_done(),"progress without mission")
  if rank in [2,5,6]:check(a.task_charge==1.0,"incomplete channel "+str(rank))
  if rank==3:check(a.task_caches.is_empty(),"ore left behind")
  if rank==7:check(a.task_at.x>=a.WAGON_END and a.task_at.x>start.x+900,"wagon did not finish crossing")
  if rank in [4,7,8]:check(a.task_hp>0,"defense broken")
 await frame()
 if not click("ending"):return
 check(a.screen=="chronicle" and a.chronicle_id==7,"personal ending opens on starter")
 var titles=[]
 for id in 8:
  await frame()
  click("read",id)
  check(a.chronicle_id==id and a.EPILOGUES[id][0] not in titles,"unique ending "+str(id))
  titles.append(a.EPILOGUES[id][0])
 await frame()
 click("back")
 check(a.screen=="campaign","epilogue exits to campaign")

func loss_conditions():
 # Let a single uninterrupted raider attack a neglected civilian group.
 # Keep the observer invulnerable to isolate the non-party failure condition.
 for rank in [2,4,7,8]:
  strong()
  a.save_data.campaign=8
  a.save_data.party=[0]
  a.auto_attack=false
  var snapshot=a.save_data.duplicate(true)
  a.combat(7,rank)
  a.team[0].inv=999
  a.team[0].p=Vector2(1300,314)
  for i in 1500:
   if a.result!="":break
   tick()
  check(a.result=="Defeat" and a.task_hp==0 and a.team[0].hp>0,"unprotected target falls in chapter "+str(rank))
  check(a.save_data==snapshot,"failed mission paid or changed progression")
 # Manual mode must permit completing the objective after enemies fall.
 strong()
 a.save_data.campaign=8
 a.auto_attack=false
 a.save_data.party=[0]
 a.combat(7,2)
 a.wave=a.waves
 for foe in a.foes:foe.hp=0
 for i in 29:tick()
 check(a.result=="" and a.task_charge==0,"rescues require reaching the scout")
 a.battle_tap(a.task_at)
 for i in 70:tick()
 check(a.result=="Victory" and a.task_charge==1.0,"manual rescue after wave clears")

func interrupt_and_summon():
 # Let the Keeper close the distance to a single manually controlled Torren.
 # Hold the defender invulnerable long enough to observe the guard cap.
 strong()
 a.save_data.campaign=6
 a.save_data.party=[4]
 a.save_data.owned=[4]
 a.auto_attack=false
 a.combat(a.BELL_MODE)
 a.team[0].inv=999
 for i in 96:
  if a.bell_impact>0:break
  tick()
 check(a.bell_impact>0 and not a.bell_marks.is_empty(),"bell attack marks active party")
 await frame()
 var time_left=a.bell_impact
 a.paused=true
 tick()
 check(a.bell_impact==time_left,"bell attack frozen while paused")
 a.paused=false
 a.skill(a.team[0],0)
 check(a.bell_keeper.freeze>0,"Shield Bash stuns the Keeper")
 tick()
 check(a.bell_interrupts==1 and a.bell_impact==0 and a.bell_marks.is_empty(),"stun interrupts a winding bell")
 check(a.bell_rings==0 and a.foes.size()==1,"a stopped toll cannot summon a guard")
 for toll in range(1,4):
  for i in 175:
   if a.bell_rings==toll:break
   tick()
  check(a.bell_rings==toll and a.foes.size()==1+mini(2,toll),"guard limit after toll "+str(toll))
  for f in a.foes.slice(1):
   check(f.kind=="undead_knight" and f.hp>0 and a.beasts.has(f.kind),"a living guard joins the battle")
 await frame()
 if a.foes.size()!=3:return
 a.hurt(a.foes[1],a.foes[1].maxhp*2)
 for i in 175:
  if a.bell_rings==4:break
  tick()
 check(a.bell_rings==4 and a.foes.size()==3 and a.foes.all(func(f):return f.hp>0),"a later toll replaces a slain guard")
 a.hurt(a.bell_keeper,a.bell_keeper.maxhp*2)
 for i in 175:tick()
 check(a.bell_rings==4 and a.bell_impact==0 and a.result=="","kill the remaining guards after the Keeper falls")
 await frame()

func keeper():
 strong()
 a.save_data.campaign=6
 a.chronicle_action(["chronicle","bell"])
 await frame()
 if not click("challenge"):return
 check(a.mode==a.BELL_MODE and a.returning=="chronicle","optional encounter mode")
 await frame()
 var before=a.save_data.duplicate(true)
 a.team[0].hp=0
 for member in a.team:member.hp=0
 tick()
 check(a.result=="Defeat" and before==a.save_data,"no trophy on defeat")
 a.enter("chronicle")
 await frame()
 click("challenge")
 check(a.bell_rings==0 and a.bell_interrupts==0 and a.foes.size()==1,"challenge starts without summons")
 if not play():return
 var s=a.save_data
 check(s.campaign==6 and s.tower==before.tower and s.paid==before.paid and s.runs==before.runs,"bell keeps campaign and limits intact")
 check(s.gold-before.gold==12000 and s.cores-before.cores==10 and s.xp[0]-before.xp[0]==2400,"single clear bounty")
 check(a.last_save.get("bell_trophy",false) and a.last_save.get("bell_gear_due",false),"saved trophy and gear choice")
 check(s.backpack==before.backpack,"no random drop on bell win")
 await frame()
 if not click("prize"):return
 await frame()
 click("owner",7)
 click("item",4)
 a.chronicle_action(["chronicle","owner",4])
 check(a.chronicle_id==7,"cannot choose an unrecruited hero")
 while s.backpack.size()<a.bag_capacity():s.backpack.append([0,0,1,3])
 var full=s.duplicate(true)
 await frame()
 click("claim")
 check(s==full and s.bell_gear_due and a.toast.to_lower().contains("full"),"blocked prize remains claimable")
 a.chronicle_back()
 await frame()
 click("prize")
 await frame()
 click("owner",7)
 click("item",4)
 s.backpack.pop_back()
 click("claim")
 check(not s.bell_gear_due and s.backpack.back()==[7,4,4,12],"legendary gear for selected hero")
 var paid=s.duplicate(true)
 a.chronicle_action(["chronicle","claim"])
 check(s==paid,"cannot claim twice")
 await frame()
 click("challenge")
 if not play():return
 check(s==paid,"replay pays no additional currency, gear or XP")
 a.enter("campaign")
 a.combat(0,1)
 check(a.mode==0 and a.bell_keeper.is_empty() and not a._protecting(),"normal combat resets mission state")

func run():
 seed(1267)
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 await road()
 loss_conditions()
 await interrupt_and_summon()
 await keeper()
 a.queue_free()
 await process_frame
 print("CHRONICLE checks=",checks," views=",views," failures=",failures)
 quit(1 if failures else 0)

extends SceneTree

# Observe the actual cinematic clock, hit callbacks and rendered poses.
# No Journey is opened and an unexpected autosave is a test failure.
class Trial:
 extends "res://main.gd"
 var writes=0
 var metrics=[]
 var drawn={}
 var problems=[]
 var contacts=0
 var farthest=0.0
 var fastest=0.0
 var ticks=0
 var flames=[]
 var rendered_fx={3:{},5:{}}
 var shadow_samples={}
 func persist():writes+=1
 func save_path():return "user://guildfall-tests/no-oath-movement-profile.json"
 func _ready():
  muted=true
  add_child(voice_bus)
  save_data={"starter":0,"player_name":"Test"}
  begin_intro()
  _begin_beat(3)
  for actor in oath_party:
   metrics.append({"distance":0.0,"walking":0.0,"gaps":0,"basic":0,"skills":{},"walking_now":false})
   drawn[actor.id]={}
 func _draw():
  if screen=="intro" and oath_beat in [3,5]:
   buttons.clear()
   intro_draw()
 func getres(path):
  if screen=="intro" and oath_beat in [3,5] and path.begins_with("art/guild/fx/"):
   rendered_fx[oath_beat][path]=true
   if path=="art/guild/fx/shadow_step.png":flames.append([oath_beat,oath_time])
  return super.getres(path)
 func oath_guildmate(id,p,dir,action,progress,scale_factor,tint=Color.WHITE,battle=false):
  if drawn.has(id):drawn[id][action]=true
  super.oath_guildmate(id,p,dir,action,progress,scale_factor,tint,battle)
 func oath_hit(j):
  var actor=oath_party[j]
  var report=metrics[j]
  if actor.move=="attack":report.basic+=1
  else:report.skills[actor.move]=true
  # Measure at impact, before damage, rather than sampling the closest pose
  # of each lunge. Ignore support skills that never strike the opponent.
  if j in [0,1] and actor.move in ["attack","shield_bash","poisoned_blades","shadow_step","thousand_cuts"]:
   var gap=actor.p.distance_to(CROWN_AT)
   contacts+=1
   farthest=maxf(farthest,gap)
   if gap>=190 and problems.size()<8:
    problems.append("%s %s hit from %.1f px at %.3f s"%[NAMES[actor.id],actor.move,gap,duel_t])
  super.oath_hit(j)
 func oath_step(delta):
  # intro_update can divide a single low-FPS frame into several substeps.
  var before=oath_party.map(func(actor):return actor.p)
  super.oath_step(delta)
  ticks+=1
  for j in oath_party.size():
   var actor=oath_party[j]
   var report=metrics[j]
   var distance=actor.p.distance_to(before[j])
   report.distance+=distance
   fastest=maxf(fastest,distance/delta)
   if not actor.p.is_finite() or not Rect2(50,205,1500,545).has_point(actor.p):
    if problems.size()<8:problems.append("Off stage "+NAMES[actor.id]+" "+str(actor.p))
   # Allow swift melee rushes. A snap from the crown back to a home mark
   # cannot masquerade as a walk or be hidden in the accumulated distance.
   if distance>delta*1050.0+1.0 and problems.size()<8:
    problems.append("%s jumped %.1f px in %.4f s at %.3f s (%s)"%[NAMES[actor.id],distance,delta,duel_t,actor.move])
   var walking=actor.hp>0 and actor.phase<=0 and actor.move=="" and actor.walk and distance>.001
   if walking:
    report.walking+=distance
    if not report.walking_now:report.gaps+=1
   report.walking_now=walking

var checks=0
var failures=0
var frames=0

func _initialize():run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  if failures<=24:print("FAIL ",why)

func press(a,code):
 var event=InputEventKey.new()
 event.pressed=true
 event.keycode=code
 a._input(event)

func snapshot(a):
 return [a.oath_beat,a.oath_time,a.duel_t,a.oath_party.duplicate(true),a.rally,a.casting,a.cast_time,a.crown_hp,a.ticks]

func paused(a,dt):
 var before=snapshot(a)
 press(a,KEY_SPACE)
 check(a.duel_freeze,"Space did not pause")
 press(a,KEY_2)
 for j in ceili(1.5/dt):a._process(dt)
 check(a.duel_freeze and snapshot(a)==before,"Position, pose, orders or effects advanced while paused")
 press(a,KEY_SPACE)
 check(not a.duel_freeze,"Space did not resume")

func needs_frame(a):
 # Sample the full strike, including the instant when the old stationary
 # violet fire was brightest. Nyra must still perform Shadow Step itself.
 var nyra=a.oath_party[1]
 if nyra.move=="shadow_step":
  var sample=floori((1-nyra.phase/nyra.dur)*8)
  if not a.shadow_samples.has(sample):
   a.shadow_samples[sample]=true
   return true
 for unit in a.oath_party:
  var pose=unit.move
  if pose=="":pose="walk" if unit.walk else "stand"
  if pose==a.KIT[unit.id][3]:pose="ultimate"
  if not a.drawn[unit.id].has(pose):return true
 return false

func check_effects(a):
 check(a.shadow_samples.size()>=7 and a.drawn[a.ORDER[1]].has("shadow_step"),"Shadow Step must still animate")
 check(not a.rendered_fx[3].is_empty() and a.flames.is_empty(),"unexpected violet fire during duel "+str(a.flames.slice(0,3)))
 a._begin_beat(5)
 while a.oath_beat==5 and a.oath_time<3.2:
  a.queue_redraw()
  await process_frame
  await process_frame
  frames+=1
  a._process(.065)
 check(a.oath_beat==6 and not a.rendered_fx[5].is_empty(),"did not observe the complete defeat sequence")
 check(a.flames.is_empty(),"unexpected violet fire during defeat "+str(a.flames.slice(0,3)))

func play(label,intervals,render=false,orders=false):
 var a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 a.set_process_input(false)
 var initial=a.save_data.duplicate(true)
 var elapsed=0.0
 var next_pause=0
 var pause_points=[.22,11.75,41.3]
 var frame=0
 var next_order=1.0
 while a.oath_beat==3 and elapsed<61:
  var dt=intervals[frame%intervals.size()]
  if next_pause<pause_points.size() and elapsed>=pause_points[next_pause]:
   paused(a,dt)
   next_pause+=1
  if orders and a.duel_t>=next_order:
   for j in 4:
    var actor=a.oath_party[j]
    if actor.phase<=0 and actor.charge>=.99:press(a,KEY_1+j)
   next_order+=.25
  a._process(dt)
  elapsed+=dt
  frame+=1
  if render and a.oath_beat==3 and needs_frame(a) and frames<75:
   a.queue_redraw()
   await process_frame
   await process_frame
   frames+=1
 check(a.screen=="intro" and a.oath_beat==4,label+" must continue to the defeat dialogue")
 check(absf(a.duel_t-60.0)<.0001 and elapsed>=59.9999 and elapsed<=60.0001+intervals.max(),label+" wrong battle duration "+str([elapsed,a.duel_t]))
 check(a.writes==0 and a.save_data==initial,label+" touched a Journey")
 check(a.contacts>0 and a.farthest<190,label+" melee range "+str(a.farthest))
 check(a.problems.is_empty(),label+" "+str(a.problems))
 var totals=[]
 for j in 4:
  var report=a.metrics[j]
  var id=a.ORDER[j]
  var name=label+" "+a.NAMES[id]
  totals.append(roundi(report.walking))
  check(report.distance>600 and report.walking>600,name+" insufficient real walking "+str(report))
  check(report.gaps>=3,name+" should walk between multiple attacks")
  check(report.basic>=1 and report.skills.size()>=2,name+" missing basic attacks or skill rotation")
  if render:
   var poses=a.drawn[id]
   check(poses.has("walk") and poses.has("attack"),name+" missing rendered walk or attack "+str(poses))
   check(poses.keys().any(func(p):return p in a.KIT[id] or p=="ultimate"),name+" no rendered skill")
 print(label," duration=",snappedf(a.duel_t,.001)," walking px=",totals," contacts=",a.contacts," longest hit=",snappedf(a.farthest,.1)," peak speed=",roundi(a.fastest))
 if render:
  await check_effects(a)
  check(a.writes==0 and a.save_data==initial,"Defeat animation touched a Journey")
 a.queue_free()
 await process_frame

func run():
 for fps in [24,30,60,120]:
  await play(str(fps)+" fps",[1.0/fps],fps==60)
 await play("mixed + manual orders",[.016,.040,.013,.059,.022,.033],false,true)
 print("OATH MOVEMENT checks=",checks," rendered frames=",frames," failures=",failures)
 quit(int(failures>0))

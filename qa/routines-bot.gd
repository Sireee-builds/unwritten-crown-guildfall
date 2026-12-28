extends SceneTree

# Use the live collision map and party/expedition filtering without touching saves.
const Routines=preload("res://routines.gd")
const STEP=.1
const DOOR=Vector2(800,688)
class Trial:
 extends "res://main.gd"
 func persist():pass
 func _ready():
  add_child(voice_bus)
  muted=true
  save_data={"party":[0],"owned":[0],"expedition":{}}
  setup_world()
 func _draw():pass

var a
var errors=0
var checks=0
var speeds=[]
var narrow=[INF,INF,INF]
var details=["","",""]
var seen={}

func _initialize():run.call_deferred()

func check(condition,why):
 checks+=1
 if not condition:
  if errors<18:print("FAIL ",why)
  errors+=1

func validate(r):
 var indoors=r.hall_members(a)
 var outdoors=r.town_members(a)
 var members={}
 for group in [indoors,outdoors]:
  var inside=is_same(group,indoors)
  for actor in group:
   var id=actor.id
   check(not members.has(id) and id!=a.save_data.party[0] and not a.is_away(id),"Duplicate or unavailable guildmate "+str(id))
   check(actor.dir.is_normalized() and actor.moving is bool and not actor.activity.is_empty(),"Bad activity "+str(id))
   var p=actor.p
   if inside:
    check(p.is_finite() and p.x>=160 and p.x<=1350 and p.y>=530 and p.y<=688 and (p.x>=462 or p.y<=642),"Outside hall "+str(actor))
   else:
    check(a.can_stand(p),"Blocked town step "+str(actor))
   members[id]={"p":p,"hall":inside,"moving":actor.moving,"job":actor.activity}
   for neighbor in group:
    if neighbor.id>=actor.id:continue
    var dist=p.distance_to(neighbor.p)
    var room=1 if inside else 0
    if dist<narrow[room]:
     narrow[room]=dist
     details[room]=str([id,neighbor.id,p,neighbor.p,r.clock])
   if not inside:
    for resident in a.outdoor:
     var dist=p.distance_to(resident.p)
     if dist<narrow[2]:
      narrow[2]=dist
      details[2]=str([id,p,resident.p,r.clock])
 for id in 8:
  check(members.has(id)==(id!=a.save_data.party[0] and not a.is_away(id)),"Missing or extra guildmate "+str(id))
 return members

func cycle(leader):
 var r=Routines.new()
 a.save_data.party=[leader]
 a.save_data.owned=[leader]
 a.save_data.expedition={}
 var last=validate(r)
 check(not r.hall_members(a).is_empty() and not r.town_members(a).is_empty(),"Expected residents in both areas at launch")
 var initial=last.duplicate(true)
 var history={}
 for id in last:history[id]={"out":false,"in":false,"errands":{},"duties":{},"went":false,"returned":false}
 var guild=a.pair(a.town.sites.guild.door)
 var shop=a.pair(a.town.sites.shop.door)
 for step in roundi(Routines.CYCLE/STEP):
  r.update(a,STEP)
  a.tick_neighbors(STEP)
  var current=validate(r)
  for id in current:
   var old=last[id]
   var now=current[id]
   var events=history[id]
   if now.hall!=old.hall:
    var exit=DOOR if old.hall else shop
    var entry=DOOR if now.hall else guild
    check(old.p.distance_to(exit)<=12 and now.p.distance_to(entry)<=12,"Room change away from doors "+str([id,old.p,now.p]))
    if now.hall:events.returned=true
    else:events.went=true
   else:
    var speed=now.p.distance_to(old.p)/STEP
    check(speed<110.1,"Unnatural step "+str([id,old.p,now.p,speed]))
    if now.moving and old.moving and speed>1:speeds.append(speed)
    if not now.moving and not old.moving:
     check(speed<.01,"Moved at rest "+str(id))
     if now.hall:events.duties[now.job]=true
     else:events.errands[now.job]=true
    if now.moving and speed>40:
     if now.hall:events.in=true
     else:events.out=true
  last=current
 for id in last:
  var events=history[id]
  check(events.went and events.returned and events.out and events.in,"Incomplete commute "+str(id))
  check(events.duties.size()>=3 and events.errands.size()>=2,"No individual tasks "+str(id))
  check(last[id].hall==initial[id].hall and last[id].p.distance_to(initial[id].p)<.1,"Cycle discontinuity "+str(id))
  seen[id]=events.errands.keys()

func party_changes():
 var r=Routines.new()
 a.save_data.owned=[0,1,2,3,4,5,6,7]
 a.save_data.party=[0,1,2,3]
 for i in 24:
  var before=validate(r)
  var next=a.save_data.party[1]
  var old=a.save_data.party[0]
  a.lead(1)
  var after=validate(r)
  check(after.has(old) and not after.has(next),"Leader duplicated after switch")
  for id in before:
   if id!=next:check(after[id]==before[id],"Leader switch moved a bystander")
  var reserve=4+i%4
  a.save_data.expedition={"hero":reserve,"route":0,"ends":9999999999}
  var absent=validate(r)
  check(not absent.has(reserve) and absent.size()==6,"Expedition hero still present")
  r.update(a,3.79)
  absent=validate(r)
  a.save_data.expedition={}
  var returned=validate(r)
  check(returned.has(reserve) and returned.size()==7,"Returned hero missing")
  for id in absent:check(absent[id]==returned[id],"Expedition moved a bystander")

func integrated():
 # Room changes must keep one clock, including the first step into a room.
 var previous=validate(a.routines)
 for place in ["village","guild","shop","map","village"]:
  a.screen=place
  var time=a.routines.clock
  a._process(.05)
  check(is_equal_approx(a.routines.clock-time,.05),"Routine clock skipped, reset or ran twice in "+place)
  var current=validate(a.routines)
  for id in previous:
   check(previous[id].p.distance_to(current[id].p)<=5.51,"Room switch moved a bystander in "+place)
  previous=current

func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 cycle(0)
 cycle(7)
 check(seen.size()==8,"Some guildmates never made the rounds")
 for x in seen:
  for y in seen:
   if x<y:check(seen[x]!=seen[y],"Duplicate itinerary "+str([x,y]))
 speeds.sort()
 check(not speeds.is_empty() and speeds[floori(speeds.size()*.05)]>=84.9,"Walking speed too slow")
 for room in 3:
  print(["Town","Hall","Resident"][room]," minimum spacing ",snappedf(narrow[room],.1)," ",details[room])
  check(narrow[room]>=75,"Collision in area "+str(room))
 party_changes()
 integrated()
 a.queue_free()
 await process_frame
 print("ROUTINES checks=",checks," guildmates=",seen.size()," failures=",errors)
 quit(int(errors>0))

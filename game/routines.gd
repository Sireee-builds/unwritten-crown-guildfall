extends RefCounted

# One itinerary per guildmate. Outdoor paths are built with the same streets
# as the player, once. A schedule keeps running across changes of room, party
# leader and expedition status. Only the innermost door steps change rooms.
const CYCLE=96.0
const HALL_DOOR=Vector2(800,688)
const WEST=Vector2(1540,1200)
const EAST=Vector2(2040,1280)
const PHASES=[1,4,0,6,3,5,7,2]
const SPEEDS=[100,92,106,95,88,94,108,98]

# West stop, central stop, market stop. The three alternatives through the
# square pass north of the fountain, beside the pool or down the south road.
const ERRANDS=[
 [Vector2(1080,1240),"Checking the west road",Vector2(1800,970),"Reading patrol orders",Vector2(2310,1320),"Choosing a spear shaft"],
 [Vector2(1160,1280),"Speaking with the watch",Vector2(1860,1540),"Patrolling the south road",Vector2(2490,1300),"Inspecting the supply carts"],
 [Vector2(930,1200),"Scouting the approach",Vector2(1780,980),"Taking a scout contract",Vector2(2180,1110),"Ordering arrows"],
 [Vector2(1110,1180),"Checking deliveries",Vector2(1810,1230),"Filling glass vials",Vector2(2370,1350),"Buying herbs"],
 [Vector2(970,1160),"Guarding the crossroads",Vector2(1840,1470),"Watching the south road",Vector2(2180,1300),"Checking wagon wheels"],
 [Vector2(1400,1130),"Studying the guild seal",Vector2(1960,1060),"Checking the fountain wards",Vector2(2220,1090),"Collecting a focus stone"],
 [Vector2(1060,1290),"Watching the west gate",Vector2(1850,980),"Looking for a bounty",Vector2(2470,1340),"Choosing throwing knives"],
 [Vector2(1330,1240),"Meeting a messenger",Vector2(1760,1220),"Drawing clean water",Vector2(2250,1330),"Restocking bandages"]]

# Personal duties in the hall, from the guild desk to the weapon racks.
const DUTIES=[
 ["Briefing recruits","Checking patrols","Balancing a spear"],
 ["Training the guard","Reviewing orders","Sharpening a sword"],
 ["Reporting trail marks","Charting a route","Fletching arrows"],
 ["Sorting remedies","Checking supplies","Mixing a tonic"],
 ["Checking the roster","Planning the watch","Repairing a shield"],
 ["Teaching wardcraft","Reading dispatches","Binding a focus"],
 ["Passing on a tip","Studying bounties","Honing a dagger"],
 ["Treating recruits","Checking relief calls","Packing medical kits"]]

var clock=0.0
var routes=[]
var actors=[]

func _street(game,start,finish):
 var path=game.streets.get_point_path(game.cell_for(start),game.cell_for(finish))
 # Preserve turns around solid scenery. Include the exact doors, even when
 # their threshold lies a few pixels from the closest twenty-pixel cell.
 var result=[start]
 for j in range(1,path.size()-1):
  if path[j]-path[j-1]!=path[j+1]-path[j]:result.append(path[j])
 result.append(finish)
 return result

func _length(points):
 var total=0.0
 for j in range(1,points.size()):total+=points[j-1].distance_to(points[j])
 return total

func _walk(route,indoor,points,speed,task):
 for j in range(1,points.size()):
  var d=points[j]-points[j-1]
  if d.is_zero_approx():continue
  var t=route.back().end if not route.is_empty() else 0.0
  route.append({"start":t,"end":t+d.length()/speed,"hall":indoor,"p":points[j-1],"to":points[j],"dir":d.normalized(),"activity":task})

func _errand(route,indoor,approach,departure,deadline,speed,task,facing):
 var start=route.back().end if not route.is_empty() else 0.0
 var distance=_length(approach)+_length(departure)
 # Staggered stops, with enough time to reach each location on foot.
 speed=maxf(speed,distance/(deadline-start-.75))
 _walk(route,indoor,approach,speed,task)
 var at=approach.back()
 var t=route.back().end
 route.append({"start":t,"end":deadline-_length(departure)/speed,"hall":indoor,"p":at,"to":at,"dir":facing,"activity":task})
 _walk(route,indoor,departure,speed,task)

func _itinerary(game,id):
 var route=[]
 var speed=SPEEDS[id]
 var job=ERRANDS[id]
 var duties=DUTIES[id]
 var guild=game.pair(game.town.sites.guild.door)
 var shop=game.pair(game.town.sites.shop.door)
 _errand(route,false,_street(game,guild,job[0]),_street(game,job[0],WEST),12,speed,job[1],Vector2.LEFT)
 var approach=_street(game,WEST,job[2])
 if id in [1,4]:
  approach=_street(game,WEST,Vector2(1780,1220))
  approach.append_array(_street(game,Vector2(1780,1220),job[2]).slice(1))
 var facing=Vector2.DOWN if id in [1,4] else (Vector2.LEFT if id==5 else Vector2.UP)
 _errand(route,false,approach,_street(game,job[2],EAST),28,speed,job[3],facing)
 var shopping=_street(game,job[4],Vector2(2150,1080))
 if job[4].y>=1250:
  # Fen walks east-west along y=1180. Return to the smith via the lane
  # just west of his stall, even when he is at the end of his rounds.
  shopping=_street(game,job[4],Vector2(2150,1280))
  shopping.append_array(_street(game,Vector2(2150,1280),Vector2(2150,1080)).slice(1))
 shopping.append_array(_street(game,Vector2(2150,1080),shop).slice(1))
 _errand(route,false,_street(game,EAST,job[4]),shopping,42,speed,job[5],Vector2.UP if job[4].y<1150 else Vector2.DOWN)
 # The Armory and Guild Hall share a room. Approach the three desks from a
 # different lane than the one used to leave, keeping the door clear.
 var left=Vector2(189,609)
 var desk=Vector2(335+id*12,535)
 var board=Vector2(745+id*16,545)
 var smith=Vector2(1231+id*12,543)
 var bench=Vector2(493+id*17,671)
 var table=Vector2(1025+id*21,671)
 _errand(route,true,[HALL_DOOR,bench],[bench,Vector2(468,640),left],54,speed,"Preparing for duty",Vector2.LEFT)
 _errand(route,true,[left,desk],[desk,Vector2(616,552)],65,speed,duties[0],Vector2.UP)
 _errand(route,true,[Vector2(616,552),board],[board,Vector2(1050,554)],76,speed,duties[1],Vector2.UP)
 _errand(route,true,[Vector2(1050,554),smith],[smith,Vector2(1342,607)],86,speed,duties[2],Vector2.UP)
 _errand(route,true,[Vector2(1342,607),table],[table,HALL_DOOR],CYCLE,speed,"Packing for the road",Vector2.RIGHT)
 return route

func _sample(id):
 var t=fposmod(clock+12.0*PHASES[id]+3.5,CYCLE)
 for leg in routes[id]:
  if t>=leg.end:continue
  var actor=actors[id]
  actor.hall=leg.hall
  actor.p=leg.p.lerp(leg.to,clampf((t-leg.start)/(leg.end-leg.start),0.0,1.0))
  actor.dir=leg.dir
  actor.moving=leg.p!=leg.to
  actor.activity=leg.activity
  return

func update(game,dt):
 if routes.is_empty():
  game.setup_world()
  for id in ERRANDS.size():
   routes.append(_itinerary(game,id))
   actors.append({"id":id})
 clock=fposmod(clock+maxf(0.0,dt),CYCLE)
 for id in actors.size():_sample(id)

func _members(game,indoor):
 if routes.is_empty():update(game,0.0)
 var result=[]
 for actor in actors:
  if actor.hall!=indoor or actor.id==game.save_data.party[0] or game.is_away(actor.id):continue
  result.append({"id":actor.id,"p":actor.p,"dir":actor.dir,"moving":actor.moving,"activity":actor.activity})
 return result

func hall_members(game):
 return _members(game,true)

func town_members(game):
 return _members(game,false)

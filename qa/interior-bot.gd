extends SceneTree

# Real movement input and room rendering, with no disk-backed player profile.
class Trial:
 extends "res://main.gd"
 var actors=[]
 func save_path():return "user://guildfall-tests/no-interior-profile.json"
 func persist():pass
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(true)
 func _draw():
  actors.clear()
  super._draw()
 func hero(id,point,dir,act="stand",progress=-1.0,sc=1.0,tint=Color.WHITE):
  actors.append([id,point,act,progress])
  super.hero(id,point,dir,act,progress,sc,tint)

var a
var checks=0
var errors=0

func _initialize():run.call_deferred()

func check(ok,msg):
 checks+=1
 if not ok:
  errors+=1
  if errors<20:print("FAIL ",msg)
 return ok

func render():
 a.queue_redraw()
 await process_frame
 await process_frame

func drawn(id,point,walk=false):
 await render()
 var found=a.actors.filter(func(row):return row[0]==id and row[1].is_equal_approx(point))
 if not check(found.size()==1,a.screen+" should draw controlled actor once at "+str(point)):return
 check(found[0][2]==("walk" if walk else "stand"),a.screen+" activity")
 if walk:check(found[0][3]>=0 and found[0][3]<1,"walking sprite progress")

func input(code,pressed):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=pressed
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func press(code):
 input(code,true)
 input(code,false)

func ticks(n):
 for i in n:a._process(.05)

func hold(code,n):
 input(code,true)
 ticks(n)
 input(code,false)

func click(p):
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.position=p
 e.pressed=true
 a._input(e)

func use_button(action):
 await render()
 for b in a.buttons:
  if b[1]==action:
   click(b[0].get_center())
   return
 check(false,"missing "+str(action)+" on "+a.screen)

func town():
 a.enter("village")
 a.setup_world()
 a.pos=Vector2(1540,1200)
 var start=a.pos
 hold(KEY_D,4)
 check(a.pos.is_equal_approx(start+Vector2(49,0)),"town keys at 245 px/s")
 await drawn(a.save_data.party[0],a.pos-a.world_cam(),true)
 a.pos=start
 a.route_to(start+Vector2(220,0))
 ticks(4)
 check(a.pos.is_equal_approx(start+Vector2(49,0)),"town path at 245 px/s")
 hold(KEY_LEFT,4)
 check(a.pos.is_equal_approx(start) and a.walking_path.is_empty(),"manual movement cancels route")
 a.visit_stop("guild")
 for i in 450:
  if a.screen!="village":break
  ticks(1)
 check(a.screen=="guild","town path enters hall")

func hall_walk(point,expected):
 click(point)
 check(a.hall_goal.is_equal_approx(expected),"goal from event coordinates "+str(point))
 for i in 180:
  if a.hall_goal==Vector2.ZERO:break
  var p=a.hall_pos
  ticks(1)
  check(a.hall_pos.distance_to(p)<=8.751,"hall walk speed capped")
  check(a.hall_point(a.hall_pos)==a.hall_pos,"kept clear of desks and map table")
 ticks(1)
 check(a.hall_pos==expected and not a.hall_moving and a.hall_goal==Vector2.ZERO,"reached "+str(expected))

func hall():
 await drawn(0,a.hall_pos)
 var start=a.hall_pos
 click(Vector2(280,610))
 hold(KEY_RIGHT,4)
 check(a.hall_goal==Vector2.ZERO and a.hall_pos==start+Vector2(35,0),"keys override hall destination")
 await drawn(0,a.hall_pos,true)
 hold(KEY_UP,25)
 ticks(1)
 check(a.hall_pos.y==530 and not a.hall_moving,"counter blocks movement")
 press(KEY_2)
 check(a.save_data.party[0]==1,"hall leader switch")
 await drawn(1,a.hall_pos)
 press(KEY_E)
 check(a.screen=="quests","E at mission board")
 press(KEY_ESCAPE)
 check(a.screen=="guild" and a.hall_pos.y==530,"return from mission board")
 hall_walk(Vector2(556,688),Vector2(556,688))
 press(KEY_E)
 check(a.screen=="guild","no remote desk action")
 hall_walk(Vector2(100,706),Vector2(160,642))
 press(KEY_E)
 check(a.screen=="roster","E at recruitment")
 press(KEY_ESCAPE)
 hall_walk(Vector2(1320,675),Vector2(1320,675))
 press(KEY_E)
 check(a.screen=="shop" and a.forge_page==0 and a.selected==1,"E at Armory")
 await drawn(1,a.hall_pos)
 press(KEY_3)
 check(a.selected==2 and a.save_data.party[0]==2,"smith follows leader switch")
 press(KEY_E)
 check(a.forge_page==1,"E opens equipment without spending")
 var fixed=a.hall_pos
 hold(KEY_LEFT,5)
 press(KEY_1)
 check(a.hall_pos==fixed and a.selected==2,"details block room controls")
 await use_button(["select",0])
 await use_button(["forge","item",0])
 check(a.forge_page==0 and a.selected==0 and a.save_data.party[0]==2,"forge owner independent of lead")
 hold(KEY_A,5)
 await drawn(0,a.hall_pos,true)
 var cost=a.save_data.gold
 await use_button(["forge","buy"])
 check(a.save_data.gold==cost-420 and a.save_data.weapon[0]==1 and a.save_data.weapon[2]==0,"purchase made for selected owner")
 click(Vector2(300,570))
 ticks(1)
 press(KEY_I)
 fixed=a.hall_pos
 hold(KEY_A,5)
 check(a.screen=="pack" and a.hall_pos==fixed,"backpack modal")
 press(KEY_ESCAPE)
 ticks(5)
 check(a.screen=="shop" and a.selected==0 and a.hall_pos==fixed,"backpack closes without stale movement")
 hall_walk(Vector2(800,570),Vector2(800,570))
 press(KEY_E)
 check(a.screen=="quests","Armory mission board")
 a.enter("guild")
 await use_button(["go","shop"])
 await use_button(["forge","collection"])
 check(a.screen=="shop" and a.forge_page==2,"Armory shortcut to collection")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 check(a.screen=="guild","Armory returns to hall")
 press(KEY_G)
 check(a.screen=="ledger","guild ledger shortcut")
 press(KEY_ESCAPE)
 await use_button(["go","roster"])
 check(a.screen=="roster","recruit shortcut")
 press(KEY_ESCAPE)
 await use_button(["go","village"])
 check(a.screen=="village","hall exit")

func homes():
 for i in 8:
  a.open_home(i)
  check(a.screen=="home" and a.home_index==i,"house "+str(i))
  if i==1:check(a.HOME_NAMES[i]=="The Old Hearth","Old Hearth included")
  var start=a.home_pos
  hold(KEY_W,4)
  check(a.home_pos==start+Vector2(0,-35),"WASD for home "+str(i))
  await drawn(a.save_data.party[0],a.home_pos,true)
  click(Vector2(597,612))
  var step=a.home_pos
  ticks(4)
  check(absf(a.home_pos.distance_to(step)-35)<.01,"click speed in home "+str(i))
  ticks(40)
  check(a.home_pos==Vector2(597,612) and not a.home_moving,"ground target reached")
  press(KEY_2)
  await drawn(a.save_data.party[0],a.home_pos)
  if i%2==0:press(KEY_E)
  else:click(a.home_resident-Vector2(0,85))
  ticks(45)
  check(a.npc_id==i and a.home_pos.distance_to(a.home_resident)<195,"walk to talk")
  step=a.home_pos
  hold(KEY_A,3)
  click(Vector2(1005,580))
  ticks(2)
  check(a.home_pos==step and a.home_goal==Vector2.ZERO,"dialogue freezes walking")
  press(KEY_ESCAPE)
  # Cross behind a resident and approach the exit from the far side.
  a.home_pos=a.home_resident-Vector2(0,64)
  click(Vector2(800,834))
  for n in 100:
   if a.screen!="home":break
   ticks(1)
   check(a.home_pos.distance_to(a.home_resident)>=61.99,"walk around resident "+str(i))
  check(a.screen=="village","exit house "+str(i))

func estate():
 for rank in range(1,4):
  a.save_data.home_rank=rank
  a.enter("estate")
  await render()
  var start=a.estate_pos
  click(Vector2(640,510))
  ticks(4)
  check(absf(a.estate_pos.distance_to(start)-35)<.01 and a.estate_goal==Vector2(640,510),"estate event coordinates")
  await drawn(a.save_data.party[0],a.estate_pos,true)
  hold(KEY_DOWN,4)
  check(a.estate_goal==Vector2.ZERO and a.estate_dir==Vector2.DOWN,"estate keys override click")
  click(Vector2(1040,640))
  ticks(90)
  check(a.estate_pos==a.ESTATE_MAX and not a.estate_bags,"walk past storage along the lower rug")
  click(Vector2(480,322))
  ticks(90)
  check(a.estate_pos==a.ESTATE_MIN and not a.estate_walk,"estate clamped")
  press(KEY_2)
  await drawn(a.save_data.party[0],a.estate_pos)
  click(Vector2(900,538))
  ticks(1)
  await render()
  click(Vector2(1033,480))
  var stop=a.estate_pos
  hold(KEY_RIGHT,4)
  check(a.estate_bags and a.estate_pos==stop,"storage freezes movement")
  press(KEY_ESCAPE)
  ticks(2)
  check(a.estate_pos==stop and not a.estate_walk,"storage cancels walking")
  press(KEY_E)
  check(a.estate_bags,"E opens storage")
  press(KEY_ESCAPE)
  press(KEY_ESCAPE)
  check(a.screen=="village","leave estate "+str(rank))

func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 await town()
 await hall()
 await homes()
 await estate()
 a.queue_free()
 await process_frame
 print("INTERIORS checks=",checks," failures=",errors)
 quit(int(errors>0))

extends SceneTree
# Run menus and taps in the real Godot scene. No disk writes to any profile.
class Trial:
 extends "res://main.gd"
 func persist():
  pass
 func save_path():
  return "user://guildfall-tests/no-file.json"
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="title"
var a
var failures=0
var checked=0
var views=0
func verify(ok,desc):
 checked+=1
 if not ok:
  print("FAIL ",desc)
  failures+=1
func _initialize():
 run.call_deferred()
func check_frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 views+=1
 if a.screen=="intro" and a.oath_beat in [5,7]:
  verify(a.buttons.is_empty(),"Silent story beat must play through")
 else:verify(a.buttons.size()>0,"No controls on "+a.screen)
 var safe=Rect2(0,0,1600,900)
 for i in a.buttons.size():
  var r=a.buttons[i][0]
  var act=a.buttons[i][1]
  verify(safe.encloses(r),str(a.screen," control out of view ",act))
  verify(r.size.y>=40,str(a.screen," hit target too short ",act))
  for j in i:
   var other=a.buttons[j]
   var collision=r.intersection(other[0])
   verify(not collision.has_area(),str(a.screen," hitbox overlap ",act," ",other[1]," ",collision))
func click(action):
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return
 verify(false,str("Missing button ",action," in ",a.screen))
func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 await check_frame()
 click(["new_game"])
 await check_frame()
 click(["begin_journey"])
 for j in 10:
  a.intro_update(.8)
  await check_frame()
  verify(a.oath_beat==j,"Prologue cue order")
  a.intro_update(a.OATH_CUES[j][0])
 verify(a.screen=="village","Prologue failed to finish")
 await check_frame()
 for q in [true,false]:
  a.profile(q)
  for scene in ["village","roster","shop","profile","help","quests","dungeons","arena"]:
   a.enter(scene)
   await check_frame()
   if scene=="shop":
    click(["forge","collection"])
    # check_frame validates each button against the viewport and all
    # its neighbors, including the collection navigation controls.
    await check_frame()
    verify(a.forge_page==2,"Equipment Collection did not open")
    var cells=a.buttons.filter(func(b):return b[1].size()==4 and b[1][0]=="forge" and b[1][1]=="inspect")
    verify(cells.size()==40,"Expected 40 equipment cells in collection")
    for id in 8:
     var row=cells.filter(func(b):return b[1][2]==id)
     row.sort_custom(func(l,r):return l[0].position.x<r[0].position.x)
     verify(row.size()==5,"Expected 5 equipment cells for "+a.NAMES[id])
     for slot in mini(5,row.size()):
      var expected=["forge","inspect",id,[0,1,1,1,2][slot]]
      verify(row[slot][1]==expected,"Wrong equipment cell for %s at slot %d"%[a.NAMES[id],slot])
    # A locked item must not select or charge the player for a recruit.
    var snapshot=JSON.stringify(a.save_data)
    var old_owner=a.selected
    click(["forge","inspect",3,0])
    await check_frame()
    verify(a.forge_page==2 and a.selected==old_owner,"Unowned gear opened the wrong hero")
    click(["forge","inspect",0,1])
    await check_frame()
    verify(a.forge_page==0 and a.selected==0 and a.forge_kind==1,"Halla's armor failed to open")
    verify(JSON.stringify(a.save_data)==snapshot,"Browsing the collection changed progression")
   if scene=="roster":
    for j in 8:
     click(["select",j])
     await check_frame()
     verify(a.selected==j,"Hero selection")
   if scene=="arena":
    for j in 3:
     click(["tab",j])
     await check_frame()
     click(["start",j+4])
     verify(a.mode==j+4 and a.screen=="fight","Wrong arena")
     await check_frame()
     click(["auto"])
     a.tap(Vector2(800,880))
     verify(a.goal==Vector2.ZERO,"HUD triggered movement")
     click(["pause"])
     verify(a.paused,"Pause")
     await check_frame()
     click(["leave"])
     await check_frame()
   if scene=="dungeons":
    for i in 3:
     click(["type",i])
     for j in range(1,11):
      click(["tier",j])
      await check_frame()
      verify(a.chosen_d==i and a.floor_d==j,"Dungeon selection failed")
     for j in 2:
      click(["start",i+1])
      verify(a.tier==10 and a.mode==i+1,"Dungeon launch failed")
      a.enter("dungeons")
      await check_frame()
     verify(not a.buttons.any(func(b):return b[1][0]=="start"),"Dungeon spend should be disabled")
 print("UI views=",views," checks=",checked," failures=",failures)
 a.queue_free()
 await process_frame
 quit(int(failures>0))

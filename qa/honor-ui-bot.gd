extends SceneTree

# Exercise production _draw, input, hit testing and reward checkpoints.
# All preferences and Journey files stay in a disposable QA directory.
class Trial:
 extends "res://main.gd"
 var folder=""
 var medals={}
 var labels=[]
 func audio_path():return folder.path_join("audio.cfg")
 func slots_path():return folder.path_join("slots.cfg")
 func journey_path(n):return folder.path_join("journey-%d.json"%n)
 func snapshot_path(n):return folder.path_join("snapshot-%d.json"%n)
 func save_path():return folder.path_join("lab.json") if qa else journey_path(journey)
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)
  save_data.begun=true
  persist()
  enter("village")
 func _draw():
  medals.clear()
  labels.clear()
  super._draw()
 func getres(path):
  if screen=="honors" and path.begins_with("art/honors/"):
   medals[path.get_file().get_basename()]=true
  return super.getres(path)
 func txt(s,x,y,size=22,col=LIGHT,align=0,fancy=false):
  if screen=="honors":
   var font=serif if fancy else sans
   var width=font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
   labels.append([str(s),Rect2(x-width*(align+1)*.5,y-size*.5,width,size)])
  super.txt(s,x,y,size,col,align,fancy)

const VIEW=Rect2(0,0,1600,900)
var a
var checks=0
var failures=0
var views=0
var claims=0
var seen={}

func _initialize():run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  if failures<=22:print("FAIL ",why)
 return ok

func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 if a.screen not in ["ledger","honors"]:return
 views+=1
 check(not a.buttons.is_empty(),"empty "+a.screen+" screen")
 for i in a.buttons.size():
  var button=a.buttons[i]
  var r=button[0]
  var action=str(button[1])
  check(VIEW.encloses(r) and r.size.x>=32 and r.size.y>=36,"invalid button "+action+" "+str(r))
  for j in i:
   check(not r.intersects(a.buttons[j][0]),"overlap "+action+" with "+str(a.buttons[j][1]))

func key(code,target):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 a._input(event)
 await frame()
 return check(a.screen==target,"key "+OS.get_keycode_string(code)+" opened "+a.screen+" instead of "+target)

func mouse(point):
 var event=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.position=point
 event.pressed=true
 a._input(event)

func click(action,target):
 var matches=a.buttons.filter(func(b):return b[1]==action)
 if not check(matches.size()==1,"expected exactly one "+str(action)+" on "+a.screen):return false
 mouse(matches[0][0].get_center())
 await frame()
 return check(a.screen==target,str(action)+" opened "+a.screen+" instead of "+target)

func art():
 var keys=[]
 var titles=[]
 var pictures=[]
 check(a.HONORS.size()==18,"expected 18 achievements")
 for info in a.HONORS:
  if not check(info.size()==6,"invalid achievement schema "+str(info)):continue
  var id=info[0]
  check(id not in keys and info[1] not in titles,"duplicate achievement "+id)
  keys.append(id)
  titles.append(info[1])
  check(info[1]!="" and info[2]!="" and info[3]>0,"missing title, requirement or target for "+id)
  var path="res://art/honors/"+id+".png"
  if not check(ResourceLoader.exists(path),"missing medal "+path):continue
  var medal=a.tex("honors/"+id)
  if not check(medal is Texture2D and medal.get_width()>=32 and medal.get_height()>=32,"unusable texture "+id):continue
  var pixels=Image.new()
  if not check(pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK and pixels.get_used_rect().has_area(),"empty image "+id):continue
  # Compare decoded pixels rather than file names or resource IDs.
  var data=pixels.get_data()
  check(data not in pictures,"repeated medal artwork "+id)
  pictures.append(data)

func layout(page,state):
 var subset=a.HONORS.slice(page*6,page*6+6)
 var visible=a.buttons.filter(func(b):return b[1][0]=="claim_honor")
 check(a.honor_tab==page,"unexpected page index")
 check(a.labels.any(func(line):return line[0]==["No rewards pending","18 ready to claim","All rewards claimed"][state]),"incorrect book summary")
 check(visible.size()==(6 if state==1 else 0),"unexpected number of claim actions on page "+str(page)+" state "+str(state))
 for info in a.HONORS:
  var id=info[0]
  check(a.medals.has(id)==(info in subset),"wrong artwork on page "+str(page)+" for "+id)
  var can_claim=visible.any(func(b):return b[1]==["claim_honor",id])
  check(can_claim==(info in subset and state==1),"wrong claim availability for "+id)
 for info in subset:
  seen[info[0]]=true
  check(a.labels.any(func(line):return line[0]==info[1]),"missing title "+info[1])
  check(a.labels.any(func(line):return line[0]==info[2]),"missing requirement "+info[1])
 for i in a.labels.size():
  var line=a.labels[i]
  check(VIEW.encloses(line[1]),"text outside view "+line[0])
  if line[0]==a.toast:continue
  for j in i:
   var other=a.labels[j]
   if other[0]==a.toast:continue
   if absf(other[1].get_center().y-line[1].get_center().y)<4:
    check(not line[1].intersects(other[1]),"labels overlap "+line[0]+" with "+other[0])

func navigation():
 await frame()
 if not await click(["honors"],"honors"):return
 if not await key(KEY_LEFT,"honors"):return
 check(a.honor_tab==2 and a.medals.has(a.HONORS[12][0]),"left should wrap to Trials")
 if not await key(KEY_RIGHT,"honors"):return
 check(a.honor_tab==0 and a.medals.has(a.HONORS[0][0]),"right should wrap to Story")
 if not await key(KEY_RIGHT,"honors"):return
 check(a.honor_tab==1 and a.medals.has(a.HONORS[6][0]),"right should advance to Guild")
 if not await key(KEY_B,"village"):return
 if not await key(KEY_B,"honors"):return
 if not await click(["honor_back"],"village"):return
 if not await key(KEY_B,"honors"):return
 if not await key(KEY_ESCAPE,"village"):return
 if not await key(KEY_G,"ledger"):return
 if not await key(KEY_B,"honors"):return
 if not await key(KEY_B,"ledger"):return
 if not await click(["honors"],"honors"):return
 if not await key(KEY_ESCAPE,"ledger"):return
 if not await click(["honors"],"honors"):return
 if not await click(["honor_back"],"ledger"):return
 await key(KEY_ESCAPE,"village")

func unavailable_save():
 # A failed staged write must leave a visible claim the player can retry.
 var id=a.HONORS[0][0]
 var original=a.save_data.duplicate(true)
 var directory=a.folder
 var file=FileAccess.get_file_as_string(a.save_path())
 a.folder=directory.path_join("intentionally-missing")
 var pressed=await click(["claim_honor",id],"honors")
 a.folder=directory
 if not pressed:return
 check(a.save_data==original and FileAccess.get_file_as_string(a.save_path())==file,"failed checkpoint paid a reward")
 check(a.buttons.any(func(b):return b[1]==["claim_honor",id]),"could not retry after a save failure")
 check(a.until>a.age and a.toast.to_lower().contains("save"),"save failure was not explained")

func award(info):
 var id=info[0]
 var gold=a.save_data.gold
 var cores=a.save_data.cores
 var button=a.buttons.filter(func(b):return b[1]==["claim_honor",id])
 if not check(button.size()==1,"missing earned claim "+id):return
 var center=button.front()[0].get_center()
 mouse(center)
 # Two mouse events can arrive before the next redraw.
 mouse(center)
 await frame()
 check(a.screen=="honors" and a.save_data.honors.get(id)==2,"claim must stay on screen and mark claimed "+id)
 check(a.save_data.gold==gold+info[4] and a.save_data.cores==cores+info[5],"incorrect or repeated payout "+id)
 var saved=JSON.parse_string(FileAccess.get_file_as_string(a.save_path()))
 check(saved is Dictionary and saved.get("honors",{}).get(id)==2 and saved.gold==a.save_data.gold and saved.cores==a.save_data.cores,"claim not saved "+id)
 check(not a.buttons.any(func(b):return b[1]==["claim_honor",id]),"claimed action still clickable "+id)
 claims+=1

func pages():
 a.enter("village")
 if not await key(KEY_B,"honors"):return
 # Real page selection and claims against synthetic locked and earned states.
 # The claimed state must be reached entirely through the UI.
 a.save_data.honors.clear()
 for state in 3:
  if state==1:
   for entry in a.HONORS:a.save_data.honors[entry[0]]=1
   a.persist()
  var before=a.save_data.duplicate(true)
  for page in 3:
   if not await click(["honor_tab",page],"honors"):return
   layout(page,state)
   if state!=1:
    for row in a.HONORS.slice(page*6,page*6+6):a.execute(["claim_honor",row[0]])
  check(a.save_data==before,"page switching or blocked claims changed progress in state "+str(state))
  if state==1:
   for page in 3:
    if not await key(KEY_ESCAPE,"village"):return
    if not await key(KEY_B,"honors"):return
    check(a.medals.has(a.HONORS[page*6][0]),"book did not open at the next pending page "+str(page))
    if page==0:await unavailable_save()
    for row in a.HONORS.slice(page*6,page*6+6):await award(row)
   # Let temporary notifications expire before inspecting completed layouts.
   a.age+=10
 check(seen.size()==18 and claims==18,"did not inspect and redeem every achievement")
 if not await key(KEY_ESCAPE,"village"):return
 var claimed=a.save_data.honors.duplicate(true)
 var wallet=[a.save_data.gold,a.save_data.cores]
 a.profile(false)
 check(a.save_data.honors==claimed and [a.save_data.gold,a.save_data.cores]==wallet,"claimed state lost on Journey reload")
 if not await key(KEY_G,"ledger"):return
 if not await click(["honors"],"honors"):return
 check(a.medals.has(a.HONORS[0][0]),"book with no pending rewards should open on the first page")
 check(not a.buttons.any(func(b):return b[1][0]=="claim_honor"),"reopening reactivated claims")
 await click(["honor_back"],"ledger")

func run():
 var directory=OS.get_environment("GUILDFALL_QA_DIR")
 if directory.is_empty():directory=OS.get_cache_dir()
 var folder=directory.path_join("guildfall-honor-ui-%d-%d-%d"%[OS.get_process_id(),Time.get_unix_time_from_system(),Time.get_ticks_usec()]).simplify_path()
 if not folder.is_absolute_path() or DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  print("FAIL cannot create isolated honors test Journey")
  quit(2)
  return
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 a.set_process_input(false)
 art()
 await navigation()
 await pages()
 a.queue_free()
 await process_frame
 print("HONOR UI checks=",checks," views=",views," claims=",claims," failures=",failures)
 quit(1 if failures else 0)

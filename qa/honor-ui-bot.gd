extends SceneTree

# Exercise production _draw, input, hit testing and reward checkpoints.
# All preferences and Journey files stay in a disposable QA directory.
class Trial:
 extends "res://main.gd"
 var folder=""
 var medals={}
 var icon_boxes={}
 var frames=[]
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
  icon_boxes.clear()
  frames.clear()
  labels.clear()
  super._draw()
 func getres(path):
  if screen=="honors" and path.begins_with("art/honors/"):
   medals[path.get_file().get_basename()]=true
  return super.getres(path)
 func image_at(k,x,y,w,h=0,mod=Color.WHITE):
  if screen=="honors" and mod.a>0:
   var size=Vector2(w,h if h>0 else w)
   var box=Rect2(Vector2(x,y)-size*.5,size)
   if k.begins_with("honors/"):icon_boxes[k.get_file()]=box
   if k.begins_with("honor_frames/"):frames.append([k,box])
  super.image_at(k,x,y,w,h,mod)
 func txt(s,x,y,size=22,col=LIGHT,align=0,fancy=false):
  if screen in ["honors","sightings"]:
   var font=serif if fancy else sans
   var width=font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
   labels.append([str(s),Rect2(x-width*(align+1)*.5,y-size*.5,width,size)])
  super.txt(s,x,y,size,col,align,fancy)

const VIEW=Rect2(0,0,1600,900)
const TABS=["Story","Guild","Trials","Tower","Journal","Mastery"]
const PER_TAB=6
const COUNT=36
var a
var checks=0
var failures=0
var views=0
var claims=0
var seen={}
var checked_frames={}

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
 if a.screen not in ["ledger","honors","sightings","journal"]:return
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
 check(a.HONORS.size()==COUNT,"expected 36 achievements")
 check(a.HONOR_TABS==TABS and a.HONOR_PAGE_SIZE==PER_TAB,"incorrect tab order or page size")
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
  if not check(medal is Texture2D and medal.get_size()==Vector2(192,192),"expected 192px medal "+id):continue
  var pixels=Image.new()
  if not check(pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK and pixels.get_used_rect().has_area(),"empty image "+id):continue
  var bounds=pixels.get_used_rect()
  var offset=Vector2(bounds.position)+Vector2(bounds.size)*.5-Vector2(pixels.get_size())*.5
  check(pixels.get_size()==Vector2i(192,192) and pixels.detect_alpha()!=Image.ALPHA_NONE,"medal must have a transparent 192px canvas "+id)
  check(absf(offset.x)<=2 and absf(offset.y)<=2,"off-center medal "+id+" offset "+str(offset))
  # Compare decoded pixels rather than file names or resource IDs.
  var data=pixels.get_data()
  check(data not in pictures,"repeated medal artwork "+id)
  pictures.append(data)
 check(pictures.size()==COUNT,"did not verify all 36 medal textures")

func framed_icons(subset,state):
 check(a.icon_boxes.size()==PER_TAB and a.frames.size()==PER_TAB,"expected six icons and six frames on tab "+str(a.honor_tab))
 var used=[]
 for info in subset:
  var id=info[0]
  if not check(a.icon_boxes.has(id),"missing rendered icon "+id):continue
  var icon=a.icon_boxes[id]
  var matches=a.frames.filter(func(item):return item[1].get_center().distance_to(icon.get_center())<=2.0)
  if not check(matches.size()==1,"expected one centered frame for "+id):continue
  var frame_key=matches[0][0]
  var frame_box=matches[0][1]
  check(frame_key=="honor_frames/"+["bronze","gold","jade"][state],"wrong frame for "+id+" state "+str(state))
  check(VIEW.encloses(frame_box) and frame_box.encloses(icon) and icon.has_area(),"invalid frame bounds "+id)
  for previous in used:check(not previous.intersects(frame_box),"frames overlap at "+id)
  used.append(frame_box)
  if checked_frames.has(frame_key):continue
  var path="res://art/"+frame_key+".png"
  if not check(ResourceLoader.exists(path),"missing frame "+path):continue
  var pixels=Image.new()
  check(pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK and pixels.get_used_rect().has_area(),"empty frame "+path)
  checked_frames[frame_key]=true

func layout(page,state):
 var subset=a.HONORS.slice(page*PER_TAB,(page+1)*PER_TAB)
 framed_icons(subset,state)
 var visible=a.buttons.filter(func(b):return b[1][0]=="claim_honor")
 check(a.honor_tab==page,"unexpected page index")
 check(a.labels.any(func(line):return line[0]==["No rewards pending","%d ready to claim"%COUNT,"All rewards claimed"][state]),"incorrect book summary")
 check(visible.size()==(PER_TAB if state==1 else 0),"unexpected number of claim actions on page "+str(page)+" state "+str(state))
 for info in a.HONORS:
  var id=info[0]
  check(a.medals.has(id)==(info in subset),"wrong artwork on page "+str(page)+" for "+id)
  var can_claim=visible.any(func(b):return b[1]==["claim_honor",id])
  check(can_claim==(info in subset and state==1),"wrong claim availability for "+id)
 for info in subset:
  seen[info[0]]=true
  check(a.labels.any(func(line):return line[0]==info[1]),"missing title "+info[1])
  check(a.labels.any(func(line):return line[0]==info[2]),"missing requirement "+info[1])
  var route=a.buttons.any(func(b):return b[1]==["find_foes",info[0]])
  check(route==(page==4 and state==0),"wrong Find foes availability for "+info[0])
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
 check(a.honor_tab==TABS.size()-1 and a.medals.has(a.HONORS[COUNT-PER_TAB][0]),"left should wrap to Mastery")
 if not await key(KEY_RIGHT,"honors"):return
 check(a.honor_tab==0 and a.medals.has(a.HONORS[0][0]),"right should wrap to Story")
 for page in range(1,TABS.size()):
  if not await key(KEY_RIGHT,"honors"):return
  check(a.honor_tab==page and a.medals.has(a.HONORS[page*PER_TAB][0]),"right should advance to "+TABS[page])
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

func visible_species():
 var result=[]
 for label in a.labels:
  for id in a.JOURNAL_SPECIES:
   if label[0]==id.capitalize():result.append(id)
 return result

func sight_batch(category,page):
 var expected=a.HUNTS[category].slice(page*10,page*10+10)
 check(a.sight_page==page and visible_species()==expected,"wrong monster list for "+category+" page "+str(page))
 check(a.labels.filter(func(label):return label[0]=="Unseen").size()==expected.size(),"incorrect unseen indicators")
 for id in expected:
  var hint=a.encounter_hint(id)
  check(hint!="Location unknown" and a.labels.any(func(label):return label[0]==hint),"missing encounter location for "+id)
 for label in a.labels:check(VIEW.encloses(label[1]),"sighting outside view "+label[0])

func sightings():
 var before=a.save_data.duplicate(true)
 var expected=a.beasts.keys()
 expected.append("bell_keeper")
 check(a.JOURNAL_SPECIES.size()==26 and a.JOURNAL_SPECIES.size()==expected.size(),"expected 25 species plus the Bell Keeper")
 for id in expected:check(a.JOURNAL_SPECIES.count(id)==1,"missing or repeated species "+id)
 if not await click(["honor_tab",4],"honors"):return
 for index in PER_TAB:
  var id=a.HONORS[4*PER_TAB+index][0]
  if not await click(["find_foes",id],"sightings"):return
  check(a.sight_category==id and a.sight_page==0 and a.sight_origin=="honors","wrong sightings card for "+id)
  check(a.HUNTS[id].size()==a.HONORS[4*PER_TAB+index][3],"card target differs from its checklist "+id)
  check(a.sight_pages()==(3 if id=="bestiary" else 1),"wrong number of pages for "+id)
  sight_batch(id,0)
  if id=="tracks":
   a.save_data.journal["field_hound"]={"place":"A Bell at Dawn","style":"Melee","counter":"","loot":""}
   await frame()
   check(visible_species()==["mountain_wolf","field_hound"],"unseen foes should sort before recorded ones")
   check(a.labels.any(func(label):return label[0]=="Recorded"),"missing confirmed sighting")
   a.save_data.journal.erase("field_hound")
  if index%2:await key(KEY_ESCAPE,"honors")
  else:await click(["sight_back"],"honors")
  check(a.honor_tab==4 and a.medals.has(id),"Find foes must return to the Journal tab")
 if not await key(KEY_ESCAPE,"village"):return
 if not await key(KEY_G,"ledger"):return
 if not await click(["ledger","journal"],"journal"):return
 if not await click(["find_foes","bestiary"],"sightings"):return
 check(a.sight_category=="bestiary" and a.sight_origin=="journal" and a.sight_page==0,"Oren must open the complete bestiary")
 sight_batch("bestiary",0)
 var first=a.labels.duplicate(true)
 if not await click(["sight_page",1],"sightings"):return
 sight_batch("bestiary",1)
 var second=a.labels.duplicate(true)
 check(second!=first,"second sightings page did not change")
 if not await click(["sight_page",2],"sightings"):return
 sight_batch("bestiary",2)
 check(a.labels!=first and a.labels!=second,"third sightings page did not change")
 if not await click(["sight_page",1],"sightings"):return
 check(a.labels==second,"previous page did not return to second batch")
 if not await click(["sight_page",0],"sightings"):return
 check(a.labels==first,"previous page did not return to first batch")
 if not await click(["sight_page",2],"sightings"):return
 sight_batch("bestiary",2)
 if not await click(["sight_page",0],"sightings"):return
 check(a.labels==first,"page wrapping did not return to first batch")
 if not await click(["sight_back"],"journal"):return
 if not await click(["find_foes","bestiary"],"sightings"):return
 if not await key(KEY_ESCAPE,"journal"):return
 if not await key(KEY_ESCAPE,"ledger"):return
 if not await key(KEY_ESCAPE,"village"):return
 check(a.save_data==before,"looking up foes changed discoveries, rewards or progression")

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
  for page in TABS.size():
   if not await click(["honor_tab",page],"honors"):return
   layout(page,state)
   if state!=1:
    for row in a.HONORS.slice(page*PER_TAB,(page+1)*PER_TAB):a.execute(["claim_honor",row[0]])
  check(a.save_data==before,"page switching or blocked claims changed progress in state "+str(state))
  if state==1:
   for page in TABS.size():
    if not await key(KEY_ESCAPE,"village"):return
    if not await key(KEY_B,"honors"):return
    check(a.medals.has(a.HONORS[page*PER_TAB][0]),"book did not open at the next pending page "+str(page))
    if page==0:await unavailable_save()
    for row in a.HONORS.slice(page*PER_TAB,(page+1)*PER_TAB):await award(row)
   # Let temporary notifications expire before inspecting completed layouts.
   a.age+=10
 check(seen.size()==COUNT and claims==COUNT,"did not inspect and redeem every achievement")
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
 if await key(KEY_B,"honors"):await sightings()
 await pages()
 a.queue_free()
 await process_frame
 print("HONOR UI checks=",checks," views=",views," claims=",claims," frames=",checked_frames.size()," failures=",failures)
 quit(1 if failures else 0)

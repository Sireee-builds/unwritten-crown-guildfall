extends SceneTree
class Trial:
 extends "res://main.gd"
 var dance_draws=0
 func persist():pass
 func save_path():return "user://qa-no-files-are-written/test.json"
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(true)
 func _draw():
  dance_draws=0
  super._draw()
 func tex(k):
  if k=="homes/mara_dance":dance_draws+=1
  return super.tex(k)
const MARA=8
const DANCE_COUNT=48
const DANCE_FPS=9.0
var a
var errors=0
var checks=0
func _initialize():
 run.call_deferred()
func verify(test,note):
 checks+=1
 if not test:
  print("FAIL ",note)
  errors+=1
func walk():
 for step in 500:
  if a.walking_path.is_empty():return
  a.age+=.05
  a.travel(.05)
  verify(a.can_stand(a.pos),"Walked into scenery at "+str(a.pos))
 verify(false,"Route timed out")
func display():
 a.queue_redraw()
 await process_frame
 await process_frame
 for i in a.buttons.size():
  var r=a.buttons[i][0]
  verify(Rect2(0,0,1600,900).encloses(r),"Offscreen "+a.screen+" "+str(a.buttons[i][1]))
  for j in i:
   verify(not r.intersects(a.buttons[j][0]),"Control overlap "+a.screen+" "+str(a.buttons[i][1])+" / "+str(a.buttons[j][1]))
func press(code):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 a._input(event)

func choose(id):
 var matches=a.buttons.filter(func(b):return b[1]==["npc_choice",id])
 verify(matches.size()==1,"Expected one dialogue choice "+str(id))
 if matches.size()==1:a.tap(matches[0][0].get_center())

func check_choices(i):
 var reply=a.npc_reply
 var label=a.VILLAGERS[i][0]+" reply "+str(reply)
 var expected=[0]
 if reply==0:expected.append(1)
 elif i in [0,4,MARA]:expected.append(4)
 if i==MARA:expected.append(3)
 expected.append(2)
 var choices=a.buttons.filter(func(b):return b[1][0]=="npc_choice")
 choices.sort_custom(func(l,r):return l[0].get_center().x<r[0].get_center().x)
 verify(choices.map(func(b):return b[1][1])==expected,label+" dialogue buttons")
 verify(a.npc_focus==0,label+" initial focus")
 for code in [KEY_RIGHT,KEY_LEFT,KEY_DOWN,KEY_UP]:
  var direction=1 if code in [KEY_RIGHT,KEY_DOWN] else -1
  for j in expected.size():
   press(code)
   verify(a.npc_focus==expected[posmod(direction*(j+1),expected.size())],label+" focus cycle "+str(code))
 if i!=MARA:
  press(KEY_D)
  verify(a.npc_id==i and a.npc_reply==reply and not a.npc_dancing(i) and a.npc_dance_frame(i)==-1,label+" D must leave conversation unchanged")
  a.npc_answer(3)
  verify(a.npc_id==i and a.npc_reply==reply and not a.npc_dancing(i) and a.npc_dance_frame(i)==-1,label+" unsupported dance action")

func check_ambient(indoor):
 # Run past the old 19 s indoor and 23 s outdoor gesture cycles.
 var unexpected=[]
 var walked=false
 for j in 250:
  a.age+=.1
  if indoor:
   a.home_update(.1)
   walked=walked or a.home_action=="walk"
   if a.home_action=="dance" or a.npc_dancing(a.home_index) or a.npc_dance_frame(a.home_index)!=-1:
    if a.home_index not in unexpected:unexpected.append(a.home_index)
  else:
   a.travel(.1)
   for i in a.outdoor.size():
    walked=walked or a.outdoor[i].act=="walk"
    if a.outdoor[i].act=="dance" or a.npc_dancing(i+8) or a.npc_dance_frame(i+8)!=-1:
     if i+8 not in unexpected:unexpected.append(i+8)
 verify(walked,"Residents stopped walking")
 verify(unexpected.is_empty(),"Unexpected idle dances "+str(unexpected))

func play_dance(all_frames):
 verify(a.npc_id==-1 and a.npc_dancing(MARA),"Mara should start dancing and end the conversation")
 var start=a.age
 var feet=a.outdoor[0].p
 for j in DANCE_COUNT:
  a.age=start+(j+.5)/DANCE_FPS
  a.tick_neighbors(1.0/DANCE_FPS)
  verify(a.npc_dancing(MARA) and a.npc_dance_frame(MARA)==j,"Incorrect Mara dance frame "+str(j))
  verify(a.outdoor[0].p==feet,"Mara drifted while dancing")
  if all_frames or j in [0,47]:
   await display()
   verify(a.dance_draws==1,"Missing or repeated dance sheet on frame "+str(j))
  for other in 13:
   if other==MARA:continue
   verify(not a.npc_dancing(other) and a.npc_dance_frame(other)==-1,"Dance leaked to resident "+str(other))
 a.age=start+DANCE_COUNT/DANCE_FPS+.01
 a.tick_neighbors(.01)
 verify(not a.npc_dancing(MARA) and a.npc_dance_frame(MARA)==-1,"Dance did not end after the last frame")
 await display()
 verify(a.dance_draws==0,"Still drawing Mara's dance after the last frame")

func converse(i):
 verify(a.npc_id==i,"Wrong resident "+str(i))
 verify(ResourceLoader.exists("res://art/homes/voice/"+a.RESIDENT_CUES[i]+".ogg"),"Voice missing")
 verify(a.npc_can_dance(i)==(i==MARA),"Only Mara can dance, resident "+str(i))
 verify(not a.npc_dancing(i) and a.npc_dance_frame(i)==-1,"Unrequested dance on greeting")
 for branch in 2:
  await display()
  check_choices(i)
  choose(branch)
  verify(a.npc_reply==branch+1,"Wrong answer")
  await display()
  check_choices(i)
  choose(0)
  verify(a.npc_reply==0 and a.npc_id==i,"Cannot return to the greeting")
 await display()
 if i==MARA:
  choose(3)
  await play_dance(true)
  a.npc_talk(i)
  press(KEY_1)
  await display()
  press(KEY_D)
  await play_dance(false)
 else:
  choose(2)
  verify(a.npc_id==-1 and not a.npc_dancing(i),"Goodbye started a dance")
  await display()

func dance_art():
 var path="res://art/homes/mara_dance.png"
 var ready=FileAccess.file_exists(path) and ResourceLoader.exists(path,"Texture2D")
 verify(ready,"Missing imported Mara animation")
 if not ready:return
 var sheet=Image.new()
 var size=Vector2i(160,196)
 var dimensions=Vector2i(8,6)*size
 var decoded=sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK
 verify(decoded and sheet.get_size()==dimensions and a.tex("homes/mara_dance").get_size()==Vector2(dimensions),"Mara must use an 8 by 6 sheet of 160 by 196 frames")
 if not decoded or sheet.get_size()!=dimensions:return
 sheet.convert(Image.FORMAT_RGBA8)
 for i in DANCE_COUNT:
  var cell=sheet.get_region(Rect2i(Vector2i(i%8,floori(i/8.0))*size,size))
  var bounds=cell.get_used_rect()
  verify(bounds.has_area() and bounds.end.y==192,"Frame %d lowest visible pixel must be at y191, got %d"%[i,bounds.end.y-1])
  var left=size.x
  var right=-1
  var grounded=false
  # The planted foot alternates between left and right while the other
  # heel rises. Check the pair's footprint separately from floor contact.
  for y in range(182,192):
   for x in size.x:
    if cell.get_pixel(x,y).a<.5:continue
    if y==191 and absf(x-79.5)<=20:grounded=true
    left=mini(left,x)
    right=maxi(right,x)
  verify(grounded,"Frame %d has no solid foot at y191 under Mara"%i)
  verify(absf((left+right+1)*.5-80)<=5,"Off-center feet in frame %d, x=%d..%d"%[i,left,right])
func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 a.enter("village")
 a.setup_world()
 dance_art()
 verify(a.VILLAGERS.size()==13 and a.VILLAGERS[MARA][0]=="Mara","Expected Mara and twelve other villagers")
 check_ambient(false)
 await display()
 a.enter("map")
 await display()
 for i in 8:
  a.enter("village")
  a.visit_stop("home"+str(i))
  walk()
  verify(a.screen=="home" and a.home_index==i,"Home entrance "+str(i))
  check_ambient(true)
  await display()
  a.home_key(KEY_E)
  for step in 40:a.home_update(.05)
  await converse(i)
  a.home_tap(Vector2(800,833))
  for step in 60:a.home_update(.05)
  verify(a.screen=="village","Home exit")
 for i in 5:
  a.find_speaker(i)
  walk()
  await converse(i+8)
 for k in ["quests","guild","shop","arena","dungeons"]:
  a.enter("village")
  a.visit_stop(k)
  walk()
  verify(a.screen==k,"Village route "+k)
  await display()
  if k=="shop":await check_equipment()
 print("8 homes, 13 residents, 26 answers, Mara's 48-frame dance by tap and D, 5 venue paths")
 print("Checks ",checks," failures ",errors)
 a.queue_free()
 await process_frame
 quit(int(errors>0))

# Validate source art as well as Godot imports. The headless driver cannot
# reliably read back GPU textures, so use the PNG bytes to inspect pixels.
func check_equipment():
 var keys={}
 var names={}
 var pictures={}
 var purchases=0
 var slots=[0,1,1,1,2]
 var categories=["weapon","armor set","accessory"]
 var before=errors
 a.save_data.owned=[0,1,2,3,4,5,6,7]
 var rarity=["Common","Uncommon","Rare","Epic","Legendary"]
 for rank in range(16):
  var expected=mini(int(rank/3.0),4)
  verify(a.gear_tier(rank)==expected,"Rank %d should be %s"%[rank,rarity[expected]])
 for id in 8:
  for slot in 5:
   var item="%s slot %d" % [a.NAMES[id],slot]
   var name_text=a.loadout_name(id,slot).strip_edges().to_lower()
   verify(name_text!="" and not names.has(name_text),item+" missing or duplicate name "+name_text)
   names[name_text]=true
   for tier in 5:
    var label=item+" "+rarity[tier]
    var key=a.loadout_icon(id,slot,tier).strip_edges()
    verify(key!="" and not keys.has(key.to_lower()),label+" missing or duplicate texture key "+key)
    keys[key.to_lower()]=true
    var path="res://art/"+key+".png"
    var ready=key!="" and ResourceLoader.exists(path,"Texture2D") and FileAccess.file_exists(path)
    verify(ready,label+" texture not imported or missing "+path)
    if not ready:continue
    var texture=a.tex(key)
    verify(texture is Texture2D and texture.get_width()>0 and texture.get_height()>0,label+" failed to load "+path)
    var pixels=Image.new()
    var ok=pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK
    verify(ok,label+" invalid PNG "+path)
    if not ok:continue
    pixels.convert(Image.FORMAT_RGBA8)
    var bounds=pixels.get_used_rect()
    verify(bounds.has_area(),label+" fully transparent "+path)
    if not bounds.has_area():continue
    var fingerprint=hash(pixels.get_region(bounds).get_data())
    verify(not pictures.has(fingerprint),label+" duplicates art for "+str(pictures.get(fingerprint,"")))
    pictures[fingerprint]=label
 verify(keys.size()==200 and names.size()==40 and pictures.size()==200,"Expected 40 gear names with five distinct rarity icons each")
 print("Equipment inventory: ",keys.size()," texture keys, ",names.size()," base names, ",pictures.size()," distinct images")
 if errors!=before:return
 # Baseline for every guildmate, then two full rarity transitions on
 # Halla and Corvin. Each transition buys all three categories in turn.
 for run_index in 10:
  var id=run_index if run_index<8 else (0 if run_index==8 else 5)
  var rank_start=0 if run_index<8 else (2 if run_index==8 else 11)
  for attr in ["weapon","armor","talent"]:a.save_data[attr][id]=rank_start
  a.selected=id
  a.forge_page=1
  await display()
  # Five visible rows route to three upgrade categories. All three armor
  # parts share one purchase and should advance together.
  var rows=a.buttons.filter(func(b):return b[1].size()==3 and b[1][0]=="forge" and b[1][1]=="item" and b[0].size.y>=80)
  rows.sort_custom(func(l,r):return l[0].position.y<r[0].position.y)
  verify(rows.size()==5,"Expected five equipment rows for "+a.NAMES[id])
  if rows.size()!=5:continue
  var centers=[]
  for slot in 5:
   verify(rows[slot][1][2]==slots[slot],"Wrong upgrade category for "+a.loadout_name(id,slot))
   centers.append(rows[slot][0].get_center())
  for j in 3:
   var note=a.NAMES[id]+" "+categories[j]
   var old_ranks=[a.forge_rank(0),a.forge_rank(1),a.forge_rank(2)]
   var gold=a.save_data.gold
   var cores=a.save_data.cores
   var cost=(old_ranks[j]+1)*[420,375,2][j]
   var prior_icons=[]
   for slot in 5:
    var icon=a.loadout_icon(id,slot)
    prior_icons.append(icon)
    var tier=mini(int(old_ranks[slots[slot]]/3.0),4)
    verify(icon==a.loadout_icon(id,slot,tier),note+" wrong initial tier for "+a.loadout_name(id,slot))
   a.tap(centers[[0,1,4][j]])
   verify(a.forge_page==0 and a.forge_kind==j,note+" routed to wrong upgrade")
   await display()
   var buy=a.buttons.filter(func(b):return b[1]==["forge","buy"])
   verify(buy.size()==1,note+" missing purchase button")
   if buy.size()!=1:break
   a.tap(buy[0][0].get_center())
   verify(a.selected==id,note+" changed the selected owner")
   verify(a.save_data.gold==gold-(cost if j<2 else 0) and a.save_data.cores==cores-(cost if j==2 else 0),note+" wrong currency or price")
   for k in 3:
    verify(a.forge_rank(k)==old_ranks[k]+int(j==k),note+" incorrect rank in "+categories[k])
   var changed=0
   for slot in 5:
    var expected_rank=old_ranks[slots[slot]]+int(slots[slot]==j)
    var tier=mini(int(expected_rank/3.0),4)
    var current_icon=a.loadout_icon(id,slot)
    if current_icon!=prior_icons[slot]:changed+=1
    verify(current_icon==a.loadout_icon(id,slot,tier),note+" wrong new tier for "+a.loadout_name(id,slot))
   var expected_changes=0 if rank_start==0 else (3 if j==1 else 1)
   verify(changed==expected_changes,note+" should change %d icons but changed %d"%[expected_changes,changed])
   if a.forge_rank(j)==old_ranks[j]+1:purchases+=1
   a.execute(["forge","details"])
   await display()
  for slot in 5:verify(a.forge_rank(slots[slot])==rank_start+1,a.loadout_name(id,slot)+" did not advance")
  if rank_start>0:print(a.NAMES[id]," tested ",rank_start," -> ",rank_start+1," with all five item slots")
 verify(purchases==30,"Expected 24 baseline purchases and six rarity transitions")
 print("Completed ",purchases," gear purchases across eight guildmates")

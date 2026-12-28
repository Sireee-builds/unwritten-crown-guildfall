extends SceneTree
class Trial:
 extends "res://main.gd"
 func persist():pass
 func save_path():return "user://qa-no-files-are-written/test.json"
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(true)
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
func converse(i):
 verify(a.npc_id==i,"Wrong resident "+str(i))
 verify(ResourceLoader.exists("res://art/homes/voice/"+a.RESIDENT_CUES[i]+".ogg"),"Voice missing")
 for branch in 2:
  await display()
  a.npc_answer(branch)
  verify(a.npc_reply==branch+1,"Wrong answer")
  await display()
  a.npc_answer(0)
 a.npc_answer(3)
 verify(a.npc_dancing(i) and a.npc_id==-1,"Dance failed")
 await display()
func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 a.enter("village")
 a.setup_world()
 await display()
 a.enter("map")
 await display()
 for i in 8:
  a.enter("village")
  a.visit_stop("home"+str(i))
  walk()
  verify(a.screen=="home" and a.home_index==i,"Home entrance "+str(i))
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
 print("8 homes, 13 residents, 26 answers, 13 dances, 5 venue paths")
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

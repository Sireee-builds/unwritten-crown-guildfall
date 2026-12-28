extends SceneTree

# Exercise the real inventory, armory, and combat on an isolated Journey.
class Trial:
 extends "res://main.gd"
 var folder=""
 func save_path():
  return folder.path_join("lab.json" if qa else "journey.json")
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="village"

var game
var checked=0
var errors=0
func _initialize():
 run.call_deferred()

func check(value,why):
 checked+=1
 if not value:
  print("FAIL ",why)
  errors+=1
 return value

func reload_inventory():
 var frozen=JSON.stringify(game.save_data)
 game.profile(false)
 check(frozen==JSON.stringify(game.save_data),"locks and ranks survive JSON reload")

func frame():
 game.queue_redraw()
 await process_frame
 await process_frame
 var areas=[]
 for control in game.buttons:
  var box=control[0]
  check(Rect2(0,0,1600,900).encloses(box) and box.size.y>=40,"hit target "+str(control[1]))
  for other in areas:
   if box.intersects(other):check(false,"overlap "+str(control[1]))
  areas.append(box)

func has_control(action):
 return game.buttons.any(func(c):return c[1]==action)

func click(action):
 await frame()
 for control in game.buttons:
  if control[1]==action:
   game.tap(control[0].get_center())
   return true
 return check(false,"missing button "+str(action)+" on "+game.screen)

func locks():
 # A legacy three-field copy and an identical duplicate must stay independent.
 var data={"begun":true,"owned":[0],"party":[0],"gold":5000,"backpack":[[0,1,2],[0,1,2],[0,1,3,10]],"vault":[]}
 var file=FileAccess.open(game.save_path(),FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()
 game.profile(false)
 var s=game.save_data
 check(not game.fitted_locked(0,1) and not game.spare_locked(s.backpack[0]),"legacy defaults unlocked")
 check(not game.toggle_spare_lock(false,-1) and not game.toggle_spare_lock(true,0),"bad spare indices")
 check(not game.toggle_fitted_lock(7,0) and not game.toggle_fitted_lock(0,5),"unowned or invalid slots rejected")
 check(game.toggle_spare_lock(false,1),"second spare protected")
 check(game.spare_locked(s.backpack[1]) and s.backpack[0]==[0,1,2],"identical first spare unchanged")
 var old=JSON.stringify(s)
 for salvage in [true,false]:
  check(not game.holdings_trade(false,1,salvage) and old==JSON.stringify(s),"protected backpack trade refused")
 check(game.holdings_trade(false,0,false) and game.spare_locked(s.backpack[0]),"selling duplicate preserves lock on shifted copy")
 check(game.holdings_transfer(false,0) and game.spare_locked(s.vault[0]),"deposit keeps protection")
 check(not game.holdings_trade(true,0,false) and not game.holdings_trade(true,0,true),"vault protection")
 reload_inventory()
 check(game.equip_loot(true,0) and game.fitted_locked(0,1),"vault to fitted")
 check(game.item_rank(0,1)==6 and game.save_data.backpack.back()==[0,1,0,0],"returned gear is not accidentally locked")
 reload_inventory()
 var before=JSON.stringify(game.save_data)
 game.enter("shop")
 game.execute(["gear",1])
 game.upgrade_fitted(0,1)
 check(before==JSON.stringify(game.save_data),"locked armor stops smith changes before payment")
 check(game.equip_loot(false,0) and game.item_rank(0,1)==10 and not game.fitted_locked(0,1),"unlocked replacement stays unlocked")
 check(game.save_data.backpack[0]==[0,1,2,6,1],"replaced protected helm returns with original rank and lock")
 check(game.toggle_fitted_lock(0,1) and game.equip_loot(false,0),"swap two protected copies")
 check(game.fitted_locked(0,1) and game.save_data.backpack[0]==[0,1,3,10,1],"both protected independently")
 reload_inventory()
 game.profile(true)
 check(not game.fitted_locked(0,1) and game.save_data.backpack.is_empty(),"QA profile independent")
 game.profile(false)

func controls():
 game.enter("village")
 game.open_pack()
 if not await click(["estate","select",false,0]):return
 await frame()
 await inspect_screen("pack")
 check(not has_control(["estate","sell"]) and not has_control(["estate","salvage"]),"trade controls hidden when locked")
 game.execute(["estate","sell"])
 check(game.estate_pending=="","cannot bypass item protection")
 if not await click(["estate","worn_lock",0,1]):return
 check(not game.fitted_locked(0,1),"unlock worn copy in backpack")
 if not await click(["estate","equip"]):return
 await inspect_screen("compare")
 game.execute(["estate","lock"])
 check(game.spare_locked(game.save_data.backpack[0]),"comparison blocks background edits")
 if not await click(["estate","accept"]):return
 check(game.fitted_locked(0,1) and game.save_data.backpack[0]==[0,1,2,6],"confirmed swap carries lock and keeps unlocked row format")
 if not await click(["estate","lock"]):return
 check(game.spare_locked(game.save_data.backpack[0]),"backpack lock")
 game.enter("estate")
 if not await click(["estate","open"]):return
 if not await click(["estate","move"]):return
 await inspect_screen("estate")
 check(game.estate_source and game.spare_locked(game.estate_items()[0]),"locked deposit")
 if not await click(["estate","lock"]):return
 check(not game.spare_locked(game.estate_items()[0]),"unlock in storage")
 if not await click(["estate","salvage"]):return
 if not await click(["estate","accept"]):return
 check(game.save_data.cores==game.LOOT_CORES[2],"unlocked trade proceeds")
 game.enter("shop")
 game.forge_kind=1
 if not await click(["forge","details"]):return
 await inspect_screen("details")
 if not await click(["forge","lock",0,1]):return
 check(not game.forge_locked(0,1),"armory unlock")
 if not await click(["forge","item",1]):return
 if not await click(["forge","buy"]):return
 check(game.item_rank(0,1)==11,"smith available after intentional unlock")
 reload_inventory()

func inspect_screen(label):
 if OS.get_environment("GUILDFALL_EQUIPMENT_PREVIEW")!="1" or DisplayServer.get_name()=="headless":return
 game.until=0
 await frame()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(game.folder.path_join(label+".png"))

func sets():
 var s=game.save_data
 s.owned=[0,1,2,3,4,5,6,7]
 for id in 8:
  s.party=[id]
  s.weapon[id]=9
  s.talent[id]=9
  for ranks in [[0,0,0,0],[1,1,1,0],[3,6,9,0],[3,4,9,2],[8,4,6,2],[8,9,10,2],[3,4,5,4],[12,14,15,4]]:
   s.helm[id]=ranks[0]
   s.armor[id]=ranks[1]
   s.boots[id]=ranks[2]
   var percent=ranks[3]
   check(game.equipment_reduction(id)==percent,"armor grade count "+str(ranks))
   check(game.sans.get_string_size(game.gear_set_line(id),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<416,"set summary fits guildmate details")
   game.enter("quests")
   game.combat(0)
   var ally=game.team[0]
   var foe=game.foes[0]
   var hp=ally.hp
   game.hurt(ally,100)
   check(hp-ally.hp==100-percent,"incoming damage applied once to "+game.NAMES[id])
   hp=foe.hp
   game.hurt(foe,100)
   check(hp-foe.hp==100,"monster has no hero set bonus")
   ally.guard=5
   hp=ally.hp
   game.hurt(ally,200)
   check(hp-ally.hp==roundi(200*.36*(1-.01*percent)),"guard and armor compose without additive stacking")
  s.helm[id]=3
  s.armor[id]=4
  s.boots[id]=5
  var original=JSON.stringify(s)
  check(game.armor_set_info(id,-1,0,true).reduction==2,"smith preview accounts for one piece crossing rarity")
  check(game.armor_set_info(id,1,9).reduction==2 and game.armor_set_info(id,4,9).reduction==4,"swap preview excludes accessories")
  check(original==JSON.stringify(s),"preview never mutates items")
  s.backpack=[[id,1,3,9]]
  check(game.equip_loot(false,0) and game.equipment_reduction(id)==2,"swap updates set immediately")
  check(game.equip_loot(false,0) and game.equipment_reduction(id)==4,"re-equip restores matching set")
 reload_inventory()
 for id in 8:check(game.equipment_reduction(id)==4,"all hero sets persist")

func run():
 var base=OS.get_environment("GUILDFALL_QA_DIR")
 if base.is_empty():base=OS.get_user_data_dir()
 var folder=base.path_join("gear-sets-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(2)
  return
 game=Trial.new()
 game.folder=folder
 root.add_child(game)
 game.set_process(false)
 locks()
 await controls()
 sets()
 game.queue_free()
 await process_frame
 print("EQUIPMENT SETS checks=",checked," failures=",errors)
 quit(1 if errors else 0)

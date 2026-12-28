extends SceneTree

# Run with the Guildfall project loaded. This trial never reads or writes a real save.
class Trial:
 extends "res://main.gd"
 func persist():
  pass
 func save_path():
  return "user://guildfall-tests-do-not-create/estate-missing.json"
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)

var a
var errors=0
var checks=0
func expect(condition,reason):
 checks+=1
 if not condition:
  errors+=1
  print("FAIL ",reason)
func _initialize():
 run.call_deferred()
func frame_check():
 a.queue_redraw()
 await process_frame
 await process_frame
 expect(a.buttons.size()>0,"no estate actions")
 for j in a.buttons.size():
  var b=a.buttons[j]
  expect(Rect2(0,0,1600,900).encloses(b[0]),"button out of view "+str(b[1]))
  expect(b[0].size.y>=40,"button too short "+str(b[1]))
  for k in j:
   var left=a.buttons[k]
   expect(not b[0].intersects(left[0]),"overlap "+str(b[1])+" and "+str(left[1]))
func click(op):
 for b in a.buttons:
  if b[1]==["estate",op]:
   a.tap(b[0].get_center())
   return
 expect(false,"missing "+op)
func run():
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 var s=a.save_data
 expect(s.has("home_rank") and s.has("vault"),"profile init")
 for key in ["home_rank","chest_rank","backpack","vault"]:s.erase(key)
 a.init_holdings()
 expect(s.home_rank==1 and s.chest_rank==1 and a.bag_capacity()==8 and a.vault_capacity()==12,"legacy migration")
 expect(s.gold==0 and s.party==[0],"legacy fields untouched")
 a.enter("estate")
 await frame_check()
 click("open")
 await frame_check()
 expect(a.estate_bags,"opened empty backpack")
 click("back")
 expect(not a.estate_bags,"back from inventory")
 expect(not a.holdings_upgrade(true) and s.gold==0 and s.home_rank==1,"no overspend")
 expect(a.award_loot(4,1,50,50,0)=="" and a.award_loot(5,1,0,0,0)=="" and s.backpack.is_empty(),"no practice or unpaid loot")
 for j in 8:
  var line=a.award_loot(1,2,850,160,0)
  expect(line.length()>0 and line.length()<=55,"drop summary")
 expect(s.backpack.size()==8 and a.toast.to_lower().contains("full"),"bag filled notice")
 var snapshot=s.backpack.duplicate(true)
 var blocked=a.award_loot(3,5,0,150,6)
 expect(blocked.to_lower().contains("full") and s.backpack==snapshot,"no replacement on overflow")
 await frame_check()
 click("open")
 await frame_check()
 click("move")
 expect(s.backpack.size()==7 and s.vault==[snapshot[0]],"deposit via button")
 await frame_check()
 click("move")
 expect(s.backpack.size()==8 and s.backpack.back()==snapshot[0] and s.vault.is_empty(),"retrieve via button")
 for j in 12:s.vault.append([j%8,j%5,j%5])
 var chest_before=s.vault.duplicate(true)
 var bag_before=s.backpack.duplicate(true)
 expect(not a.holdings_transfer(true,0) and a.toast.contains("Backpack full"),"full bag refuses withdrawal")
 expect(not a.holdings_transfer(false,0) and a.toast.contains("Storage full"),"full vault refuses deposit")
 expect(s.vault==chest_before and s.backpack==bag_before,"no loss on rejected transfers")
 await frame_check()
 click("sell")
 await frame_check()
 click("back")
 expect(s.backpack==bag_before and s.gold==0,"cancel sale")
 var worth=a.LOOT_GOLD[s.backpack[a.estate_index][2]]
 await frame_check()
 click("sell")
 await frame_check()
 click("accept")
 expect(s.gold==worth and s.backpack.size()==7,"sell one")
 await frame_check()
 click("salvage")
 await frame_check()
 click("accept")
 expect(s.cores>=1 and s.backpack.size()==6,"salvage one")
 a.estate_key(KEY_ESCAPE)
 s.gold=200000
 var cash=s.gold
 for tier in [2,3]:
  await frame_check()
  click("home")
  await frame_check()
  click("accept")
  cash-=a.HOME_PRICES[tier-1]
  expect(s.gold==cash and s.home_rank==tier and s.chest_rank==tier-1,"independent house upgrade")
  await frame_check()
  click("chest")
  await frame_check()
  click("accept")
  cash-=a.CHEST_PRICES[tier-1]
  expect(s.gold==cash and s.chest_rank==tier,"independent chest upgrade")
 expect(not a.holdings_upgrade(true) and not a.holdings_upgrade(false) and s.gold==cash,"rank cap")
 expect(a.bag_capacity()==16 and a.vault_capacity()==24,"max capacities")
 while s.backpack.size()<16:s.backpack.append([0,1,3])
 while s.vault.size()<24:s.vault.append([3,3,4])
 a.save_data=JSON.parse_string(JSON.stringify(s))
 a.init_holdings()
 expect(a.save_data.backpack==s.backpack and a.save_data.vault==s.vault and a.save_data.home_rank==s.home_rank and a.save_data.chest_rank==s.chest_rank and a.save_data.backpack[0][2] is int,"JSON profile round trip")
 a.estate_key(KEY_I)
 await frame_check()
 a.estate_key(KEY_ESCAPE)
 a.estate_key(KEY_ESCAPE)
 expect(a.screen=="village","exit to village")
 a.profile(true)
 expect(a.save_data.backpack.is_empty() and a.save_data.vault.is_empty(),"separate profiles")
 print("ESTATE checks=",checks," failed=",errors)
 a.queue_free()
 await process_frame
 quit(1 if errors>0 else 0)

extends SceneTree
# Runs real save migrations and dungeon wins in an isolated test directory.
class Trial:
 extends "res://main.gd"
 var folder=""
 func save_path():
  return folder.path_join("qa.json" if qa else "journey-%d.json"%journey)
 func choose_journey(n):
  journey=n
  profile(false)
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="title"

var a
var checks=0
var errors=0
func _initialize():
 run.call_deferred()
func expect(condition,message):
 checks+=1
 if not condition:
  errors+=1
  print("FAIL ",message)
 return condition
func saved(why):
 expect(FileAccess.get_file_as_string(a.save_path())==JSON.stringify(a.save_data),why+" persisted")
func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
func click(action):
 await frame()
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 return expect(false,"missing "+str(action)+" on "+a.screen)
func positions():
 var list=[]
 for id in 8:
  for slot in 5:
   list.append([a.equipped_grade(id,slot),a.item_rank(id,slot)])
 return list
func ledger():
 # This multiset includes the 40 fitted items as well as spare copies; duplicates matter.
 var items=[]
 for id in 8:
  for slot in 5:
   items.append("%d.%d.%d.%d"%[id,slot,a.equipped_grade(id,slot),a.item_rank(id,slot)])
 for src in [a.save_data.backpack,a.save_data.vault]:
  for row in src:items.append("%d.%d.%d.%d"%[row[0],row[1],row[2],row[3] if row.size()>3 else 3*row[2]])
 items.sort()
 return items
func resume(why):
 var old=JSON.stringify(a.save_data)
 var slots=positions()
 var items=ledger()
 a.profile(a.qa)
 expect(JSON.stringify(a.save_data)==old,why+" JSON round trip")
 expect(positions()==slots and ledger()==items,why+" equipped, stored and spare copies survive")
func reject(vault,index,why):
 var old=JSON.stringify(a.save_data)
 var disk=FileAccess.get_file_as_string(a.save_path())
 expect(not a.equip_loot(vault,index),why+" rejected")
 expect(JSON.stringify(a.save_data)==old and FileAccess.get_file_as_string(a.save_path())==disk,why+" atomic rejection")
func swap(vault,index):
 var s=a.save_data
 var src=s.vault if vault else s.backpack
 if not expect(index>=0 and index<src.size(),"found expected item"):return false
 var row=src[index].duplicate()
 var id=row[0]
 var slot=row[1]
 var key=id*5+slot
 var why="equip %s %s %s"%[a.NAMES[id],a.SLOT_KEYS[slot],a.RARITIES[row[2]]]
 var before=positions()
 var items=ledger()
 var old=[id,slot,before[key][0],before[key][1]]
 var bag_n=s.backpack.size()
 var vault_n=s.vault.size()
 var cash=[s.gold,s.cores]
 if not expect(a.equip_loot(vault,index),why):return false
 var after=positions()
 expect(after[key][0]==row[2],why+" correct quality")
 expect(a.loadout_icon(id,slot)==a.loadout_icon(id,slot,row[2]),why+" current portrait matches gear")
 before[key]=after[key]
 expect(after==before,why+" no other grade or rank changed")
 expect(ledger()==items,why+" all item copies conserved")
 expect(old in s.backpack,why+" previous gear retains exact rank in backpack")
 if row.size()>3:expect(after[key][1]==row[3],why+" exact rank restored")
 expect(s.backpack.size()==bag_n+int(vault) and s.vault.size()==vault_n-int(vault),why+" slot counts")
 expect(cash==[s.gold,s.cores],why+" no gold or core spend")
 saved(why)
 return true
func legacy():
 # Authentic pre-equipment profile, including ranks between rarity boundaries.
 var fields={"begun":true,"owned":[0,1],"party":[0],"weapon":[7,0,0,0,0,0,0,0],"armor":[5,0,0,0,0,0,0,0],"talent":[12,0,0,0,0,0,0,0],"backpack":[[0,1,4],[1,0,2]],"vault":[[0,2,3]],"gold":2700}
 var file=FileAccess.open(a.save_path(),FileAccess.WRITE)
 file.store_string(JSON.stringify(fields))
 file.close()
 a.profile(false)
 for j in 5:
  expect(a.item_rank(0,j)==[7,5,5,5,12][j],"legacy rank "+str(j))
  expect(a.equipped_grade(0,j)==[2,1,1,1,4][j],"legacy quality "+str(j))
 expect(a.save_data.backpack.size()==2 and a.save_data.vault.size()==1 and a.save_data.gold==2700,"legacy spares and currency")
 swap(false,0)
 swap(true,0)
 expect(a.equipped_grade(0,1)==4 and a.equipped_grade(0,2)==3 and a.equipped_grade(0,3)==1,"independent legacy armor")
 resume("migrated armor")
 var idx=a.save_data.backpack.find([1,0,2])
 if expect(idx>=0,"reserve hero loot intact"):swap(false,idx)
 expect(a.save_data.party==[0],"equipping reserve hero leaves party alone")
func safety():
 a.choose_journey(2)
 var s=a.save_data
 for pair in positions():expect(pair==[0,0],"new journey starts common")
 for invalid in [[],[0,1],[0,5,3],[0,-1,3],[8,0,2],[0,0,4,16],[0,1,3,7],[0,1,-1]]:
  s.backpack=[invalid]
  reject(false,0,"invalid gear "+str(invalid))
 s.backpack=[[0,0,2],[0,0,2],[0,0,3],[0,2,1],[0,1,1],[0,4,3],[0,3,4],[0,0,4]]
 s.vault=[[0,1,4],[7,3,3]]
 a.persist()
 reject(false,-1,"negative index")
 reject(false,8,"index beyond backpack")
 reject(true,2,"index beyond chest")
 reject(true,0,"chest swap with no space")
 expect("full" in a.toast.to_lower(),"full bag warning")
 swap(false,7)
 expect(s.backpack.size()==a.bag_capacity() and [0,0,0,0] in s.backpack,"full backpack in-place swap")
 var items=ledger()
 expect(a.holdings_transfer(false,s.backpack.find([0,0,0,0])) and ledger()==items,"deposit old weapon")
 reject(true,1,"unowned healer")
 swap(true,0)
 expect(s.backpack.size()==a.bag_capacity() and [0,1,0,0] in s.backpack,"storage swap uses final free space")
 var common=s.backpack.find([0,1,0,0])
 if expect(common>=0,"common helm returned"):swap(false,common)
 expect(a.equipped_grade(0,1)==0 and s.backpack.any(func(item):return item.slice(0,3)==[0,1,4]),"lower grade restores common, legendary is recoverable")
 var old=s.gold
 var old_cores=s.cores
 var bag_size=s.backpack.size()
 var fitted=positions()
 expect(a.holdings_trade(false,s.backpack.find([0,0,2]),false),"sell one duplicate")
 expect(s.backpack.count([0,0,2])==1 and s.gold==old+a.LOOT_GOLD[2],"correct payment, second duplicate retained")
 expect(a.holdings_trade(false,s.backpack.find_custom(func(item):return item.slice(0,3)==[0,1,4]),true),"salvage replaced helm")
 expect(s.cores==old_cores+a.LOOT_CORES[4] and s.backpack.size()==bag_size-2 and fitted==positions(),"trade touches only spares")
 saved("trades")
 resume("traded duplicates")
func cast_value(id):
 a.save_data.party=[id]
 a.combat(0,1)
 var unit=a.team[0]
 var enemy=a.foes[0]
 a.foes=[enemy]
 enemy.p=unit.p+Vector2(45,0)
 enemy.hp=99999.0
 enemy.maxhp=enemy.hp
 unit.hp=1.0
 a.skill(unit,0)
 var value=unit.hp-1 if id==7 else 99999-enemy.hp
 a.enter("estate")
 return value
func stats():
 a.choose_journey(3)
 var s=a.save_data
 s.owned=[0,1,2,3,4,5,6,7]
 var d0=cast_value(0)
 var h0=cast_value(7)
 expect(d0>0 and h0>0,"baseline Flurry and Mend")
 s.backpack=[[0,4,4],[7,4,4],[0,0,4],[0,1,4],[0,2,4],[0,3,4]]
 swap(false,0)
 expect(cast_value(0)>d0 and is_equal_approx(cast_value(7),h0),"Halla accessory boosts Flurry only")
 swap(false,s.backpack.find([7,4,4]))
 expect(cast_value(7)>h0,"Liora accessory increases Mend")
 var unit=a.mate(0,Vector2.ZERO)
 swap(false,s.backpack.find([0,0,4]))
 var armed=a.mate(0,Vector2.ZERO)
 expect(armed.power>unit.power and armed.maxhp==unit.maxhp,"weapon increases attack")
 for slot in [1,2,3]:
  var before=a.mate(0,Vector2.ZERO)
  swap(false,s.backpack.find([0,slot,4]))
  var after=a.mate(0,Vector2.ZERO)
  expect(after.maxhp>before.maxhp and after.power==before.power,"armor slot %d increases HP"%slot)
  var total=a.item_rank(0,1)+a.item_rank(0,2)+a.item_rank(0,3)
  expect(is_equal_approx(after.maxhp,a.HP[0]*(1+.04*total)),"armor HP at slot "+str(slot))
 var equipped=a.mate(0,Vector2.ZERO)
 s.party=[0]
 a.combat(0,1)
 expect(a.team[0].power==equipped.power and a.team[0].hp==equipped.maxhp,"equipped stats applied to combat spawn")
 a.enter("estate")
 for id in range(1,8):
  var slot=id%4
  s.backpack.append([id,slot,1+id%4])
  swap(false,s.backpack.size()-1)
  expect(a.holdings_trade(false,s.backpack.find([id,slot,0,0]),false),"old item is tradeable for hero "+str(id))
 a.persist()
 resume("all eight heroes")
func smith():
 a.choose_journey(4)
 a.enter("shop")
 var s=a.save_data
 s.gold=100000
 s.backpack=[[0,1,4,15],[0,2,1,5],[0,3,2,7]]
 for row in [[0,1,4,15],[0,2,1,5],[0,3,2,7]]:
  swap(false,s.backpack.find(row))
 expect(a.forge_rank(1)==5,"smith reads lowest armor rank")
 var spare=s.backpack.duplicate(true)
 a.execute(["gear",1])
 expect(a.forge_rank(1)==6 and a.item_rank(0,1)==15 and a.item_rank(0,2)==6 and a.item_rank(0,3)==8,"smith increments every non-capped armor piece")
 expect(a.equipped_grade(0,2)==2 and a.equipped_grade(0,3)==2,"smith upgrade crosses quality boundary")
 expect(s.backpack==spare and s.gold<100000,"smith affects fitted items only")
 swap(false,s.backpack.find([0,3,0,0]))
 expect([0,3,2,8] in s.backpack,"non-boundary smith rank retained")
 resume("enhanced armor in bag")
 swap(false,a.save_data.backpack.find([0,3,2,8]))
 expect(a.item_rank(0,3)==8,"re-equipped smith rank after reload")
func ui_swap(vault,index):
 var src=a.save_data.vault if vault else a.save_data.backpack
 var item=src[index].duplicate()
 var before=JSON.stringify(a.save_data)
 var items=ledger()
 var old=[item[0],item[1],a.equipped_grade(item[0],item[1]),a.item_rank(item[0],item[1])]
 a.enter("estate")
 if not await click(["estate","open"]):return
 if not await click(["estate","select",vault,index]):return
 if not await click(["estate","equip"]):return
 expect(a.estate_pending=="equip" and JSON.stringify(a.save_data)==before,"equip asks before swapping")
 if not await click(["estate","back"]):return
 expect(a.estate_pending=="" and JSON.stringify(a.save_data)==before,"equipment cancellation is clean")
 if not await click(["estate","equip"]):return
 if not await click(["estate","accept"]):return
 await frame()
 expect(a.equipped_grade(item[0],item[1])==item[2] and old in a.save_data.backpack,"confirmed gear swap")
 expect(ledger()==items,"UI swap conserves every item")
 saved("UI swap")
func dungeons():
 a.profile(true)
 a.auto_attack=true
 for kind in [1,2,3]:
  a.enter("dungeons")
  a.combat(kind,1)
  for tick in 3600:
   if a.result!="":break
   a._process(.05)
  if not expect(a.result=="Victory" and a.save_data.backpack.size()==kind,"victory and real loot from dungeon "+str(kind)):return
  print("Dungeon ",kind," loot ",a.save_data.backpack.back())
 expect(a.save_data.runs==[1,1,1],"one entry per dungeon")
 var bag=a.save_data.backpack
 var i=bag.find_custom(func(row):return row[2]>0)
 if not expect(i>=0,"at least one upgraded dungeon drop"):return
 await ui_swap(false,i)
 var row=bag[0]
 var old=a.equipped_grade(row[0],row[1])
 var option=[row[0],row[1],4 if old<4 else 3]
 a.save_data.vault.append(option)
 a.persist()
 await ui_swap(true,0)
 resume("equipped dungeon and storage items")
 a.choose_journey(4)
 expect(a.item_rank(0,3)==8 and a.save_data.runs==[0,0,0],"dungeon and campaign saves isolated")
func run():
 var work=OS.get_environment("GUILDFALL_QA_DIR")
 if work.is_empty():work=OS.get_user_data_dir()
 var folder=work.path_join("equip-run-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  print("Could not create a test inventory directory.")
  quit(2)
  return
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 if expect(a.has_method("equip_loot") and a.has_method("equipped_grade"),"gear API available"):
  legacy()
  safety()
  stats()
  smith()
  seed(1337)
  await dungeons()
 a.queue_free()
 await process_frame
 print("EQUIP checks=",checks," failed=",errors)
 quit(1 if errors else 0)

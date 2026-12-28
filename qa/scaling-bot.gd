extends SceneTree

# Compare the numbers shown at the smith and in the backpack with actual
# combat spawns. A fresh directory holds all legacy and upgraded test saves.
class Trial:
 extends "res://main.gd"
 var folder=""
 func save_path():
  return folder.path_join("scaling.json")
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)

var a
var checks=0
var failures=0
var battles=0

func _initialize():
 run.call_deferred()

func expect(ok,note):
 checks+=1
 if not ok:
  failures+=1
  if failures<=15:print("FAIL ",note)
 return ok

func close(actual,expected,note):
 expect(is_equal_approx(float(actual),float(expected)),"%s got %s, expected %s"%[note,actual,expected])

# Independent expectations based on the equipment specification. Level one
# has no increments. Above the threshold only four percent still contributes.
func steps(lv,rank):
 var n=lv-1.0
 var excess=maxf(0.0,n-4.0-95.0*rank/15.0)
 return n-.96*excess

func power(id,lv,rank):
 return a.POWER[id]*(1+.055*steps(lv,rank))*(1+.11*rank)

func health(id,lv,total):
 return a.HP[id]*(1+.066*steps(lv,total/3.0))*(1+.04*total)

func deploy(ids):
 a.save_data.party=ids.duplicate()
 a.enter("quests")
 a.selected_q=0
 a.combat(0,1)
 battles+=1
 expect(a.screen=="fight" and a.team.size()==ids.size(),"spawn requested lineup")
 return a.team[0]

func fitted(id,lv,weapon,head,body,feet):
 var s=a.save_data
 s.xp[id]=(lv-1)*600
 s.weapon[id]=weapon
 s.helm[id]=head
 s.armor[id]=body
 s.boots[id]=feet
 a.selected=id

func stats(id,lv,weapon,total):
 var label=str([a.NAMES[id],lv,weapon,total])
 var attack=power(id,lv,weapon)
 var hp=health(id,lv,total)
 var hero=deploy([id])
 expect(hero.id==id and a.level(id)==lv,"true level and identity "+label)
 expect(a.armor_sum(id)==total,"armor total "+label)
 close(a.base_attack(id,weapon),attack,"base attack "+label)
 close(a.base_health(id,total),hp,"base health "+label)
 close(a.combat_level(id),1.0+.5*(steps(lv,weapon)+steps(lv,total/3.0)),"combined combat level "+label)
 close(hero.power,attack,"deployed attack "+label)
 close(hero.maxhp,hp,"deployed health "+label)
 close(hero.hp,hp,"starts full "+label)
 a.selected=id
 expect(a.forge_value(0,a.forge_rank(0))==roundi(hero.power),"smith attack "+label)
 expect(a.forge_value(1,a.forge_rank(1))==roundi(hero.maxhp),"smith health "+label)
 return hero

func progression():
 a.save_data.owned=[0,1,2,3,4,5,6,7]
 a.save_data.slots=4
 for id in 8:
  for lv in [1,5,6,10,24,45,61,100]:
   var last_power=0.0
   var last_hp=0.0
   for rank in 16:
    # Old saves inherit helm and boot ranks from the body until swapped.
    fitted(id,lv,rank,-1,rank,-1)
    var unit=stats(id,lv,rank,rank*3)
    close(a.supported_steps(id,rank),steps(lv,rank),"increments "+str([id,lv,rank]))
    expect(unit.power>last_power and unit.maxhp>last_hp,"monotonic gear "+str([id,lv,rank]))
    last_power=unit.power
    last_hp=unit.maxhp
  close(a.supported_steps(id,0),7.8,"rank zero level 100")
  close(a.supported_steps(id,15),99.0,"full gear level 100")
  fitted(id,100,0,0,0,0)
  var unarmed=deploy([id])
  fitted(id,24,5,5,5,5)
  var equipped=deploy([id])
  expect(unarmed.power<equipped.power and unarmed.maxhp<equipped.maxhp,"trained chapter VI gear beats pure leveling")
  for mixed in [[15,0,0],[0,15,0],[0,0,15],[0,15,15],[1,14,15],[7,0,0],[0,0,0],[15,15,15]]:
   var total=mixed[0]+mixed[1]+mixed[2]
   var weapon=15 if total<16 else 0
   fitted(id,100,weapon,mixed[0],mixed[1],mixed[2])
   stats(id,100,weapon,total)
   close(a.supported_steps(id,total/3.0),steps(100,total/3.0),"fractional armor average "+str(mixed))

func synergy():
 var ids=[1,4,5,7]
 for id in ids:fitted(id,100,0,0,15,0)
 deploy(ids)
 for member in a.team:
  var id=member.id
  close(member.maxhp,health(id,100,15)*1.15,"party health bonus applied once")
  close(member.power,power(id,100,0)*(1.15 if id in [5,7] else 1.0),"caster bonus applied once")
  var opponent=a.mate(id,Vector2.ZERO,true)
  close(opponent.maxhp,health(id,100,15),"opponent excludes party health bonus")
  close(opponent.power,power(id,100,0),"opponent excludes caster bonus")
  a.selected=id
  expect(a.forge_value(1,a.forge_rank(1))==roundi(health(id,100,15)),"smith shows personal base health")

func smith():
 var s=a.save_data
 s.gold=100000
 for armor in [[0,0,0],[15,0,0],[14,15,2],[15,14,15]]:
  var id=0
  fitted(id,100,0,armor[0],armor[1],armor[2])
  var now=stats(id,100,0,armor[0]+armor[1]+armor[2])
  a.enter("shop")
  var next_hp=a.forge_value(1,a.forge_rank(1)+1)
  var next_attack=a.forge_value(0,1)
  a.execute(["gear",1])
  var after=deploy([id])
  var total=0
  for slot in 3:
   var rank=mini(15,armor[slot]+1)
   total+=rank
   expect(a.item_rank(id,slot+1)==rank,"mixed smith upgrade respects cap")
  close(after.maxhp,health(id,100,total),"actual armor upgrade")
  expect(roundi(after.maxhp)==next_hp and after.power==now.power,"armor preview and weapon independence")
  a.enter("shop")
  a.execute(["gear",0])
  var armed=deploy([id])
  expect(roundi(armed.power)==next_attack and armed.maxhp==after.maxhp,"weapon preview and armor independence")

func ranks(id):
 var current=[]
 for slot in 5:current.append(a.item_rank(id,slot))
 return current

func swap(from_vault,index):
 var s=a.save_data
 var row=(s.vault if from_vault else s.backpack)[index].duplicate()
 var id=row[0]
 var slot=row[1]
 var old=ranks(id)
 var expected=old.duplicate()
 expected[slot]=row[3] if row.size()>=4 else row[2]*3
 var before=deploy([id])
 # Inspect a reserve's loot while the smith still has another hero selected.
 a.selected=(id+1)%8
 var frozen=JSON.stringify(s)
 var line=a.change_line(row)
 expect(frozen==JSON.stringify(s),"comparison leaves inventory untouched")
 if not expect(a.equip_loot(from_vault,index),"valid swap "+str(row)):return
 expect(ranks(id)==expected,"other four pieces stay unchanged "+str(row))
 var returned=s.backpack.back() if from_vault else s.backpack[index]
 expect(returned[0]==id and returned[1]==slot and a.spare_rank(returned)==old[slot],"old rank conserved")
 var after=stats(id,a.level(id),expected[0],expected[1]+expected[2]+expected[3])
 if slot==4:
  var diff=(expected[4]-old[4])*(2 if id==7 else 14)
  var stat="healing" if id==7 else "skill damage"
  expect(line==("Same "+stat if diff==0 else "%+d%% base "%diff+stat),"mastery preview "+line)
  expect(before.power==after.power and before.maxhp==after.maxhp,"mastery independent from attack and HP limits")
 else:
  var change=roundi(after.power)-roundi(before.power) if slot==0 else roundi(after.maxhp)-roundi(before.maxhp)
  var label="attack" if slot==0 else "health"
  var text="Same "+label if change==0 else "%+d "%change+label
  expect(line==text,"backpack preview "+line+" versus deployed "+text)
  expect(before.maxhp==after.maxhp if slot==0 else before.power==after.power,"only the intended stat changed")
 expect(a.change_line(row).begins_with("Same "),"equal-rank preview")

func legacy():
 # No helm, boots, lock flags, or explicit item ranks on the old Journey.
 var data={"begun":true,"party":[0],"owned":[0,7],"slots":1,"xp":[59400,0,0,0,0,0,0,59400],
  "armor":[15,0,0,0,0,0,0,0],"weapon":[15,0,0,0,0,0,0,0],
  "backpack":[[0,2,0],[0,0,0],[7,1,4],[7,4,3]],"vault":[[0,3,1]]}
 var file=FileAccess.open(a.save_path(),FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()
 a.profile(false)
 stats(0,100,15,45)
 stats(7,100,0,0)
 swap(false,0)
 expect(ranks(0)==[15,15,0,15,0],"body swap preserves both inherited pieces")
 swap(false,1)
 swap(false,2)
 swap(false,3)
 swap(true,0)
 expect(ranks(0)==[0,15,0,3,0] and ranks(7)==[0,12,0,0,9],"legacy common and rare drops derive exact ranks")
 a.profile(false)
 stats(0,100,0,18)
 stats(7,100,0,12)

func replacements():
 var s=a.save_data
 s.owned=[0,1,2,3,4,5,6,7]
 for id in 8:
  fitted(id,100,0,15,0,15)
  s.talent[id]=0
  s.backpack=[[id,0,4,15,1],[id,1,0,0],[id,2,4,15],[id,3,0,1],[id,4,4,15],[id,0,0,2]]
  for i in s.backpack.size():swap(false,i)
  expect(ranks(id)==[2,0,15,1,15],"separate +0, +1 and +2 Common ranks")
  expect(a.spare_locked(s.backpack[5]) and not a.fitted_locked(id,0),"lock moved with swapped weapon")
  for i in range(s.backpack.size()-1,-1,-1):swap(false,i)
  expect(ranks(id)==[0,15,0,15,0],"reverse each comparison and restore original stats")

func run():
 var base=OS.get_environment("GUILDFALL_QA_DIR")
 if base.is_empty():base=OS.get_user_data_dir()
 var folder=base.path_join("scaling-%d-%d"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()])
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(2)
  return
 a=Trial.new()
 a.folder=folder
 root.add_child(a)
 a.set_process(false)
 progression()
 synergy()
 smith()
 legacy()
 replacements()
 a.queue_free()
 await process_frame
 print("SCALING deployments=",battles," checks=",checks," failures=",failures)
 quit(int(failures>0))

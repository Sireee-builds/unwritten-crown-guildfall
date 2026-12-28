extends SceneTree

# Every four-hero roster, with real campaign objectives and Auto combat.
# Each trial starts with a fresh in-memory profile. No XP or loot carries over.
class Campaign:
 extends "res://chronicle.gd"
 func _ready():
  muted=true
  add_child(voice_bus)
 func _process(_d):pass
 func persist():pass
 func save_path():return "user://guildfall-tests/progression-unwritten.json"

var a
var battles=0
var checks=0
var failures=0
var squads=[]
var stalled=0

func _initialize():run.call_deferred()
func check(ok,message):
 checks+=1
 if not ok:
  failures+=1
  if failures<=10:print("FAIL ",message)

func trial(ids,level,gear,chapter,roll=0):
 a.profile(false)
 var s=a.save_data
 s.starter=ids[0]
 s.slots=4
 s.owned=ids.duplicate()
 s.party=ids.duplicate()
 s.begun=true
 s.xp.fill(600*(level-1))
 for key in ["weapon","armor","talent"]:s[key].fill(gear)
 s.campaign=chapter-1
 a.auto_attack=true
 a.enter("campaign")
 seed(87918+roll*61)
 a.combat(7,chapter)
 battles+=1
 for tick in 4800:
  if a.result!="":break
  a.update_combat(.05)
 if a.result=="":
  stalled+=1
  print("Stalled wave ",a.wave," HP ",a.team.map(func(member):return roundi(member.hp))," enemies ",a.foes.map(func(foe):return roundi(foe.hp)))
 check((a.result=="Victory" and s.campaign==chapter) or (a.result=="Defeat" and s.campaign==chapter-1),"Bad resolution "+str([chapter,ids,level,gear,a.result]))
 return int(a.result=="Victory")

func sweep(level,chapter):
 var winners=[]
 var time=0.0
 for ids in squads:
  if trial(ids,level,0,chapter):winners.append(ids)
  time+=a.playtime
 print("Chapter ",chapter," level ",level," base gear: ",winners.size(),"/70 wins, mean ",snapped(time/70,.1)," s. Examples ",winners.slice(0,5))
 return winners.size()

func trained():
 var reliable_without_healer=0
 for ids in [[0,1,2,7],[0,1,3,4],[1,2,4,6],[0,2,3,5],[1,2,5,6],[0,1,4,6],[0,2,6,7],[0,1,3,5]]:
  var wins=[]
  for chapter in range(6,9):
   var victories=0
   for roll in 3:
    victories+=trial(ids,45,9,chapter,roll)
   wins.append(victories)
  print("Trained squad ",ids," Lv45 +9 wins in VI, VII, VIII of three: ",wins)
  if 7 not in ids and wins.min()>=2:reliable_without_healer+=1
 check(reliable_without_healer>=2,"At least two viable teams without Liora")

func run():
 a=Campaign.new()
 root.add_child(a)
 for i in 5:
  for j in range(i+1,6):
   for k in range(j+1,7):
    for l in range(k+1,8):squads.append([i,j,k,l])
 check(squads.size()==70,"Expected all 70 unique rosters")
 var early=sweep(1,4)
 var middle=sweep(1,5)
 var late=sweep(10,6)
 var escort=sweep(10,7)
 var finale=sweep(10,8)
 var max_level=sweep(100,8)
 check(max_level==0,"Level alone defeated Chapter VIII with unupgraded gear")
 check(early<55 and middle==0,"Untrained parties steamroll the middle chapters")
 check(late==0 and escort==0 and finale==0,"Lv10 base gear should not clear the late campaign easily")
 for chapter in range(4,9):
  var recommended=int(a.CHAPTERS[chapter-1].level)
  var rank=a.SUGGESTED_GEAR[chapter-1]
  var clears=0
  for roll in 3:clears+=trial([0,1,2,7],recommended,rank,chapter,roll)
  print("Chapter ",chapter," recommended Lv",recommended," +",rank," wins ",clears,"/3")
  check(clears>=2,"Trained party should be competitive at recommended level in "+str(chapter))
 trained()
 print("PROGRESSION battles=",battles," checks=",checks," stalled=",stalled," failures=",failures)
 a.queue_free()
 await process_frame
 quit(int(failures>0))

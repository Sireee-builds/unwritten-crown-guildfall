extends SceneTree

# Actual live encounters and mission objectives with no persistent saves.
# Compare the same four rosters, orders and crit rolls before and after forging.
class Trial:
 extends "res://chronicle.gd"
 func _ready():
  muted=true
  add_child(voice_bus)
 func persist():pass
 func save_path():return "user://guildfall-tests/no-gear-balance-profile.json"
 func _process(_d):pass

const TEAMS=[
 [[0,1,2,7],[0,0,0,0]], # Balanced first recruits.
 [[1,4,5,7],[1,2,0,2]], # Taunts, invulnerability, lightning and healing.
 [[1,2,5,6],[1,1,1,1]], # Aggressive, no tank or healer.
 [[0,1,3,4],[1,0,1,2]], # Front line and alchemy.
]
const FIGHTS=[
 ["V",7,5],["VIII",7,8],["Tower30",6,30],["Tower40",6,40],
 ["Gold10",1,10],["XP10",2,10],["Core10",3,10],
 ["Arena80",5,80],["Arena100",5,100],["Bell",8,1]
]
var game
var battles=0
var failures=0
var checks=0
var stalls=0
var table={}
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<=18:print("FAIL ",label)

func fight(fixture,party,level,gear,roll):
 game.profile(false)
 var s=game.save_data
 var ids=party[0]
 s.begun=true
 s.starter=ids[0]
 s.owned=ids.duplicate()
 s.party=ids.duplicate()
 s.slots=4
 s.tactics=[0,0,0,0,0,0,0,0]
 for n in 4:s.tactics[ids[n]]=party[1][n]
 s.xp.fill(600*(level-1))
 for key in ["armor","helm","boots","weapon","talent"]:s[key].fill(gear)
 for hero in ids:
  for slot in 5:check(game.item_rank(hero,slot)==gear,"Unexpected fitted item")
 var mode=fixture[1]
 var rank=fixture[2]
 s.campaign=rank-1 if mode==7 else 6
 s.tower=rank if mode==6 else 1
 s.arena=rank if mode==5 else 1
 game.auto_attack=true
 game.enter("campaign" if mode in [7,8] else ("arena" if mode in [5,6] else "dungeons"))
 seed(183729+roll*997)
 game.combat(mode,rank)
 check(game.mode==mode and game.screen=="fight" and game.team.size()==4,"Incorrect fixture "+str(fixture))
 battles+=1
 for step in 3600:
  if game.result!="":break
  game.update_combat(.05)
 if game.result=="":
  stalls+=1
  print("STALL ",fixture[0]," level ",level," gear ",gear," roster ",ids)
 return game.result=="Victory"

func sample(level,gear):
 var score=[]
 var lines=[]
 for fixture in FIGHTS:
  var tally=0
  var symbols=""
  var duration=0.0
  for n in TEAMS.size():
   var won=fight(fixture,TEAMS[n],level,gear,n)
   symbols+="W" if won else ("?" if game.result=="" else "-")
   if won:tally+=1
   duration+=game.playtime
  score.append(tally)
  lines.append("%s %s %.1fs"%[fixture[0],symbols,duration/TEAMS.size()])
 print("Lv",level," +",gear," | "," | ".join(lines))
 table[Vector2i(level,gear)]=score

func trained_dungeons():
 for plan in [[5,50,9],[4,55,10],[6,60,11]]:
  var fixture=FIGHTS[plan[0]]
  var wins=0
  var duration=0.0
  var symbols=""
  for n in TEAMS.size():
   var won=fight(fixture,TEAMS[n],plan[1],plan[2],n)
   if won:wins+=1
   symbols+="W" if won else ("?" if game.result=="" else "-")
   duration+=game.playtime
  print(fixture[0]," trained Lv",plan[1]," +",plan[2]," ",symbols," mean ",snapped(duration/TEAMS.size(),.1)," s")
  check(wins>=2,"Trained parties need at least two wins in "+fixture[0])

func run():
 game=Trial.new()
 root.add_child(game)
 print("Roster order: balanced, Torren/Liora sustain, aggressive, tank/alchemist. Times average all outcomes.")
 for fixture in [[100,0],[45,0],[100,15],[45,9]]:sample(fixture[0],fixture[1])
 trained_dungeons()
 for gear in [0,3]:
  var wins=0
  for n in TEAMS.size():
   if fight(FIGHTS[0],TEAMS[n],15,gear,n):wins+=1
  print("Chapter V Lv15 +",gear," ",wins,"/4")
  if gear==3:check(wins>=2,"Insufficient Chapter V wins at recommended level +3")
 for i in FIGHTS.size():
  var name=FIGHTS[i][0]
  var bare=table[Vector2i(100,0)][i]
  var forged=table[Vector2i(100,15)][i]
  check(bare<=1,"Lv100 base gear clears "+name+" too often")
  check(table[Vector2i(45,0)][i]<=1,"Lv45 base gear clears "+name+" too often")
  check(forged>=2 and forged>bare,"Max gear should provide a clear advantage at "+name)
 check(table[Vector2i(45,9)][1]>=2,"Lv45 +9 must still be viable in VIII")
 check(stalls==0,"Unresolved fights")
 print("GEAR BALANCE battles=",battles," checks=",checks," stalls=",stalls," failures=",failures)
 game.queue_free()
 await process_frame
 quit(int(failures>0))

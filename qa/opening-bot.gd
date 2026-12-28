extends SceneTree

# A fresh solo starter must be able to fund a second hire. Subsequent missions
# should reward building a party. Use real Auto actions, enemies and objectives.
const STEP=.05
const DUOS=[[0,1],[0,2],[1,4],[2,6],[3,7],[5,7]]
const SCREENS={0:"quests",1:"dungeons",5:"arena",6:"arena",7:"campaign"}

class Trial:
 extends "res://chronicle.gd"
 var walking=[0.,0.]
 var swings=[0,0]
 var skills=0

 func _ready():
  muted=true
  add_child(voice_bus)

 func _process(_dt):pass
 func save_path():return "user://guildfall-tests/no-opening-profile.json"
 func persist():pass

 func animate(unit,action,duration):
  if action in ["attack","attack1"]:swings[int(unit.id<0)]+=1
  elif unit.id>=0:skills+=1
  super.animate(unit,action,duration)

 func move_unit(unit,direction,dt,speed):
  var before=unit.p
  super.move_unit(unit,direction,dt,speed)
  # Exclude spawn approaches, collision pushes, skill teleports and dodges.
  if speed<650 and unit.get("_engaged_wave",0)==wave:
   walking[int(unit.id<0)]+=before.distance_to(unit.p)

 func tick(dt):
  for unit in team+foes:
   if unit.hp<=0 or unit.get("_engaged_wave",0)==wave:continue
   for other in (team if unit.id<0 else foes):
    if other.hp>0 and unit.p.distance_to(other.p)<=unit.reach:
     unit._engaged_wave=wave
     break
  age+=dt
  update_combat(dt)

var game
var checks=0
var failures=0
var battles=0

func _initialize():run.call_deferred()

func check(ok,message):
 checks+=1
 if not ok:
  failures+=1
  if failures<=20:print("FAIL ",message)

func fight(mode,stage,ids,level,gear,roll):
 game.profile(false)
 var s=game.save_data
 s.begun=true
 s.starter=ids[0]
 s.owned=ids.duplicate()
 s.party=ids.duplicate()
 s.slots=ids.size()
 s.tactics=[0,0,0,0,0,0,0,0]
 s.xp.fill((level-1)*600)
 for field in ["weapon","helm","armor","boots","talent"]:s[field].fill(gear)
 s.campaign=stage-1 if mode==7 else 0
 s.quests=(1<<(stage-1))-1 if mode==0 else 0
 var label=str([mode,stage,ids,level,gear,roll])
 game.selected_q=stage-1 if mode==0 else 0
 game.walking=[0.,0.]
 game.swings=[0,0]
 game.skills=0
 game.auto_attack=true
 game.enter(SCREENS[mode])
 seed(1729+roll*104729)
 game.combat(mode,stage if mode==7 else 1)
 battles+=1
 check(game.screen=="fight" and game.mode==mode and game.team.size()==ids.size(),"wrong encounter "+label)
 for i in 2400:
  if game.result!="":break
  game.tick(STEP)
 var won=game.result=="Victory"
 check(won or game.result=="Defeat","stalled "+label)
 # Defeat must leave the previous clear intact. Check rewards for each hero.
 var completed=stage-1+int(won)
 if mode==0:check(s.quests==(1<<completed)-1,"quest progress "+label)
 if mode==7:check(s.campaign==completed,"campaign progress "+label)
 if mode==5:check(s.arena==1+int(won),"arena progress "+label)
 if mode==6:check(s.tower==1+int(won),"tower progress "+label)
 if mode==1:check(s.runs[0]==1,"Gold Dungeon attempt "+label)
 check(s.gold==(game.win_gold if won else 0),"gold payout "+label)
 var hp=0.
 for unit in game.team:
  hp+=maxf(0.,unit.hp)/unit.maxhp
  check(s.xp[unit.id]==(level-1)*600+(game.win_xp if won else 0),"XP payout "+label)
 return [int(won),hp/ids.size(),game.playtime]

func solo(mode,stage):
 var wins=0
 var hp=0.
 var duration=0.
 for hero in 8:
  var result=fight(mode,stage,[hero],1,0,0)
  wins+=result[0]
  hp+=result[1]
  duration+=result[2]
  if stage==1 and mode in [0,7]:
   var label=game.NAMES[hero]+" in "+game.mission_title
   check(result[0]==1,"starter unable to clear "+label)
   check(game.swings[0]>0 and game.swings[1]>0 and game.skills>0,"missing combat actions "+label)
   check(game.walking[0]>70 and game.walking[1]>70,"standing still once in reach "+label)
 print(game.mission_title," solo Lv1 +0 ",wins,"/8, mean HP %.1f%%, %.1fs"%[hp*12.5,duration/8.])
 if stage==2:
  check(wins<=4,"untrained solo breezed through "+game.mission_title)
  return
 # Aggregate windows allow different clear times, healing and evasions.
 var seconds=duration/8.
 var remaining=hp/8.
 if mode in [0,7]:
  check(seconds>=11 and seconds<=38 and remaining>.25 and remaining<.88,"opening difficulty "+game.mission_title)
 elif mode in [5,6]:
  check(wins>=6 and seconds>=6 and seconds<=30 and remaining<.96,"arena difficulty "+game.mission_title)
 else:
  check(wins>=4 and seconds>=12 and seconds<=66 and remaining<.9,"Gold Dungeon difficulty")

func duos(mode,stage,level,gear):
 var wins=0
 var first_pair=0
 for ids in DUOS:
  for roll in 2:
   var result=fight(mode,stage,ids,level,gear,roll)
   wins+=result[0]
   if ids==DUOS[0]:first_pair+=result[0]
 var total=DUOS.size()*2
 print(game.mission_title," pairs Lv",level," +",gear," ",wins,"/",total)
 check(wins*2>=total and first_pair>0,"trained pairs or Halla and Garrick blocked in "+game.mission_title)

func run():
 game=Trial.new()
 root.add_child(game)
 for mode in [0,7,5,6,1]:solo(mode,1)
 for mode in [0,7]:
  solo(mode,2)
  duos(mode,2,3,0)
 duos(7,3,5,1)
 duos(0,3,10,2)
 print("OPENING battles=",battles," checks=",checks," failures=",failures)
 game.queue_free()
 await process_frame
 quit(int(failures>0))

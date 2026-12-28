extends SceneTree

# Simulate the same combat loop as the campaign, without menus or disk saves.
class Trial:
 extends "res://main.gd"
 func save_path():return "user://guildfall-tests/no-brain-profile.json"
 func persist():pass
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
 func _process(_delta):pass

var a
var checks=0
var failed=0
var battles=0
var dt=.05

func _initialize():run.call_deferred()

func check(ok,msg):
 checks+=1
 if not ok:
  failed+=1
  if failed<27:print("FAIL ",msg)

func prepare(ids,mode=0,rank=1,level=1,gear=0,stance=0):
 a.profile(false)
 var s=a.save_data
 s.party=ids.duplicate()
 s.owned=ids.duplicate()
 s.slots=ids.size()
 s.starter=ids[0]
 s.begun=true
 s.tactics=[stance,stance,stance,stance,stance,stance,stance,stance]
 s.xp.fill((level-1)*600)
 for key in ["armor","weapon","talent"]:s[key].fill(gear)
 s.campaign=rank-1 if mode==7 else 0
 a.enter("campaign" if mode==7 else "quests")
 a.auto_attack=true
 a.selected_q=0
 a.combat(mode,rank)

func play():
 battles+=1
 for step in 2400:
  if a.result!="":break
  a.update_combat(dt)
 check(a.result!="","Stalled encounter "+str([a.mode,a.tier,a.practice_roster]))
 return a.result=="Victory"

func paired():
 for index in a.PAIRS.size():
  var pair=a.PAIRS[index]
  var name=pair[2]
  prepare([pair[0]])
  check(not a.paired_skill(),name+" unavailable solo")
  prepare([pair[0],pair[1]])
  a.auto_attack=false
  var lead=a.team[0]
  var partner=a.team[1]
  var target=a.foes[0]
  target.hp=10000
  target.maxhp=10000
  target.cast=.35
  var origin=target.p
  a.paused=true
  check(not a.paired_skill(),name+" pause")
  a.paused=false
  partner.hp=0
  check(not a.paired_skill(),name+" requires living partner")
  partner.hp=partner.maxhp
  partner.freeze=1
  check(not a.paired_skill(),name+" frozen partner")
  partner.freeze=0
  lead.hp*=.5
  lead.dot=1
  check(not a.paired_skill(true),name+" Auto off")
  check(a.pair_choice()==index and a.paired_skill(),name+" manual trigger")
  check(lead.act=="ultimate" and partner.act=="ultimate",name+" poses")
  check(a.pair_used and not a.paired_skill(),name+" charge spent")
  check(target.hp<10000,name+" damage")
  match index:
   0:check(target.dot>0 and target.tick>0,name+" burn")
   1:check(lead.guard>0 and partner.guard>0 and target.freeze>0 and target.cast<=0,name+" protected interrupt")
   2:check(target.hp<9550 and a.foes[1].hp==a.foes[1].maxhp,name+" isolated burst")
   3:check(lead.hp>lead.maxhp*.75 and lead.dot<=0,name+" heal and cleanse")
   4:check(target.p.distance_to(origin)>60 and target.freeze>0 and target.cast<=0,name+" knockback and stun")
  for spark in a.sparks:check(a.art.fx.has(spark[0]),name+" missing art "+spark[0])
  for f in a.foes:f.hp=0
  for step in 23:a.update_combat(dt)
  check(a.wave==2 and not a.pair_used and a.pair_choice()==index,name+" restored next wave")
  a.auto_attack=true
  a.foes[0].hp=200000
  a.foes[0].maxhp=200000
  for step in 150:
   a.update_combat(dt)
   if a.pair_used:break
  check(a.pair_used,name+" activated on Auto")
  check(a.playtime-a.wave_started>=1.0,name+" manual window")
 prepare([0,3,5,7])
 check(a.pair_choice()==0,"Lead selects pair")
 a.switch_to(3)
 check(a.pair_choice()==3 and a.paired_skill(),"Switch selects other pair")
 a.switch_to(0)
 check(a.pair_choice()<0 and not a.paired_skill(),"No second charge by switching")
 print("Paired actions tested ",a.PAIRS.size())

func controls():
 prepare([0,1,3,4])
 a.auto_attack=false
 a.switch_to(1)
 check(a.pair_choice()==4,"Switch from Halla to Garrick selects Shatter over two other compatible pairs")
 a.queue_redraw()
 await process_frame
 await process_frame
 var found=false
 for button in a.buttons:
  if button[1]!=["pair"]:continue
  found=true
  var rect=button[0]
  check(Rect2(0,0,1600,900).encloses(rect) and rect.size.y>=40,"Pair button size")
  for item in a.buttons:
   if item[1]!=["pair"]:check(not item[0].intersects(rect),"Pair overlaps "+str(item[1]))
  a.tap(rect.get_center())
  break
 check(found and a.pair_used,"Fight button spends charge with Auto off")
 prepare([2,6])
 a.auto_attack=false
 var key=InputEventKey.new()
 key.keycode=KEY_T
 key.pressed=true
 a._input(key)
 check(a.pair_used,"T key spends paired ability")

func decisions():
 prepare([1,2,5])
 var hero=a.team[0]
 var near=a.foes[0]
 var weak=a.foes[1]
 near.p=hero.p+Vector2(110,0)
 weak.p=hero.p+Vector2(318,0)
 weak.hp=weak.maxhp*.1
 hero.stance=1
 check(a.hero_target(hero)==weak,"Aggressive pursues a vulnerable target")
 hero.stance=2
 check(a.hero_target(hero)==near,"Cautious prioritizes a close threat")
 weak.taunt=2
 check(a.hero_target(hero)==weak,"Taunt handled")
 a.battle_tap(near.p-Vector2(0,65))
 check(a.hero_target(hero)==near,"Manual focus wins")
 weak.taunt=0
 near.cast=.52
 hero.mind=0
 a.auto_skill(hero,near)
 check(near.cast==0 and near.freeze>0 and hero.skills[1]>0,"Interrupt before an ultimate")
 var cd=hero.skills[1]
 hero.anim=0
 a.skill(hero,1)
 check(hero.skills[1]==cd and hero.anim==0,"Respects skill cooldown")
 prepare([2],0,1,1,0,2)
 hero=a.team[0]
 near=a.foes[0]
 near.p=hero.p+Vector2(137,0)
 hero.cool=.55
 hero.mind=.55
 var gap=hero.p.distance_to(near.p)
 a.controlled_step(hero,.08)
 check(hero.stance==2 and hero.p.distance_to(near.p)>gap,"Cautious ranger kites")
 prepare([0],0)
 hero=a.team[0]
 near=a.foes[0]
 near.p=hero.p+Vector2(102,0)
 near.cast=.34
 near.aim=hero.p
 a.auto_attack=false
 var origin=hero.p
 for i in 4:a.update_combat(dt)
 check(hero.p==origin and hero.dodges==0 and not a.pair_used,"Manual hero never evades without input")
 a.auto_attack=true
 for i in 6:a.update_combat(dt)
 check(hero.dodges==1 and hero.hp==hero.maxhp and hero.p!=origin,"Auto evades locked impact")
 check(a.dodge_cd>0 and hero.evade_cd>0,"Dodge consumes cooldown")
 prepare([2])
 hero=a.team[0]
 near=a.foes[0]
 near.p=hero.p+Vector2(305,0)
 near.evade_cd=0
 near.cool=1
 a.auto_attack=false
 a.skill(hero,1)
 check(not a.inbound.is_empty() and near.hp==near.maxhp,"Arrow travels before impact")
 var origin_foe=near.p
 for i in 10:a.update_combat(dt)
 check(near.dodges==1 and near.hp==near.maxhp and near.freeze==0 and near.p!=origin_foe,"Monster dodges arrow and control effect")
 hero.skills[1]=0
 hero.anim=0
 near.p=hero.p+Vector2(305,0)
 near.cool=1
 a.skill(hero,1)
 for i in 8:a.update_combat(dt)
 check(near.dodges==1 and near.freeze>0 and near.hp<near.maxhp,"Second arrow punishes expended dodge")
 prepare([2,5],0,1,1,4)
 hero=a.team[0]
 var mirror=a.mate(2,Vector2(900,512),true)
 var old=hero.hp
 var old_enemy=mirror.hp
 a.hurt(hero,100)
 a.hurt(mirror,100)
 check(old-hero.hp==96 and old_enemy-mirror.hp==100,"Armor set affects allied hero only")
 var ranged=a.mate(5,Vector2(632,501),true)
 ranged.cool=1
 a.foes=[ranged]
 gap=ranged.p.distance_to(hero.p)
 a.dt_now=.06
 a.think(ranged,true)
 check(ranged.p.distance_to(hero.p)>gap,"Enemy mage repositions between casts")
 print("Targeting, avoidance, reaction, kiting, manual control and defense checked")

func starter_runs():
 var wins=0
 for mode in [0,7]:
  for id in 8:
   for style in 3:
    for i in 3:
     seed(93252+id*139+i)
     prepare([id],mode,1,1,0,style)
     var ok=play()
     if ok:wins+=1
     check(ok,"Starter "+str([id,style,mode])+" defeated")
 print("Free starter Auto wins ",wins,"/144 across three tactics")

func difficulty():
 var party=[0,1,2,7]
 for setup in [[1,0],[10,0],[20,3],[30,6],[45,0],[45,9],[60,15]]:
  var summary=[]
  for rank in range(1,9):
   var wins=0
   var duration=0.0
   for i in 3:
    seed(8493+17*i)
    prepare(party,7,rank,setup[0],setup[1])
    if play():wins+=1
    duration+=a.playtime
   summary.append(str(wins,"/",snapped(duration/3,.1),"s"))
   if setup[0]>=45 and setup[1]>=9:check(wins==3,"Trained squad cannot clear "+str(rank))
   if setup==[10,0] and rank>=7:check(wins==0,"Untrained squad cleared late chapter "+str(rank))
   if setup==[45,0] and rank==8:check(wins==0,"Finale needs no gear")
  print("Chapter 1–8 wins of 3 / mean duration (level, rank) ",setup," ",summary)

func run():
 a=Trial.new()
 root.add_child(a)
 seed(12345)
 paired()
 await controls()
 decisions()
 starter_runs()
 difficulty()
 print("RESULT brain checks=",checks," battles=",battles," failures=",failed)
 a.queue_free()
 await process_frame
 quit(1 if failed else 0)

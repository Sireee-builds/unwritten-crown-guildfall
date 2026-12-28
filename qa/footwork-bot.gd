extends SceneTree

# Observe real combat steps. No profile, preferences or snapshots are written.
class Trial:
 extends "res://chronicle.gd"
 func save_path():return "user://guildfall-tests/unused-footwork.json"
 func persist():pass
 func _ready():
  add_child(voice_bus)
  muted=true

var game
var errors=0
var checks=0
var bouts=0
var steps=0
var tracks=[]
var escaped=[]
var basic_users={}
var skill_users={}

func _initialize():run.call_deferred()

func expect(ok,why):
 checks+=1
 if not ok:
  errors+=1
  if errors<=24:print("FAIL ",why)

func prepare(party,mode=4,rank=1,opponent=4):
 bouts+=1
 seed(11317+97*bouts)
 game.profile(false)
 var s=game.save_data
 s.starter=party[0]
 s.owned=party.duplicate()
 s.party=party.duplicate()
 s.slots=party.size()
 s.begun=true
 game.auto_attack=true
 game.practice_party=true
 game.opponent=opponent
 game.selected_q=rank-1 if mode==0 else 0
 game.enter("quests" if mode==0 else "arena")
 game.combat(mode,rank)
 tracks.clear()
 escaped.clear()
 expect(game.screen=="fight" and game.mode==mode,"Could not start bout "+str(bouts))

func watch(actor,target):
 var record={"actor":actor,"target":target,"recovery":0.0,"sideways":0.0,"basic":false,"cast":false,"skill":false,"walk":0.0}
 tracks.append(record)
 return record

func step(dt):
 steps+=1
 for t in tracks:
  var unit=t.actor
  t.from=unit.p
  t.offset=t.target.p-unit.p
  t.recovering=unit.cool>0 and unit.cast<=0 and unit.freeze<=0
  t.rolling=unit.evade_t>0 or (is_same(unit,game.team[game.active]) and game.dodge_cd>2.12)
  t.dodges=unit.dodges
  t.timers=unit.skills.duplicate()
 game.age+=dt
 game.update_combat(dt)
 for unit in game.team+game.foes:
  # The normal walk bounds start at 134. Ally separation is clamped at 130.
  if not unit.p.is_finite() or unit.p.x<130 or unit.p.x>1360 or unit.p.y<game.floor_limit() or unit.p.y>682:
   if escaped.is_empty():escaped.append([unit.id,unit.kind,unit.p])
 for t in tracks:
  var unit=t.actor
  if unit.id>=0:
   if unit.act=="attack" and unit.anim>0:
    t.basic=true
    basic_users[unit.id]=true
   for j in 4:
    if unit.skills[j]>t.timers[j]:
     t.skill=true
     skill_users[unit.id]=true
  elif unit.cast>0:t.cast=true
  if unit.hp<=0 or t.target.hp<=0 or not unit.walk:continue
  var delta=unit.p-t.from
  # Exclude rolls, leaps, teleports, knockback and contact separation.
  if t.rolling or unit.evade_t>0 or unit.dodges!=t.dodges or delta.length()>dt*400.0:continue
  t.walk+=delta.length()
  if not t.recovering or t.offset.length()>unit.reach:continue
  var heading=t.offset.normalized()
  var lateral=absf(heading.cross(delta))
  t.sideways+=lateral
  # Ordinary pursuit alone must never pass the recovery movement check.
  t.recovery+=maxf(lateral,-heading.dot(delta))

func simulate(seconds,dt=.03333333):
 for i in ceili(seconds/dt):
  if game.result!="":break
  step(dt)
 expect(escaped.is_empty(),"Outside battlefield, mode "+str(game.mode)+" "+str(escaped))

func mirrors():
 var friendly=[]
 var hostile=[]
 for id in 8:
  # A real spar from the normal starting positions. No winner or exact
  # timing is prescribed. Both sides must engage and use their normal kit.
  prepare([id],4,1,id)
  var hero=game.team[0]
  var rival=game.foes[0]
  var p=watch(hero,rival)
  var q=watch(rival,hero)
  simulate(14.0,.05 if id%2 else 1.0/30)
  expect(p.basic or p.skill,game.NAMES[id]+" did not engage on Auto")
  expect(q.basic or q.skill,game.NAMES[id]+" did not engage as an opponent")
  # Isolate ordinary recovery at several positions in reach. Both heroes
  # begin with their skills cooling down so a teleport cannot mask a stall.
  # Continue long enough for both to return to basic attacks.
  var own=0.0
  var other=0.0
  var hits=[false,false]
  for origin in [Vector2(704,496),Vector2(138,294),Vector2(1356,678)]:
   prepare([id],4,1,id)
   hero=game.team[0]
   rival=game.foes[0]
   var side=-1 if origin.x>1000 else 1
   hero.p=origin
   rival.p=origin+Vector2(side*hero.reach*.72,0)
   for actor in [hero,rival]:
    actor.cool=1.25
    actor.skills.fill(5.0)
   p=watch(hero,rival)
   q=watch(rival,hero)
   simulate(4.0,1.0/30)
   own+=p.recovery
   other+=q.recovery
   hits[0]=hits[0] or p.basic
   hits[1]=hits[1] or q.basic
  friendly.append(roundi(own))
  hostile.append(roundi(other))
  expect(own>5,game.NAMES[id]+" never maneuvered in reach on Auto")
  expect(other>5,game.NAMES[id]+" never maneuvered in reach as a practice opponent")
  expect(hits[0] and hits[1],game.NAMES[id]+" footwork prevented basic attacks")
 expect(basic_users.size()==8,"Not all eight fighters resumed basic attacks")
 expect(skill_users.size()>=6,"Ordinary sparring no longer uses skills")
 print("Practice recovery pixels by hero ",friendly," and opponent ",hostile)

func monsters():
 # No orders to the hero: the only opportunities to reposition are generated
 # by the melee and ranged monsters' own swings, windups and cooldowns.
 for setup in [[0,1,"field_hound"],[0,2,"orc_shaman"],[6,1,"dusk_knight"],[6,2,"tempest_lich"]]:
  prepare([4],setup[0],setup[1])
  game.toggle_auto()
  var found=game.foes.filter(func(f):return f.kind==setup[2])
  expect(not found.is_empty(),"Missing monster "+setup[2])
  if found.is_empty():continue
  var monster=found[0]
  var hero=game.team[0]
  var start=hero.p
  monster.p=start+Vector2(monster.reach*.72,0)
  var tracked=watch(monster,hero)
  simulate(7.0)
  expect(tracked.cast,monster.kind+" never started a real attack")
  expect(tracked.recovery>3,monster.kind+" stood still between attacks")
  expect(hero.p==start and hero.dodges==0 and hero.skills.max()==0,"Manual defender acted without input")
  print(monster.kind," recovery ",roundi(tracked.recovery)," px, lateral ",roundi(tracked.sideways))

func spread():
 prepare([2,3,5,7],4,1,4)
 var rival=game.foes[0]
 rival.p=Vector2(935,508)
 var initial=0.0
 var widest=0.0
 for id in game.team.size():
  var ally=game.team[id]
  ally.p=Vector2(662,445+id*42)
  ally.cool=1.3
  ally.skills.fill(4.0)
  watch(ally,rival)
 initial=game.team.front().p.distance_to(game.team.back().p)
 for i in 90:
  if game.result!="":break
  step(1.0/30)
  for unit in game.team:
   for friend in game.team:widest=maxf(widest,unit.p.distance_to(friend.p))
 var mobile=tracks.slice(1).filter(func(t):return t.recovery>3).size()
 expect(escaped.is_empty(),"Formation left arena")
 expect(widest>initial+40,"Ranged allies stayed clumped")
 expect(mobile>=2,"Companions were only pushed apart by contact")
 print("Formation width ",roundi(initial)," to ",roundi(widest),", moving companions ",mobile)

func manual():
 prepare([0],0)
 var hero=game.team[0]
 var enemy=game.foes[0]
 enemy.p=hero.p+Vector2(123,0)
 hero.cool=2.0
 hero.mind=2.0
 game.toggle_auto()
 var start=hero.p
 simulate(.65)
 expect(hero.p==start and not hero.walk,"Auto off should stop nearby footwork")
 game.battle_tap(Vector2(150,643))
 simulate(.45)
 expect(hero.p.x<start.x-50,"Manual ground order did not override positioning")
 game.toggle_auto()
 var destination=Vector2(157,342)
 game.battle_tap(destination)
 var gap=hero.p.distance_to(destination)
 simulate(.4)
 expect(hero.p.distance_to(destination)<gap-50,"Auto ignored a ground order")
 game.paused=true
 var positions=(game.team+game.foes).map(func(f):return f.p)
 simulate(.7)
 expect((game.team+game.foes).map(func(f):return f.p)==positions,"Paused actors moved")
 game.paused=false
 game.toggle_auto()
 game.battle_tap(enemy.p-Vector2(0,65))
 var order=watch(hero,enemy)
 simulate(5.0)
 expect(order.basic and not order.skill,"Manual target order must chase and use only basic attacks")
 expect(not game.auto_attack,"Manual target silently enabled Auto")
 prepare([0,5],4,1,4)
 game.toggle_auto()
 game.switch_to(1)
 var caster=game.team[1]
 start=caster.p
 simulate(.9)
 expect(caster.p==start and caster.skills.max()==0,"Switching hero reactivated Auto footwork")

func run():
 game=Trial.new()
 root.add_child(game)
 game.set_process(false)
 mirrors()
 monsters()
 spread()
 manual()
 game.queue_free()
 await process_frame
 print("FOOTWORK bouts=",bouts," steps=",steps," checks=",checks," failures=",errors)
 quit(int(errors>0))

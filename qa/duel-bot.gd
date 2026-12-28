extends SceneTree

# Run from the repository root with node run-tests.cjs.
# Exercise the stand-alone battle and the live story input routes in memory.
class Story:
 extends "res://main.gd"
 func _ready():
  muted=true
  add_child(voice_bus)
  profile(false)
  screen="title"
 func persist():pass
 func save_path():return "user://qa-duel-no-save/no-story-profile.json"

class Trial:
 extends "res://oath_battle.gd"
 var hits_for={}
 var skipped=[]
 var attempts=0
 var raw_damage=0
 var damage_after_floor=0
 var reached_floor=-1.0
 var heals=0
 var attacks=0
 var impacts=0
 var player_orders=0
 var manual=false
 var unready=[]
 var persist_count=0
 var trace=[]
 var ultra_casts=[0,0,0,0]
 var manual_casts=[0,0,0,0]
 func _ready():
  muted=true
  add_child(voice_bus)
  save_data={"test":true}
 func persist():
  persist_count+=1
 func save_path():
  return "user://qa-duel-no-save/nonexistent.json"
 func launch_action(slot,idx):
  var move=ROTATION[slot][idx]
  var unit=oath_party[slot]
  attempts+=1
  var prior=unit.move
  var phase=unit.phase
  var q=unit.charge
  super.launch_action(slot,idx)
  if unit.phase<=phase:
   skipped.append("%.3f s %d %s blocked by %s %.3fs" % [duel_t,slot,move,prior,phase])
   return
  if unit.move==KIT[ORDER[slot]][3]:ultra_casts[slot]+=1
  if manual:manual_casts[slot]+=1
  if idx==3 and not manual and unit.charge<q and q<.99:unready.append("%.3f s %d %s charge=%.3f"%[duel_t,slot,move,q])
  if duel_t<12.0:trace.append("%05.2f  (%d) %s after %s" % [duel_t,slot,move,prior])
 func issue_order(slot):
  var before=allies_cast
  manual=true
  super.issue_order(slot)
  manual=false
  if allies_cast!=before:player_orders+=1
 func oath_hit(j):
  var act=oath_party[j].move
  var previous=crown_hp
  super.oath_hit(j)
  hits_for[act]=1+hits_for.get(act,0)
  if act=="attack":attacks+=1
  if act in ["mend","circle_of_light","dawnlight"]:heals+=1
  raw_damage+=previous-crown_hp
  if previous<=1 and crown_hp==1 and act not in ["mend","circle_of_light","dawnlight","smoke","shield_wall","lions_bastion","challenge"]:damage_after_floor+=1
  if crown_hp<=1 and reached_floor<0:reached_floor=duel_t
 func crown_impact():
  impacts+=1
  super.crown_impact()

var checks=0
var fails=0
func _initialize():
 run.call_deferred()
func expect(v,label):
 checks+=1
 if not v:
  fails+=1
  if fails<18:print("FAIL ",label)
func fresh():
 var a=Trial.new()
 root.add_child(a)
 a.setup_oath()
 return a
func hp(a):
 return a.oath_party.map(func(u):return int(u.hp))
func q(a):
 return a.oath_party.map(func(u):return roundi(100*u.charge))
func advance(a,length,dt):
 var target=a.duel_t+length
 while target-a.duel_t>.00001:a.oath_step(minf(dt,target-a.duel_t))
func run():
 seed(115)
 unit_tests()
 for dt in [1.0/60,1.0/30,.04,1.0/120]:
  simulate(dt,-1,dt==1.0/60 or dt==.04)
 for mode in [0,1,2,3,4]:simulate(1.0/60,mode,mode==4)
 for path in ["playing","paused","full"]:await story(path)
 print("Duel QA assertions=",checks," failures=",fails)
 await process_frame
 quit(1 if fails else 0)

func key(a,code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 a._input(e)

func click(a,point,twice=false):
 var e=InputEventMouseButton.new()
 e.position=point
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 e.double_click=twice
 a._input(e)

func draw_scene(a):
 a.queue_redraw()
 await process_frame
 await process_frame

func check_story(a,beat):
 expect(a.screen=="intro" and a.oath_beat==beat,"story beat "+str(beat))
 var before=[a.oath_time,a.oath_reveal,a.duel_freeze,a.duel_t]
 key(a,KEY_ESCAPE)
 a.execute(["skip_intro"])
 if beat!=3:a.execute(["skip_battle"])
 if beat<9:a.end_intro()
 expect(a.screen=="intro" and a.oath_beat==beat and before==[a.oath_time,a.oath_reveal,a.duel_freeze,a.duel_t],"Escape and stale controls cannot bypass beat "+str(beat))

func full_minute(a):
 # Use the production update loop at 60 Hz, without modifying either clock.
 # Set GUILDFALL_DUEL_REALTIME=1 to pace this check over a wall-clock minute.
 var wall=OS.get_environment("GUILDFALL_DUEL_REALTIME")=="1"
 var start=Time.get_ticks_usec()
 for frame in 3600:
  if a.oath_beat!=3:break
  a._process(1.0/60.0)
  if (frame+1)%60==0:
   var elapsed=(frame+1)/60.0
   expect(absf(a.duel_t-elapsed)<.001,"uninterrupted combat at "+str(elapsed))
   if elapsed<60:expect(a.oath_beat==3,"combat ended early")
   if wall:
    var left=elapsed-(Time.get_ticks_usec()-start)/1000000.0
    if left>0:await create_timer(left).timeout
  if frame in [600,1800,3300]:
   await draw_scene(a)
   check_story(a,3)
 # Some frame intervals leave the clock within machine precision of 60.
 if a.oath_beat==3:a._process(1.0/60.0)
 expect(a.oath_beat==4 and absf(a.duel_t-60.0)<.001 and a.crown_cast==25,"real minute includes all 25 boss spells before defeat")
 print("FULL OATH seconds=",a.duel_t," boss casts=",a.crown_cast," wall seconds=",(Time.get_ticks_usec()-start)/1000000.0)

func story(path):
 var a=Story.new()
 root.add_child(a)
 a.set_process(false)
 a.execute(["new_game"])
 a.execute(["begin_journey"])
 var baseline=a.save_data.duplicate(true)
 baseline.erase("intro_beat")
 for beat in 10:
  if a.screen!="intro" or a.oath_beat!=beat:
   expect(false,"missing story beat "+str(beat)+" on "+path)
   a.queue_free()
   return
  check_story(a,beat)
  var cue=a.oath_lines[beat]
  if beat!=3:a.intro_update(.4)
  await draw_scene(a)
  var skip=a.buttons.filter(func(b):return b[1]==["skip_battle"])
  expect(skip.size()==int(beat==3),"skip available only in combat")
  if beat==3:
   key(a,KEY_ENTER)
   click(a,Vector2(800,450))
   expect(a.oath_beat==3 and not a.duel_freeze,"normal dialogue inputs do not skip battle")
   if path=="full":
    await full_minute(a)
   else:
    a.intro_update(1.0)
    if path=="paused":
     key(a,KEY_SPACE)
     check_story(a,3)
     a.intro_update(2.0)
     expect(a.duel_freeze and a.duel_t<1.01,"pause freezes duel")
     await draw_scene(a)
    if skip.size()==1:
     var point=skip[0][0].get_center()
     click(a,point)
     expect(a.screen=="intro" and a.oath_beat==4,"Skip Battle enters the defeat scene while "+path)
     click(a,point,true)
     a.execute(["skip_battle"])
     expect(a.oath_beat==4 and not a.oath_reveal,"double click cannot dismiss defeat")
     expect(a.duel_t<1.01,"skip avoids simulating unseen attacks")
   continue
  check_story(a,beat)
  if beat in [5,7]:
   expect(cue.size()==2,"expected collapse or rescue animation")
   key(a,KEY_ENTER)
   key(a,KEY_SPACE)
   click(a,Vector2(800,450))
   a.execute(["next_line"])
   expect(a.oath_beat==beat,"animation cannot be advanced manually")
   a.intro_update(cue[0]-.41)
   expect(a.oath_beat==beat,"mandatory animation reaches its last frame")
   a.intro_update(.02)
   continue
  if beat==4:expect(cue[4]==8,"Necromancer delivers the defeat")
  if beat==6:expect(cue[4]==9,"Archmage rescues the guild")
  if beat==8:expect(cue[4]==a.oath_starter,"chosen hero wakes up")
  if beat==9:expect(cue[4]==9 and cue[3].contains("Willowbrook"),"Archmage introduces the village")
  var mode=beat%3
  if mode==0:click(a,Vector2(800,770))
  else:key(a,KEY_SPACE if mode==1 else KEY_ENTER)
  expect(a.screen=="intro" and a.oath_reveal and a.oath_beat==beat,"first input reveals one line")
  a.intro_update(.25)
  if mode==0:click(a,Vector2(800,770))
  else:key(a,KEY_SPACE if mode==1 else KEY_ENTER)
  if beat<9:expect(a.oath_beat==beat+1,"second input advances exactly one cue")
 expect(a.screen=="village" and a.save_data==baseline,"finished once with untouched party and no intro marker")
 a.execute(["skip_battle"])
 expect(a.screen=="village" and a.save_data==baseline,"stale combat action after arrival")
 print("Prologue from opening to Willowbrook, path=",path)
 a.queue_free()
 await process_frame
func unit_tests():
 var a=fresh()
 expect(a.oath_party.size()==4 and hp(a)==a.OPENING_HP,"initial hp")
 expect(q(a)==[42,76,18,92] and a.rally==0 and a.duel_t==0 and a.crown_hp==a.MAX_CROWN,"initial charge and boss hp")
 a.issue_order(4)
 a.issue_order(-1)
 expect(a.rally==0,"out of bounds")
 a.duel_freeze=true
 a.issue_order(1)
 expect(a.rally==0,"paused rally")
 a.duel_freeze=false
 a.issue_order(1)
 expect(a.rally==1 and a.allies_cast==0,"uncharged rally")
 a.oath_party[1].charge=1
 a.issue_order(1)
 expect(a.oath_party[1].move==a.KIT[a.ORDER[1]][3] and a.oath_party[1].charge==0,"charged manual order")
 advance(a,.74,.01)
 print("Manual slot 1 ultimate cast ",a.oath_party[1].move," hits=",a.hits_for," boss=",a.crown_hp)
 expect(a.oath_party[1].hit and a.hits_for.get(a.KIT[a.ORDER[1]][3],0)==1,"ultimate landed")
 a.setup_oath()
 expect(a.crown_hp==a.MAX_CROWN and a.duel_t==0 and a.crown_cast==0 and a.allies_cast==0 and q(a)==[42,76,18,92],"replay reset")
 # Exercise a normal attack after the shield stance and after a completed action.
 a.duel_t=60.0
 for j in 4:
  var test=fresh()
  test.duel_t=60
  test.oath_party[j].charge=1
  test.issue_order(j)
  var expected=test.KIT[test.ORDER[j]][3]
  expect(test.oath_party[j].move==expected,"ultimate expected "+expected+" received "+test.oath_party[j].move)
  var old_uses=test.player_orders
  test.issue_order(j)
  expect(test.player_orders==old_uses and test.oath_party[j].charge==0,"double-cast on input")
  advance(test,1.54,.02)
  expect(test.hits_for.get(expected,0)==1,"isolated hit missing "+expected)
  test.queue_free()
 a.launch_action(0,4)
 advance(a,1.42,.02)
 expect(a.oath_party[0].move=="" and a.oath_party[0].guard>0,"stance guard active after animation")
 var c=a.crown_hp
 a.launch_action(0,2)
 advance(a,.46,.02)
 expect(a.crown_hp==c,"no early hit")
 advance(a,.06,.02)
 expect(a.crown_hp==c-372 and a.strike_counts==1,"rallied attack after stance")
 advance(a,.61,.02)
 expect(a.crown_hp==c-372 and a.oath_party[0].move=="","no repeat damage")
 a.issue_order(2)
 a.launch_action(0,2)
 advance(a,1.11,.02)
 expect(a.crown_hp==c-660,"non-rallied basic")
 print("Manual attack after shield stance passed for primary and non-rallied heroes, boss=",a.crown_hp)
 a.queue_free()
func simulate(dt,mode,verbose):
 var a=fresh()
 if mode>=0 and mode<4:a.issue_order(mode)
 var next_snapshot=0
 var next_order=0.0
 var lowest=a.OPENING_HP.duplicate()
 var death_at=-1.0
 var first_hp=a.MAX_CROWN
 var valid=true
 print("-- dt=%.5f rally=%d --"%[dt,mode])
 while a.duel_t<59.99999:
  if mode==4 and a.duel_t>=next_order:
   for j in 4:
    if a.oath_party[j].charge>=.99 and a.oath_party[j].phase<=0:a.issue_order(j)
   next_order+=.1
  a.oath_step(minf(dt,60-a.duel_t))
  var h=hp(a)
  for j in 4:
   var u=a.oath_party[j]
   lowest[j]=mini(lowest[j],h[j])
   if u.hp<=0 and death_at<0:death_at=a.duel_t
   if not (u.hp>=0 and u.hp<=u.maxhp and u.p.is_finite() and u.charge>=0 and u.charge<=1.00001):valid=false
  if a.crown_hp<1 or a.crown_hp>a.MAX_CROWN:valid=false
  if a.duel_t+.000001>=next_snapshot:
   if verbose:print("%06.2f  hp="%a.duel_t,h,"  charge%=",q(a),"  sovereign=",int(a.crown_hp),"  attacks=",a.attacks,"  casts=",a.allies_cast,"/",a.crown_cast)
   next_snapshot+=3
  first_hp=minf(first_hp,a.crown_hp)
 if mode==-1:
  expect(a.skipped.is_empty(),"skipped script move "+str(a.skipped))
  expect(a.hits_for.get("circle_of_light",0)==5,"healing count varies by fps")
 expect(a.unready.is_empty(),"undercharged scripted spend "+str(a.unready))
 expect(valid,"hp, position and charge bounds")
 expect(absf(60.0-a.duel_t)<.00002,"duel duration")
 expect(a.crown_cast==25 and a.impacts==25,"encounter boss spells and impacts")
 expect(a.attacks>0 and a.heals>0,"basic and healing actions")
 expect(a.persist_count==0 and a.save_data=={"test":true},"save data touched")
 print("HP low=",lowest," death=",death_at," end=",hp(a)," boss end=",a.crown_hp," min=",first_hp," at floor=",snapped(a.reached_floor,.01)," lost hits=",a.damage_after_floor)
 print("Moves attempted=",a.attempts," skipped=",a.skipped.size()," landed=",a.strike_counts," heals=",a.heals," ultimates=",a.ultra_casts," manual=",a.manual_casts," early=",a.unready.size()," boss impacts=",a.impacts)
 if verbose:
  print("Hits by move ",a.hits_for)
  print("Skipped ",a.skipped)
  print("Unready ",a.unready)
  if dt==1.0/60 and mode==-1:print("Opening rotation\n","\n".join(a.trace))
 a.queue_free()

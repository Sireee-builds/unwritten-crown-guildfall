extends "res://orders.gd"

var journal_pick=0
var journal_origin="ledger"
var battle_entries=[]
var notes_changed=false

func profile(test):
 super.profile(test)
 if not save_data.get("journal") is Dictionary:save_data.journal={}
 for key in save_data.journal.keys():
  var entry=save_data.journal[key]
  if not entry is Dictionary or not entry.get("place") is String or not entry.get("style") is String:
   save_data.journal.erase(key)
  else:
   for field in ["counter","loot"]:
    if not entry.get(field) is String:entry[field]=""
 battle_entries=[]
 notes_changed=false
 journal_pick=0

func journal_key(f):
 return "bell_keeper" if mode==BELL_MODE and f==bell_keeper else f.kind

func enter(target):
 if screen=="fight" and notes_changed:
  persist()
  notes_changed=false
 super.enter(target)

func field_notes(f):
 if mode==BELL_MODE and f==bell_keeper:return "Each toll calls another guard. Break the cast with a stun or take the guards down first."
 if f.get("spire_grade",0)==2:return "A tower lord. Every third exchange threatens several positions at once. Spread the party out."
 if f.get("spire_grade",0)==1:return "A tower champion. Baits a close approach, then winds up a heavy blow."
 if f.reach>300:return "Attacks from a distance and backs away while recovering. Close in from two sides."
 if f.stance==1:return "Breaks from the front line to pursue wounded heroes. Keep the healer near a guard."
 if f.boss:return "A heavy attacker with a wide swing. Wait for the windup before stepping aside."
 return "Closes into melee and commits to the spot where its target stood. Keep moving after it winds up."

func combat(m,rank=1):
 super.combat(m,rank)
 if screen!="fight":return
 battle_entries.clear()
 record_wave()

func record_wave():
 if mode==4:return
 for f in foes:
  if f.id>=0 or f.has("journal_id"):continue
  var key=journal_key(f)
  f.journal_id=key
  if not key in battle_entries:battle_entries.append(key)
  if save_data.journal.has(key):continue
  save_data.journal[key]={"place":mission_title,"style":field_notes(f),"counter":"","loot":""}
  notes_changed=true
 if notes_changed:
  persist()
  notes_changed=false

func monster_step(f,d):
 if not f.has("journal_id"):
  record_wave()
  if not f.has("journal_id"):return super.monster_step(f,d)
 var note=save_data.journal[f.journal_id]
 # Trace a real hit against a protected ally, or a committed swing avoided at impact.
 var committed=f.cast>0 and f.cast<=d and not f.get("attacking_target",false) and not f.get("spire_special",false) and not (mode==BELL_MODE and f==bell_keeper)
 var response=""
 if committed and note.counter=="":
  for ally in team:
   if ally.hp<=0 or ally.p.distance_to(f.aim)>=f.rad:continue
   if ally.inv>0:response=NAMES[ally.id]+" evaded a swing during its impact."
   elif ally.guard>0:response=NAMES[ally.id]+" used a guard to soften the blow."
   # A swing can hit several allies. An exposed leader does not cancel a
   # later guildmate's successful defense against the same blow.
   else:continue
   break
 super.monster_step(f,d)
 if response!="" and f.cast<=0 and f.act=="attack1":
  note.counter=response
  notes_changed=true

func hurt(f,amount):
 var before=f.hp
 super.hurt(f,amount)
 if before<=0 or f.hp>=before or not f.has("journal_id"):return
 var note=save_data.journal.get(f.journal_id,{})
 if note.get("counter","")!="":return
 if f.freeze>0:note.counter="The party landed a strike while the enemy was stunned."
 elif f.dot>0:note.counter="The party kept up the attack while the enemy burned."
 elif f.hp<=0 and pair_used:note.counter="The party brought it down after using a paired skill."
 else:return
 notes_changed=true

func update_combat(d):
 if not paused and result=="" and mode!=4 and foes.size() and not foes.back().has("journal_id"):record_wave()
 super.update_combat(d)

func finish(win):
 if result!="":return
 var before=save_data.backpack.size()
 super.finish(win)
 if result=="" or mode==4:return
 if result=="Victory":
  for key in battle_entries:
   var note=save_data.journal.get(key,{})
   if note.is_empty() or note.loot!="":continue
   if save_data.backpack.size()>before:
    var item=save_data.backpack.back()
    note.loot=mission_title+"   •   "+LOOT_GRADE[item[2]]+" "+call("loadout_name",item[0],item[1])
    notes_changed=true
   elif key=="bell_keeper" and mode==BELL_MODE and win_gold>0 and save_data.get("bell_gear_due",false):
    note.loot="Bell Keeper   •   One legendary choice"
    notes_changed=true
 if notes_changed:
  persist()
  notes_changed=false

func journal_text(s,x,y,w):
 var line=""
 for word in s.split(" ",false):
  var next=word if line=="" else line+" "+word
  if sans.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x>w:
   txt(line,x,y,20,LIGHT,-1)
   y+=29
   line=word
  else:line=next
 txt(line,x,y,20,LIGHT,-1)

func journal_screen():
 desk_header("Oren’s Field Journal",["go",journal_origin],"Back","guild",.75)
 var keys=save_data.journal.keys()
 guild_box(Rect2(81,161,480,683),true)
 image_at("chronicle/journal",151,221,83)
 txt("Sightings   •   %d"%keys.size(),225,223,28,GOLD,-1,true)
 if keys.is_empty():
  guild_box(Rect2(594,161,921,683),true)
  image_at("chronicle/journal",1055,393,258)
  txt("The first page awaits.",1055,591,31,GOLD,0,true)
  txt("Meet a monster in battle. Oren will record what you learn.",1055,652,21)
  return
 journal_pick=clampi(journal_pick,0,keys.size()-1)
 var offset=6*floori(journal_pick/6.0)
 for i in range(offset,mini(keys.size(),offset+6)):
  var rect=Rect2(115,292+74*(i-offset),412,59)
  var chosen=i==journal_pick
  guild_box(rect,chosen,chosen)
  txt(keys[i].capitalize(),164,rect.get_center().y,21,GOLD if chosen else LIGHT,-1)
  if chosen:guild_diamond(Vector2(140,rect.get_center().y),5,GOLD,GOLD)
  mark(rect,["page",i])
 if keys.size()>6:
  tree_button("Prev",198,785,159,53,["page",offset-6 if offset else (keys.size()-1)])
  tree_button("Next",447,785,159,53,["page",offset+6 if offset+6<keys.size() else 0])
  txt("%d / %d"%[1+floori(offset/6.0),ceili(keys.size()/6.0)],322,785,17,SUB)
 var entry=save_data.journal[keys[journal_pick]]
 var kind="ironridge_captain" if keys[journal_pick]=="bell_keeper" else keys[journal_pick]
 guild_box(Rect2(594,161,921,683),true)
 txt(keys[journal_pick].capitalize(),1055,214,36,GOLD,0,true)
 if beasts.has(kind):
  var frames=beasts[kind].stand
  var frame=frames[int(age*5)%frames.size()]
  oval(Vector2(1055,424),99,15,Color("05040888"))
  sprite(tex("foes/"+kind),frame,Vector2(1055,424),minf(1.45,168.0/maxf(1,frame[3])),true)
 txt("First seen   •   "+entry.place,1055,463,20,SUB)
 draw_line(Vector2(645,497),Vector2(1464,497),EDGE,1.2)
 var lines=[entry.style,entry.counter if entry.counter!="" else "Guard, evade or disable this enemy to record a counter.",entry.loot if entry.loot!="" else "No gear recorded from a victory yet."]
 for i in 3:
  txt(["Behavior","Your counter","Battle loot"][i],649,539+i*97,21,GOLD,-1,true)
  journal_text(lines[i],649,576+i*97,775)

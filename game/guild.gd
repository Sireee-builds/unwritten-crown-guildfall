
extends "res://journal.gd"

# Routes control the payouts even if the journey was saved before a balance change.
const ROUTES=[
 ["Pine Hollow",0,600,400,120,0,"Scout the forest road."],
 ["Iron Convoy",3,1800,800,240,1,"Guard the mine wagons."],
 ["Aurelis Watch",7,5400,1500,420,2,"Patrol the city walls."]]
var reserve_id=-1
var dispatch_route=0
var guild_page="hall"
var return_desk="guild"
var dispatch_back="ledger"

func profile(test):
 super.profile(test)
 save_data.merge({"mill":false,"expedition":{},"departures":0,"dispatch_day":"","last_bread":""},false)
 save_data.departures=clampi(trip_index(save_data,"departures"),0,2)
 if not save_data.dispatch_day is String:save_data.dispatch_day=""
 if not save_data.last_bread is String:save_data.last_bread=""
 var trip=save_data.expedition
 var away=trip_index(trip,"hero")
 var destination=trip_index(trip,"route")
 var ends=trip_index(trip,"ends")
 if away in save_data.owned and away not in save_data.party and destination in [0,1,2] and ends>0 and save_data.campaign>=ROUTES[destination][1]:
  save_data.expedition={"hero":away,"route":destination,"ends":ends}
 else:save_data.expedition={}
 reserve_id=-1
 dispatch_route=0
 reset_trips()

func trip_index(trip,key):
 if not trip is Dictionary:return -1
 var v=trip.get(key)
 return int(v) if (v is float or v is int) and v==int(v) else -1

func trip_time():
 return int(Time.get_unix_time_from_system())

func reset_trips():
 if save_data.day>save_data.dispatch_day:
  save_data.dispatch_day=save_data.day
  save_data.departures=0

func reserves():
 var available=[]
 for id in save_data.owned:
  if id not in save_data.party and not is_away(id):available.append(id)
 return available

func ready_hero():
 var available=reserves()
 if reserve_id not in available:reserve_id=available.front() if available.size()>0 else -1
 return reserve_id

func dispatch(id,r):
 if screen!="expeditions" or not save_data.expedition.is_empty():return
 reset_day()
 reset_trips()
 if save_data.departures>=2:
  notify("Both of today's expeditions have left.")
  return
 if id not in reserves():
  notify("Choose a recruited guildmate in reserve.")
  return
 if r not in [0,1,2] or save_data.campaign<ROUTES[r][1]:
  notify("Complete the required chapter first.")
  return
 save_data.expedition={"hero":id,"route":r,"ends":trip_time()+ROUTES[r][2]}
 save_data.departures+=1
 persist()
 say(id,"start_1",true)
 notify(NAMES[id]+" set out for "+ROUTES[r][0]+".")

func settle_trip(recall):
 if screen!="expeditions" or save_data.expedition.is_empty():return
 var trip=save_data.expedition
 if trip_time()<trip.ends:
  if not recall:
   notify("The expedition is still underway.")
   return
  notify(NAMES[trip.hero]+" returned early. No reward.")
 else:
  save_data.expeditions_done=int(save_data.get("expeditions_done",0))+1
  var loot=ROUTES[trip.route]
  save_data.gold+=loot[3]
  save_data.xp[trip.hero]+=loot[4]
  save_data.cores+=loot[5]
  say(trip.hero,"won_1",true)
  notify("%s returned with %d gold, %d XP and %d cores."%[NAMES[trip.hero],loot[3],loot[4],loot[5]])
 reserve_id=trip.hero
 save_data.expedition={}
 persist()

func training_limit():
 var best=1
 for id in save_data.party:best=maxi(best,level(id))
 return maxi(0,(best-2)*600)

func train_hero(id):
 if save_data.campaign<7 or id not in reserves():return
 var amount=mini(300,training_limit()-save_data.xp[id])
 if amount<=0:
  notify("Training stops one level below your strongest deployed hero.")
  return
 if save_data.gold<1200:
  notify("Training costs 1,200 gold.")
  return
 save_data.gold-=1200
 save_data.xp[id]+=amount
 persist()
 say(id,"start_1",true)
 notify(NAMES[id]+" gained %d XP in the training yard."%amount)

func ledger_action(a):
 match a[0]:
  "ledger":
   if screen in ["guild","village"]:return_desk=screen
   if a[1]=="council":
    if save_data.campaign<7:
     notify("Escort the wagon to Aurelis in Chapter VII first.")
     return
    guild_page="hall"
   if a[1]=="expeditions":
    dispatch_back="roster" if screen=="roster" else "ledger"
    reset_day()
    reset_trips()
   if a[1]=="journal":journal_origin=screen
   if a[1]=="mill":mill_origin=screen
   enter(a[1])
  "reserve_pick":
   if a[1] in reserves():reserve_id=a[1]
  "route":
   if a[1] in [0,1,2]:dispatch_route=a[1]
  "dispatch":dispatch(a[1],a[2])
  "claim","recall":settle_trip(a[0]=="recall")
  "train":train_hero(a[1])
  "facility":guild_page=a[1]

func reserve_strip(y):
 var available=reserves()
 var selected_id=ready_hero()
 if selected_id<0:
  txt("Recruit a guildmate and move them to reserve in Party.",800,y,21,GOLD)
  return
 for i in available.size():
  var id=available[i]
  var x=800+(i-(available.size()-1)*.5)*145
  framed_face(id,x,y,96,selected_id==id)
  txt(NAMES[id],x,y+69,18,GOLD if selected_id==id else SUB,0,true)
  if selected_id==id:guild_diamond(Vector2(x,y-56),5,GOLD,GOLD)
  mark(Rect2(x-55,y-57,110,139),["reserve_pick",id])

func trip_clock():
 var left=maxi(0,save_data.expedition.ends-trip_time())
 return "%02d:%02d:%02d"%[floori(left/3600.0),floori(left/60.0)%60,left%60]

func expeditions_screen():
 desk_header("Guild Expeditions",["go",dispatch_back],"Roster" if dispatch_back=="roster" else "Guild Ledger","forest",.68)
 var trip=save_data.expedition
 var busy=not trip.is_empty()
 var r=trip.route if busy else dispatch_route
 var hero_id=trip.hero if busy else ready_hero()
 txt("Send one reserve hero at a time. Time passes while away.   •   %d of 2 departures left today"%(2-save_data.departures),800,166,21,LIGHT)
 for i in 3:
  var data=ROUTES[i]
  var x=330+i*470
  var unlocked=save_data.campaign>=data[1]
  var box=Rect2(x-211,222,422,274)
  guild_box(box,i==r,i==r)
  image_at("chronicle/routes",x,279,84)
  txt(data[0],x,341,29,GOLD,0,true)
  txt(data[6] if unlocked else "Clear Chapter "+str(data[1])+" first",x,384,19,LIGHT if unlocked else SUB)
  txt("%d min   •   %d gold   •   %d XP"%[int(data[2]/60.0),data[3],data[4]],x,428,19,LIGHT)
  txt("No cores" if data[5]==0 else ("1 core" if data[5]==1 else "2 cores"),x,462,18,SUB)
  if not busy:mark(box,["route",i])
 if busy:
  var done=trip_time()>=trip.ends
  hero(hero_id,Vector2(512,731),Vector2.RIGHT,"stand" if done else "walk",-1,1.12)
  txt(NAMES[hero_id]+"   •   "+ROUTES[r][0],855,566,29,GOLD,0,true)
  txt("Returned" if done else trip_clock(),855,638,38,LIGHT,0,true)
  if not done:txt("Returning early forfeits the reward and the departure.",855,696,19,SUB)
  tree_button("Claim Rewards" if done else "Recall Early",800,799,415,76,["claim" if done else "recall"],done)
  return
 reserve_strip(605)
 var available=hero_id>=0 and save_data.campaign>=ROUTES[r][1] and save_data.departures<2
 var caption="Send "+NAMES[hero_id] if hero_id>=0 else "No reserves"
 if save_data.departures>=2:caption="No departures"
 elif save_data.campaign<ROUTES[r][1]:caption="Route locked"
 tree_button(caption,800,787,431,82,["dispatch",hero_id,r],available,available)

func resident_line(id,reply,baseline):
 if id==0:
  if reply==0:return "My wheel’s turning again. Listen to that rhythm. I can almost forget the boots on the bridge." if save_data.mill else "The mill axle snapped. Without flour we can’t feed the wagon crews. I still hear boots on the bridge."
  if reply==2:
   if save_data.mill:return "Take your party to Mara’s bread stall. I sent her our finest flour this morning."
   if save_data.quests&1:return "The carts are here. We need 4,800 gold for a new axle. Find our repair order in the Guild Ledger."
 if id==8 and reply==0:
  return "Flour from Nell’s own mill! Bread costs half what it did last week. Your party’s share is on the house." if save_data.mill else "My last rolls went to the wagon crews. If you help Nell get the mill working, I can open the stall again."
 if id==4 and reply==0 and not save_data.journal.is_empty():return "I’ve been keeping notes on the creatures you’ve faced. Ask me a question and I’ll show you the field journal."
 if id==12 and reply==2 and save_data.quests&1:
  if not save_data.quests&2:return "The North Road is open again. Check A Stolen Banner on the board. The raiders are holding the pass."
  if not save_data.quests&4:return "We have our banner back. There’s still a champion in the ruins. Take Shadow at the Ruins from the board."
  return "Three contracts cleared. The guild still pays for repeat patrols, but the first-clear bounties are spent."
 if id==9 and reply==0 and save_data.quests&1:return "My horses can travel the North Road again. I wish you’d seen the children race the wagons home."
 return baseline

const MILL_PRICE=4800
var mill_origin="ledger"
func ledger_screen():
 desk_header("Guild Ledger",["go",return_desk],"Village" if return_desk=="village" else "Guild Hall","guild",.63)
 var trip=save_data.expedition
 var status="1 departure left today" if save_data.departures==1 else "%d departures left today"%(2-save_data.departures)
 if not trip.is_empty():status=NAMES[trip.hero]+"   •   "+("Collect rewards" if trip_time()>=trip.ends else trip_clock())
 var chapters=save_data.campaign
 var pages=[
  ["expeditions","routes","Expeditions","Send a reserve guildmate on a mission.",status],
  ["journal","journal","Field Journal","See Oren’s notes on enemies and loot.","%d sightings"%save_data.journal.size()],
  ["mill","bread","Village Recovery","Help Nell reopen the mill and bakehouse.","Mill restored" if save_data.mill else "Repairs   •   4,800 gold"],
  ["council","tactics","Aurelis Hall","Meet your reserves and visit the training yard.","Council in session" if chapters>=7 else "Opens after Chapter VII"]]
 for i in 4:
  var entry=pages[i]
  var x=111+(i%2)*706
  var y=173+int(i/2.0)*320
  var r=Rect2(x,y,674,279)
  var hot=r.has_point(get_local_mouse_position())
  guild_box(r,hot,hot)
  aura(Vector2(x+112,y+136),167,174,Color(1,.65,.15,.19))
  image_at("chronicle/"+entry[1],x+112,y+139+sin(age*1.8+i)*3,154)
  txt(entry[2],x+227,y+74,32,GOLD,-1,true)
  txt(entry[3],x+227,y+137,19,LIGHT,-1)
  draw_line(Vector2(x+226,y+171),Vector2(x+605,y+171),EDGE,1)
  txt(entry[4],x+227,y+213,19,GREEN if i!=3 or chapters>=7 else SUB,-1)
  guild_diamond(Vector2(x+624,y+214),6,GOLD,GOLD)
  mark(r,["ledger",entry[0]])

func repair_mill():
 if screen!="mill" or save_data.mill:return
 if (save_data.quests&1)==0:
  notify("Complete The North Road at the Quest Board first.")
  return
 if save_data.gold<MILL_PRICE:
  notify("Repairs require 4,800 gold.")
  return
 save_data.gold-=MILL_PRICE
 save_data.mill=true
 persist()
 snd("quest_complete")
 notify("The mill is turning again. Mara has opened the bread stall.")

func bread_stall():
 if screen!="mill" or not save_data.mill:return
 reset_day()
 if save_data.last_bread>=save_data.day:
  notify("Mara has already packed your bread today.")
  return
 save_data.last_bread=save_data.day
 for id in save_data.party:save_data.xp[id]+=75
 persist()
 snd("coin")
 notify("Fresh bread   •   75 XP for each deployed hero.")

func mill_art(at,width):
 image_at("chronicle/mill",at.x,at.y,width)
 var s=width/350.0
 var hub=at+Vector2(118,57)*s
 draw_circle(hub,51*s,Color("1b0d09bc"))
 for i in 10:
  var direction=Vector2.from_angle(i*TAU/10.0+age*.42)
  var edge=hub+direction*43*s
  draw_line(hub,edge,Color("3a1c17"),8*s,true)
  draw_line(hub,edge,Color("a66b37"),4*s,true)
  draw_line(edge,edge+direction*10*s,Color("633220"),11*s,true)
  draw_line(edge,edge+direction*9*s,Color("ce9352"),6*s,true)
 draw_arc(hub,42*s,0,TAU,56,Color("371b18"),9*s,true)
 draw_arc(hub,42*s,0,TAU,56,Color("bc7f4a"),4*s,true)
 draw_circle(hub,10*s,Color("3f251c"))
 draw_circle(hub,6*s,Color("efae5e"))

func recovery_exterior(origin,scale_factor):
 if not save_data.mill:return
 mill_art(origin+Vector2(493,234)*scale_factor,444*scale_factor)
 var stall=origin+Vector2(603,885)*scale_factor
 image_at("chronicle/stall",stall.x,stall.y,343*scale_factor)

func mill_screen():
 desk_header("Willowbrook Mill",["go",mill_origin],"Guild Ledger" if mill_origin=="ledger" else "Back","forest",.52)
 var open=save_data.mill
 var cleared=(save_data.quests&1)!=0
 guild_box(Rect2(138,174,1324,585),true)
 if open:
  mill_art(Vector2(387,385),405)
  image_at("chronicle/stall",407,609,274)
 else:image_at("chronicle/mill",418,458,527,527,Color(.69,.66,.7))
 var x=700
 txt("Mara’s Bakehouse" if open else "The silent wheel",x,276,37,GOLD,-1,true)
 var explanation="With the mill working, Mara has reopened her stall. Pick up fresh bread once a day for 75 XP per deployed hero." if open else "The axle split when the supply wagons stopped. Clear the North Road, then pay the carpenters to repair Nell’s mill and reopen the village bread stall."
 journal_text(explanation,x,360,640)
 draw_line(Vector2(x,483),Vector2(1358,483),EDGE,1.2)
 txt(("Bread collected today" if save_data.last_bread>=save_data.day else "Today’s bread is ready") if open else ("The North Road   •   Complete" if cleared else "Required contract   •   The North Road"),x,544,21,GREEN if open or cleared else GOLD,-1)
 var label=("Collected" if save_data.last_bread>=save_data.day else "Collect Bread") if open else ("Repair   •   4,800 gold" if cleared else "Visit Quest Board")
 tree_button(label,1024,655,487,80,["bread"] if open else (["repair"] if cleared else ["north_road"]),true)


const HALL_STORIES=[
 ["I planted my spear at the riverbank. The last child grabbed it and pulled herself ashore.","I planted my spear by the door. The children hang their school bags on it now."],
 ["When that wagon stuck, every hand went to the wheel. Even the horses seemed surprised.","I found our old banner in the keep. The children stitched a new sun over the crown."],
 ["Remember the bent arrows in Pine Hollow? My scout put one in every wagon to bring us luck.","The scout you saved in Pine Hollow took the first watch tonight. I can sleep for once."],
 ["I still taste the poison in the spring. I’ll test the wells here before we settle.","Not a trace of poison in the new wells. I’ve started brewing something sweeter."],
 ["I stood at the back of that wagon and counted heads. Tomorrow we’ll need shields at the gate.","Not one shield fits straight after that siege. I’m hanging mine above the gate."],
 ["I used to draw wards for a king. Tonight I’ll draw one around each tent.","The wards held. Tomorrow I’ll teach the masons how to renew them without a king."],
 ["I slipped past the last patrol and untied their horses. Bought us a mile at the crossing.","The Crown kept a list of every family in these rooms. I fed it to the fire."],
 ["I kept the last lantern burning until every wagon crossed. There’s enough oil for one more night.","Everyone who crossed the river has a bed tonight. Even the captain has a name on the wall."]]

func council_screen():
 if guild_page=="yard":
  desk_header("Training Yard",["facility","hall"],"Council","sunpit",.61)
  var id=ready_hero()
  txt("A reserve can train up to one level below your strongest deployed hero.",800,176,22)
  if id>=0:
   hero(id,Vector2(546,482),Vector2.RIGHT,"stand",-1,1.65)
   guild_box(Rect2(742,257,533,228),true)
   txt(NAMES[id],1008,307,32,GOLD,0,true)
   txt("Lv. %d    •    Training limit   Lv. %d"%[level(id),1+int(training_limit()/600.0)],1008,372,20,LIGHT)
   var xp=mini(300,training_limit()-save_data.xp[id])
   txt("+%d XP    •    1,200 gold"%xp if xp>0 else "Training complete",1008,431,21,GREEN)
   tree_button("Train "+NAMES[id],800,793,390,75,["train",id],xp>0,xp>0)
  reserve_strip(615)
  return
 desk_header("Aurelis Guild Hall",["go","ledger"],"Guild Ledger","council",.06)
 var here=reserves()
 var id=ready_hero()
 var seats=[Vector2(440,623),Vector2(1150,625),Vector2(248,634),Vector2(1352,642),Vector2(612,510),Vector2(973,510),Vector2(797,502)]
 for i in range(here.size()-1,-1,-1):
  var pos_i=seats[i]
  var h=here[i]
  oval(pos_i,58,13,Color("080315aa"))
  if id==h:ring(pos_i,58,GOLD)
  hero(h,pos_i,Vector2.RIGHT if pos_i.x<800 else Vector2.LEFT,"stand",-1,.97)
  outlined(NAMES[h],pos_i.x,pos_i.y+29,18,GOLD if h==id else LIGHT)
  mark(Rect2(pos_i.x-76,pos_i.y-149,152,191),["reserve_pick",h])
 if save_data.get("bell_trophy",false):image_at("chronicle/bell",760,586,83)
 if save_data.campaign==8:image_at("ui/kingdom/crest_ironridge",942,589,68)
 for i in 25:draw_circle(Vector2(210+fposmod(i*350.7+sin(age+i)*25,1200),164+fposmod(204*i-age*18,429)),1.6,Color(1,.86,.52,.58))
 fade_rect(Rect2(0,656,1600,132),"0b061500","0b0615fc")
 draw_rect(Rect2(0,788,1600,112),Color("0b0615fc"))
 if guild_page=="trophies":
  txt(("Bell Keeper’s Clapper" if save_data.get("bell_trophy",false) else "Bell Keeper undefeated")+"     •     "+("Shield of Aurelis" if save_data.campaign>=8 else "Defend Aurelis in Chapter VIII")+"     •     Best tower floor   %d"%(save_data.tower-1),800,745,21,GOLD)
 elif id>=0:
  outlined(NAMES[id],800,701,24,GOLD)
  txt(HALL_STORIES[id][1 if save_data.campaign>=8 else 0],800,749,21,LIGHT)
 else:txt("Move a guildmate to reserve to meet them here between missions.",800,743,22,LIGHT)
 tree_button("Council",303,835,259,63,["facility","hall"],guild_page=="hall")
 tree_button("Trophies",628,835,257,63,["facility","trophies"],guild_page=="trophies")
 tree_button("Training Yard",954,835,296,63,["facility","yard"])
 tree_button("Bell Keeper",1294,835,275,63,["chronicle","bell"])

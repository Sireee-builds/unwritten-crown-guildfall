extends "res://prologue.gd"

const QUEST_COPY=["Clear the road to Willowbrook.","Break the raiders’ blockade.","Hunt the champion in the ruins."]
const GEAR=["Weapon","Armor","Skill mastery"]
const MODENAMES=["Practice Arena","Monster Arena","Endless Tower"]
const HELPLINES=[
 "Use WASD or click to walk. M opens the map. E enters a home or starts a conversation.",
 "Quest Board pays 6,400 gold on your first North Road win. Repeat quests for more gold.",
 "Hire heroes in Party. Buy slots separately. Select an owned hero, then choose Lead.",
 "Use 1–4 to switch. Click a foe or hold Space to approach. Auto attacks work in reach.",
 "Q E R F use skills. Shift dodges. Leave red circles before the enemy lands a hit.",
 "Press I in the village to equip loot. My Home lets you deposit and retrieve items.",
 "Two daily entries per dungeon, shared by all ten levels. Entry spends an attempt.",
 "My Home stores loot. Upgrade the house for bag space and the chest for more storage."]
var selected=0
var arena_tab=0
var nav_origin="village"
var slot_view=1
var at_title=0.0
var title_index=0

func _process(dt):
 var d=minf(dt,.07)
 age+=d
 music_update(d)
 if screen in ["dungeons","arena"] and int(age)!=int(age-d):reset_day()
 if screen=="intro":intro_update(minf(dt,.4))
 elif screen=="title":at_title+=d
 if screen=="village":travel(d)
 if screen=="fight":
  if mode==6 and result=="Victory":tower_next_tick(dt)
  else:update_combat(d)
 if screen=="estate":estate_update(d)
 if screen=="home":home_update(d)
 queue_redraw()
func _input(e):
 if ((e is InputEventMouseButton or e is InputEventKey) and e.pressed) or (e is InputEventScreenTouch and e.pressed):music_unlock()
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
  tap(e.position)
 if not e is InputEventKey or not e.pressed or e.echo:return
 var k=e.keycode
 if screen=="music":
  music_key(k)
  return
 if npc_id>=0:
  npc_key(k)
  return
 if k==KEY_I and screen in ["shop","village","dungeons","roster"]:
  open_pack()
  return
 if screen in ["estate","pack"]:
  estate_key(k)
  return
 if screen=="home":
  home_key(k)
  return
 if k==KEY_M and screen in ["map","village"]:
  enter("map" if screen=="village" else "village")
  return
 if screen=="campaign" and k==KEY_P:
  enter("roster")
  return
 if screen=="intro":
  if oath_beat==3:
   if k==KEY_SPACE:duel_freeze=not duel_freeze
   if k>=KEY_1 and k<=KEY_4:issue_order(k-KEY_1)
  elif k in [KEY_ENTER,KEY_SPACE]:intro_advance()
  if k==KEY_ESCAPE:end_intro()
  return
 if screen=="title":
  var opts=title_actions()
  if k in [KEY_UP,KEY_DOWN]:title_index=posmod(title_index+(-1 if k==KEY_UP else 1),opts.size())
  if k==KEY_ENTER:execute(opts[title_index][1])
  return
 if k==KEY_ESCAPE:
  if screen=="floor_tour":
   enter("arena")
   return
  if screen=="shop" and forge_page!=0:
   forge_page=0
   return
  if screen=="saves":
   open_title()
   return
  if screen=="village":
   open_title()
   return
  if screen!="fight":enter(nav_origin if screen in ["roster","quests","shop"] and nav_origin!=screen else "village")
  elif result!="":enter(returning)
  else:paused=not paused
  return
 if screen=="fight":
  if paused or result!="":return
  if k>=KEY_1 and k<=KEY_4:switch_to(k-KEY_1)
  if k==KEY_SHIFT:dodge()
  var j=[KEY_Q,KEY_E,KEY_R,KEY_F].find(k)
  if j>=0:skill(team[active],j)
 elif screen=="village":
  if k==KEY_E:interact()
  if k>=KEY_1 and k<=KEY_4:lead(k-KEY_1)
  if k==KEY_P:enter("roster")
  if k==KEY_J:enter("quests")
  if k==KEY_H:enter("help")
func _draw():
 buttons.clear()
 match screen:
  "title":title_screen()
  "music":music_screen()
  "saves":save_list()
  "intro":intro_draw()
  "village":village()
  "guild":guild_menu()
  "campaign":campaign_menu()
  "estate":estate_draw()
  "pack":pack_draw()
  "home":home_draw()
  "map":town_map()
  "fight":battlefield()
  "roster":roster_menu()
  "quests":quest_menu()
  "shop":armory()
  "arena":training()
  "floor_tour":floor_tour()
  "dungeons":dungeons()
  "profile":profiles()
  "help":guide()
 footer()
 if npc_id>=0:npc_draw()
func tap(p):
 if npc_id>=0:
  npc_tap(p)
  return
 if screen=="home":
  home_tap(p)
  return
 if screen in ["village","map"]:
  for b in buttons:
   if b[0].has_point(p):
    execute(b[1])
    return
  if screen=="map" or p.y<780:town_tap(p,screen=="map")
  return
 if screen=="intro":
  for b in buttons:
   if b[0].has_point(p):
    execute(b[1])
    return
  intro_advance()
 elif screen=="fight":
  for b in buttons:
   if b[0].has_point(p):
    execute(b[1])
    return
  if p.y>112 and p.y<742:battle_tap(p)
 else:super.tap(p)
func enter(target):
 halt_walk()
 if target in ["roster","shop","quests"] and screen!="fight":
  if screen in ["village","guild","dungeons","arena","campaign"]:nav_origin=screen
  elif screen=="quests" and target=="roster":nav_origin="quests"
  elif nav_origin==target:nav_origin="village"
 if target=="village" and screen in ["title","intro","profile","saves"]:hint_until=age+14
 super.enter(target)
 if screen=="estate":estate_open()
 if screen=="shop":forge_page=0
 if screen=="campaign":campaign_index=mini(save_data.campaign,CHAPTERS.size()-1)
 reset_day()
 if screen in ["shop","roster"]:selected=save_data.party[0]
 until=0.0
 if screen!="fight":result=""
func shade(alpha=.76):
 draw_rect(Rect2(0,0,1600,900),Color(0.035,0.021,0.066,alpha))
func head(s,back="Village",map=""):
 if map=="":image_at("codex/backgrounds/creation",800,450,1600,900)
 else:bg(map)
 shade(.58)
 draw_rect(Rect2(0,0,1600,117),Color("0e0b17ca"))
 var dest=nav_origin if screen in ["roster","shop","quests"] and nav_origin!=screen else "village"
 btn({"guild":"Guild Hall","quests":"Quests"}.get(dest,dest.capitalize()),145,58,230,["go",dest])
 txt(s,800,56,43,LIGHT,0,true)
 draw_line(Vector2(44,116),Vector2(1556,116),EDGE,1.5)
 image_at("ui/kit/talk_crown",800,116,150,34)
 wallet()
func portrait(i,r,hot=false):
 var mid=r.get_center()
 var hovered=r.has_point(get_local_mouse_position())
 framed_face(i,mid.x,mid.y,r.size.x+3,hot or hovered)
 if hot:draw_line(Vector2(r.position.x+5,r.end.y+6),Vector2(r.end.x-5,r.end.y+6),GOLD,3)
func face_select(i,x,y,size,hot,act):
 var r=Rect2(x-size/2.0,y-size/2.0,size,size)
 portrait(i,r,hot)
 mark(r.grow(5),act)
func teamstrip(y):
 txt("Party",99,y,23,GOLD,0,true)
 for j in 4:
  var x=190+j*99
  if j<save_data.party.size():
   face_select(save_data.party[j],x,y,71,j==0,["lead",j])
   key_badge(x-32,y-25,str(j+1))
  else:
   panel(Rect2(x-37,y-37,74,74))
   if j>=save_data.slots:image_at("codex/kit/icons/lock",x,y,34)
   else:txt("+",x,y,33)
 if screen=="roster":btn("Armory",713,y,254,["go","shop"])
 else:crest_button("party","Manage Party",713,y,282,73,["go","roster"])
func synergy():
 var all=[]
 for pair in [[0,1,"Shatter"],[1,4,"Fortress"],[6,2,"Hunters"],[5,7,"Arcane"],[0,3,"Overdrive"]]:
  if pair[0] in save_data.party and pair[1] in save_data.party:all.append(pair[2])
 return " + ".join(all) if all.size()>0 else "None active"
func roster_menu():
 head("Guild Roster")
 txt("Recruit a guildmate or choose who leads the party.",62,171,21,SUB,-1)
 for i in 8:
  var x=58+(i%4)*222
  var y=213+int(i/4.0)*302
  var own=i in save_data.owned
  var deployed=save_data.party.find(i)
  panel(Rect2(x,y,201,280),selected==i)
  framed_face(i,x+100,y+95,177,selected==i or own,not own and selected!=i)
  txt(NAMES[i],x+100,y+205,23,GOLD if selected==i else LIGHT,0,true)
  txt(ROLE[i],x+100,y+232,17,SUB)
  if own:
   txt("Lead" if deployed==0 else ("Deployed" if deployed>0 else "In reserve"),x+100,y+259,17,GREEN)
   panel(Rect2(x+8,y+9,68,31))
   txt("Lv. "+str(level(i)),x+42,y+24,16,GOLD)
  else:
   image_at(COIN,x+62,y+257,24)
   txt(int(rules.recruit[i]),x+118,y+257,18,GOLD)
  if selected==i:corners(Rect2(x,y,201,280))
  mark(Rect2(x,y,201,280),["select",i])
 var id=selected
 panel(Rect2(967,158,579,694),true,Color("160f1be6"))
 txt(NAMES[id],1256,210,37,GOLD,0,true)
 txt(ROLE[id]+"   •   Lv. "+str(level(id)),1256,255,20,SUB)
 oval(Vector2(1256,447),100,20,Color("090518ab"))
 ring(Vector2(1256,449),89,GOLD)
 hero(id,Vector2(1256,447),Vector2.DOWN,"stand",-1,1.17)
 txt(KIT[id][0].capitalize()+"   /   "+KIT[id][1].capitalize(),1256,497,20)
 txt(KIT[id][2].capitalize()+"   /   "+KIT[id][3].capitalize(),1256,530,20)
 var slot=save_data.party.find(id)
 if id not in save_data.owned:cta("Recruit  •  "+as_number(int(rules.recruit[id]))+" gold",1256,597,434,["recruit"])
 elif slot>=0:
  btn("Leader" if slot==0 else "Lead",1114,595,214,["lead",slot],slot==0)
  btn("Reserve",1374,595,229,["reserve"])
 elif save_data.party.size()>=save_data.slots:btn("Swap with leader",1256,595,352,["swap"])
 else:cta("Deploy",1256,595,310,["deploy"])
 draw_line(Vector2(992,647),Vector2(1522,647),EDGE,1)
 txt("Party slots   "+str(save_data.slots)+" / 4",1256,679,22,GOLD)
 if save_data.slots<4:btn("Unlock slot "+str(save_data.slots+1)+"   •   "+as_number(int(rules.slots[save_data.slots]))+" gold",1256,731,443,["unlock"],true,62)
 else:txt("All four slots unlocked",1256,729,20,GREEN)
 txt("Synergy   •   "+synergy(),1256,798,19)
 teamstrip(850)
# The smith sells ranks of a personal weapon, a three-piece set and a mastery ring.
var forge_page=0
var forge_kind=0
const LOADOUTS=[
 ["Sun Spear","Winged Diadem","Sunsteel Plate","Dawn Greaves","Sun Pendant"],
 ["Knight Blade","Plumed Helm","Knight Plate","Steel Sabatons","Royal Signet"],
 ["Hunter Bow","Feather Hood","Ranger Jerkin","Trail Boots","Oak Brooch"],
 ["Power Elixir","Brass Goggles","Brewer Coat","Copper Boots","Vial Pendant"],
 ["Dawn Hammer","Lion Helm","Bastion Plate","Lion Greaves","Lion Medal"],
 ["Rune Staff","Storm Cowl","Tempest Robe","Rune Boots","Frost Ring"],
 ["Shadow Daggers","Dusk Mask","Shadow Vest","Silent Boots","Night Pendant"],
 ["Star Staff","Halo Veil","Radiant Robe","Temple Boots","Radiant Ring"]]
const SET_NAMES=["Sunsteel Set","Knight Set","Ranger Set","Brewer Set","Bastion Set","Tempest Set","Shadow Set","Radiant Set"]
const SLOT_KEYS=["weapon","head","body","feet","accessory"]

func loadout_name(id:int,slot:int) -> String:
 return LOADOUTS[id][slot]

const RARITIES=["Common","Uncommon","Rare","Epic","Legendary"]
const RARITY_COLORS=[Color("aeb2b7"),Color("7fb069"),Color("6f9fd8"),Color("b48ad6"),Color("f0a63c")]
var preview_tier=-1

func loadout_icon(id:int,slot:int,tier:int=-1) -> String:
 if tier<0:tier=gear_tier(item_rank(id,slot))
 return "gear/"+RARITIES[tier].to_lower()+"/"+rules.heroes[id]+"_"+SLOT_KEYS[slot]

const FORGE_SKILLS=[
 ["Strike a target in quick succession.","Jump to the target and strike.","Sweep enemies around you.","Hurl a spear through the enemy line."],
 ["Slash several nearby enemies.","Stun enemies in the impact area.","Rally allies and draw enemies in.","Crush enemies in a wide radius."],
 ["Pierce a cluster of enemies.","Interrupt and stun a target.","Strike an area with falling arrows.","Call down a wide volley."],
 ["Burn enemies over time.","Freeze foes and interrupt attacks.","Boost party damage for 6 seconds.","Detonate a powerful explosive."],
 ["Stun an enemy and stop its attack.","Draw enemies and guard yourself.","Guard the party for 5 seconds.","Protect all allies for 5 seconds."],
 ["Arc lightning between enemies.","Interrupt an enemy with wind.","Shock enemies over time.","Strike a wide area with lightning."],
 ["Blink into range and strike.","Poison enemies over time.","Guard the party for 5 seconds.","Dash in and slash nearby enemies."],
 ["Heal the most wounded ally.","Restore health to the whole party.","Revive a fallen ally.","Heal the party with radiant light."]]

func forge_action(a):
 match a[1]:
  "details":forge_page=1
  "collection":
   preview_tier=-1
   forge_page=2
  "preview":preview_tier=a[2]
  "inspect":
   if a[2] not in save_data.owned:
    notify("Recruit "+NAMES[a[2]]+" to upgrade this equipment.")
    return
   selected=a[2]
   forge_kind=a[3]
   forge_page=0
  "item":
   forge_kind=posmod(a[2],3)
   forge_page=0
  "buy":
   # The same transaction as an upgrade elsewhere in the game.
   var old=forge_rank(forge_kind)
   execute(["gear",forge_kind])
   if forge_rank(forge_kind)>old:
    var grade=gear_tier(old+1)
    if forge_kind==1 and armor_sum(selected)!=forge_rank(1)*3:notify(NAMES[selected]+" improved all uncapped armor pieces.")
    elif grade!=gear_tier(old):notify(forge_label(forge_kind)+" reached "+RARITIES[grade]+"!")
    else:notify(NAMES[selected]+" equipped "+forge_label(forge_kind)+" +"+str(old+1))
    snd("quest_complete",-17)
 buttons.clear()

func forge_label(k):
 return [loadout_name(selected,0),SET_NAMES[selected],loadout_name(selected,4)][k]

func forge_rank(k):
 if k==1:return armor_floor(selected)
 return save_data[RANK_FIELDS[k]][selected]

func forge_value(k,rank):
 var lv=level(selected)-1
 if k==0:return roundi(POWER[selected]*(1+.055*lv)*(1+.11*rank))
 if k==1:return roundi(HP[selected]*(1+.066*lv)*(1+.04*armor_sum(selected,rank-armor_floor(selected))))
 return rank*(2 if selected==7 else 14)

func gear_catalog():
 bg("guild")
 shade(.82)
 btn("Armory",134,50,211,["forge","item",forge_kind])
 outlined("Equipment Collection",800,48,36)
 for side in [-1,1]:gilded_line(800+257*side,48,side,82)
 wallet(false)
 if qa:txt("QA SAVE",319,50,16,GOLD)
 guild_box(Rect2(42,98,1516,688))
 var headers=["Weapon","Head","Body","Feet","Accessory"]
 txt("Guildmate",83,128,20,GOLD,-1,true)
 for slot in 5:txt(headers[slot],403+slot*252,128,20,GOLD,0,true)
 for id in 8:
  var y=193+77*id
  var owned=id in save_data.owned
  var active_id=id==selected
  if active_id:draw_rect(Rect2(54,y-38,1492,76),Color("b2853b1c"))
  draw_line(Vector2(56,y-38),Vector2(1544,y-38),Color("705939"),1)
  framed_face(id,110,y,59,active_id)
  txt(NAMES[id],163,y-12,20,GOLD if active_id else LIGHT,-1,true)
  txt("Recruited" if owned else "Unrecruited",163,y+15,15,GREEN if owned else SUB,-1)
  for slot in 5:
   var x=279+slot*252
   var r=Rect2(x+2,y-37,248,74)
   var hover=r.has_point(get_local_mouse_position())
   var rank=item_rank(id,slot)
   var tier=preview_tier if preview_tier>=0 else gear_tier(rank)
   var tint=RARITY_COLORS[tier]
   if hover:draw_rect(r,Color("cd934527"))
   draw_line(Vector2(x,y-31),Vector2(x,y+31),Color("614b3685"),1)
   bevel(Rect2(x+10,y-32,64,64),7,Color("18121f").lerp(tint,.13),GOLD if hover else tint,1.6)
   image_at(loadout_icon(id,slot,tier),x+42,y,60)
   var label=loadout_name(id,slot)
   txt(label,x+86,y-11,17,LIGHT,-1)
   var tag=RARITIES[tier]
   if preview_tier<0 and owned:tag+="   +"+str(rank)
   elif preview_tier>=0:tag+="   •   "+["0–2","3–5","6–8","9–11","12–15"][tier]
   txt(tag,x+86,y+14,15,tint,-1)
   mark(r,["forge","inspect",id,SLOT_RANK[slot]])
 for i in range(-1,5):
  var x=800+(i-1.5)*226
  var b=Rect2(x-104,802,208,50)
  var hot=b.has_point(get_local_mouse_position())
  var accent=GOLD if i<0 else RARITY_COLORS[i]
  var focus_tab=preview_tier==i
  bevel(b,9,Color("1b1421").lerp(accent,.24 if focus_tab else (.11 if hot else .02)),accent if focus_tab or hot else EDGE,2 if focus_tab else 1.2)
  guild_diamond(Vector2(x-76,827),5.5,accent,accent)
  txt("Equipped" if i<0 else RARITIES[i],x+9,826,19,LIGHT if focus_tab or hot else accent)
  if focus_tab:draw_line(Vector2(x-77,851),Vector2(x+77,851),accent,3)
  mark(b,["forge","preview",i])
 txt("Choose equipment to visit the smith. Each armor piece adds health. The smith improves all three together." if preview_tier<0 else "Preview only. Choose an item to upgrade the gear currently equipped by its owner.",800,875,17,SUB)

func forge_strip():
 var k=forge_kind
 var v=forge_rank(k)
 var amount=(v+1)*[420,375,2][k]
 var now=forge_value(k,v)
 var gain=forge_value(k,v+1)-now
 var sign="%" if k==2 else ""
 guild_box(Rect2(212,720,1176,140),true)
 guild_box(Rect2(227,734,117,111))
 var tier=gear_tier(v)
 var tint=RARITY_COLORS[tier]
 aura(Vector2(286,790),78,78,Color(tint,.34))
 bevel(Rect2(233,740,105,99),8,Color(tint,.05),tint,1.6)
 if k==1:
  image_at(loadout_icon(selected,2),285,774,78)
  image_at(loadout_icon(selected,1),256,814,48)
  image_at(loadout_icon(selected,3),314,814,48)
 else:image_at(loadout_icon(selected,4 if k==2 else 0),285,790,97)
 var mixed=k==1 and armor_sum(selected)!=v*3
 var badge="Mixed set    •    +%d / +%d / +%d"%[item_rank(selected,1),item_rank(selected,2),item_rank(selected,3)] if mixed else RARITIES[tier]+"    •    Rank "+str(v)+" / 15"
 txt(badge,366,754,17,GOLD if mixed else tint,-1)
 txt(forge_label(k),366,790,23,LIGHT,-1,true)
 var sub=NAMES[selected]+"   •   "+["Weapon","Armor set","Mastery"][k]
 if tier<4:sub=NAMES[selected]+"   •   "+RARITIES[tier+1]+" at +"+str(3*(tier+1))
 txt("Upgrade each piece by 1" if mixed else sub,366,826,17,SUB,-1)
 draw_line(Vector2(647,744),Vector2(647,835),EDGE,1.3)
 txt(["Attack","Health","Healing" if selected==7 else "Skill damage"][k],674,766,17,GOLD,-1)
 txt(as_number(now)+sign,674,808,21,LIGHT,-1)
 if v<15:
  txt("+"+str(gain)+sign,747,808,20,GREEN,-1)
  image_at(CORE if k==2 else COIN,873,790,36)
  txt(as_number(amount),905,790,22,LIGHT,-1)
  cta("Buy & Equip",1183,790,333,["forge","buy"])
 else:txt("Maximum rank equipped",1144,790,21,GREEN)
 for side in [-1,1]:
  var p=Vector2(800+side*635,790)
  var target=Rect2(p-Vector2(35,35),Vector2(70,70))
  guild_diamond(p,28,Color("5b2931") if target.has_point(get_local_mouse_position()) else Color("211a24"),GOLD)
  draw_polyline(PackedVector2Array([p+Vector2(-side*4,-9),p+Vector2(side*5,0),p+Vector2(-side*4,9)]),GOLD,3,true)
  mark(target,["forge","item",k+side])

func armory():
 if forge_page==2:
  gear_catalog()
  return
 if forge_page==1:
  forge_details()
  return
 bg("guild")
 var members=[6,1,0,2,7,4]
 var index=members.find(selected)
 if index>=0:members[index]=4
 var spots=[Vector2(232,638),Vector2(399,611),Vector2(1404,649),Vector2(547,692),Vector2(948,697)]
 var dirs=[Vector2.RIGHT,Vector2.LEFT,Vector2.LEFT,Vector2.RIGHT,Vector2.LEFT]
 for i in spots.size():
  oval(spots[i],54,12,Color("090511a6"))
  hero(members[i],spots[i],dirs[i],"stand",-1,1.0)
 var center=Vector2(1254,651)
 oval(center,82,21,Color("ffb34f30"))
 oval(center,63,16,Color("1007119f"))
 ring(center,83+sin(age*3)*1.5,Color("f3bf67"))
 hero(selected,center,Vector2.UP,"stand",-1,1.08)
 for i in 37:
  var mote=Vector2(75+fposmod(93*i+6*sin(i+age),1430),112+fposmod(i*112-age*19,594))
  draw_circle(mote,1.4,Color(1,.82,.45,.37+.32*sin(i+age*2)))
 btn("Guild Hall" if nav_origin=="guild" else nav_origin.capitalize(),121,50,219,["go",nav_origin])
 btn("Details",335,50,184,["forge","details"],false,52,19)
 outlined("Aurelis Armory",899,48,37)
 btn("Collection",552,50,218,["forge","collection"],false,52,18)
 wallet()
 var remaining=8-save_data.owned.size()
 var pending=0
 for i in QUESTS.size():
  if (save_data.quests & (1<<i))==0:pending+=1
 var detail="%d new missions" % pending if pending>1 else ("1 new mission" if pending==1 else "Replay missions")
 guild_sign(308,170,351,"Recruit Guildmates","%d available" % remaining if remaining else "Manage party","ui/icons/item/guild_badge","roster",Rect2(121,209,366,290),false)
 guild_sign(800,152,300,"Mission Board",detail,"codex/achievements/contracts","quests",Rect2(648,200,304,260),false)
 guild_sign(1278,170,299,"Buy Equipment","View "+NAMES[selected]+"’s gear","codex/kit/icons/attack","shop",Rect2(1096,209,378,287),true)
 forge_strip()

func forge_details():
 image_at("codex/backgrounds/creation",800,450,1600,900)
 shade(.69)
 btn("Armory",145,54,226,["forge","item",forge_kind])
 btn("Collection",385,54,222,["forge","collection"])
 outlined("Guildmate Details",800,52,39)
 for side in [-1,1]:gilded_line(800+236*side,52,side,49)
 wallet()
 draw_line(Vector2(44,101),Vector2(1556,101),EDGE,1.3)
 jewel(800,101,7,GOLD)
 guild_box(Rect2(44,130,438,634),true)
 guild_box(Rect2(505,130,446,634))
 guild_box(Rect2(974,130,582,634))
 var face=tex("guild/faces/"+rules.heroes[selected])
 draw_texture_rect_region(face,Rect2(54,140,418,296),Rect2(0,0,face.get_width(),face.get_height()*.708))
 fade_rect(Rect2(54,311,418,126),"100d1900","161320ff")
 outlined(NAMES[selected],263,369,36)
 txt(ROLE[selected],263,410,19,GOLD)
 var capped=level(selected)>=100
 var xp=save_data.xp[selected]%600
 txt("Level "+str(level(selected)),82,474,24,LIGHT,-1)
 txt("MAX" if capped else "%d / 600 XP" % xp,444,474,17,GOLD,1)
 bevel(Rect2(82,499,362,14),5,Color("151019"),EDGE,1.5)
 if capped or xp>0:fade_rect(Rect2(85,502,356 if capped else 356*xp/600.0,8),"fff2ae","ca7e22")
 for row in 3:
  var j=[1,0,2][row]
  var y=553+row*41
  txt(["Attack","Health","Healing bonus" if selected==7 else "Skill damage"][j],82,y,19,SUB,-1)
  txt(as_number(forge_value(j,forge_rank(j)))+("%" if j==2 else ""),443,y,21,LIGHT,1)
 cta("Train for XP",263,710,334,["go","dungeons"])
 txt("Equipment",535,175,27,GOLD,-1,true)
 txt("Equipped",916,176,16,GREEN,1)
 draw_line(Vector2(529,215),Vector2(928,215),EDGE,1)
 for i in 5:
  var k=SLOT_RANK[i]
  var y=269+102*i
  var box=Rect2(518,y-50,420,99)
  var over=box.has_point(get_local_mouse_position())
  if over:draw_rect(box,Color("ac7d3729"))
  if i:draw_line(Vector2(533,y-51),Vector2(923,y-51),Color("69513c"),1)
  var tier=equipped_grade(selected,i)
  var tint=RARITY_COLORS[tier]
  bevel(Rect2(534,y-38,76,76),9,Color("18121f").lerp(tint,.13),GOLD if over else tint,1.8)
  image_at(loadout_icon(selected,i),572,y,69)
  txt(["Weapon","Head","Body","Feet","Accessory"][i]+"   •   "+RARITIES[tier],629,y-17,16,tint,-1)
  txt(loadout_name(selected,i),629,y+13,20,LIGHT,-1)
  txt("+"+str(item_rank(selected,i)),880,y,18,GREEN,1)
  draw_polyline(PackedVector2Array([Vector2(903,y-8),Vector2(911,y),Vector2(903,y+8)]),GOLD,2.4,true)
  mark(box,["forge","item",k])
 txt("Skills",1006,175,27,GOLD,-1,true)
 image_at(CORE,1322,173,30)
 txt("Mastery   +"+str(forge_rank(2)),1519,174,18,Color("c7c2ff"),1)
 draw_line(Vector2(998,215),Vector2(1532,215),EDGE,1)
 for i in 4:
  var y=272+108*i
  var skill_name=KIT[selected][i]
  var key="spark_node" if skill_name=="chain_spark" else skill_name
  var fr=art.fx[key].at[ICON_FRAME.get(key,0)]
  var size=Vector2(fr[2],fr[3])*69.0/maxf(fr[2],fr[3])
  var col=Color("90cdef") if i!=3 else GOLD
  if i:draw_line(Vector2(1000,y-54),Vector2(1526,y-54),Color("69513c"),1)
  bevel(Rect2(1005,y-40,80,80),10,Color("110e19"),col)
  aura(Vector2(1045,y),40,40,Color(col,.27))
  draw_texture_rect_region(tex("guild/fx/"+key),Rect2(Vector2(1045,y)-size*.5,size),Rect2(fr[0],fr[1],fr[2],fr[3]),Color(1.6,1.6,1.6))
  txt(skill_name.capitalize(),1104,y-18,22,LIGHT,-1)
  txt(str(CD[i]).trim_suffix(".0")+" s",1518,y-18,17,col,1)
  txt(FORGE_SKILLS[selected][i],1104,y+16,16,SUB,-1)
 cta("Upgrade Mastery",1265,704,347,["forge","item",2])
 draw_line(Vector2(47,791),Vector2(1553,791),EDGE,1.2)
 crest_button("bag_open","Backpack",199,842,288,69,["open_bag"])
 for j in save_data.owned.size():
  var id=save_data.owned[j]
  var x=800+(j-(save_data.owned.size()-1)*.5)*110
  face_select(id,x,845,75,id==selected,["select",id])
 btn("Recruit",1410,845,262,["go","roster"])


func quest_menu():
 head("Quest Board","Village","forest")
 for i in 3:
  var x=51+i*505
  var done=save_data.quests & (1<<i)
  panel(Rect2(x,190,477,498),i==selected_q)
  draw_texture_rect(getres("maps/"+"forest.jpg"),Rect2(x+10,202,457,208),false,Color(.84,.81,.88))
  var id=["mountain_wolf","troll_chief","fallen_champion"][i]
  sprite(tex("foes/"+id),beasts[id].stand[int(age*5)%8],Vector2(x+239,393),1.1,false)
  txt(QUESTS[i],x+239,454,29,GOLD,0,true)
  txt(QUEST_COPY[i],x+239,504,21)
  txt(["Scout   •   Lv. 1","Veteran   •   Lv. 5","Elite   •   Lv. 10"][i],x+239,548,19,SUB)
  var coins=[650,1050,1475][i] if done else DROPS[i]
  txt(("Replay" if done else "First clear")+"   •   "+str(coins)+" gold",x+239,596,21,GREEN)
  txt(str(350+i*200)+" XP per hero",x+239,641,19,SUB)
  mark(Rect2(x,190,477,498),["choose",i])
 teamstrip(797)
 txt("Two waves",1023,797,20,SUB)
 cta("Accept Quest",1333,798,373,["start",0])
func arena_buttons(y):
 for i in 3:crest_button(["practice","monster","tower"][i],MODENAMES[i],350+i*450,y,372,87,["tab",i],arena_tab==i)

func training():
 if arena_tab==2:
  tower_menu()
  return
 head("Suncrest Colosseum","Village","sunpit")
 arena_buttons(192)
 if arena_tab==0:
  panel(Rect2(52,272,1496,440),false,Color("110e19d9"))
  txt("Choose your fighter",310,322,26,GOLD,0,true)
  txt("Practice opponent",1288,322,26,GOLD,0,true)
  for i in 8:
   var x=(i%4)*123
   var y=409+int(i/4.0)*121
   face_select(i,126+x,y,90,i==test_hero and not practice_party,["spar",i])
   face_select(i,1104+x,y,90,i==opponent,["opponent",i])
  btn("Use my party",311,644,300,["party_spar"],practice_party)
  txt(ROLE[opponent],1289,643,22,GOLD)
  var me=save_data.party[0] if practice_party else test_hero
  hero(me,Vector2(699,566),Vector2.RIGHT,"stand",-1,1.32)
  hero(opponent,Vector2(906,566),Vector2.LEFT,"stand",-1,1.32)
  txt("VS",800,457,30,GOLD,0,true)
  txt(("Party of "+str(save_data.party.size())) if practice_party else NAMES[me],699,612,20)
  txt(NAMES[opponent],906,612,20)
  txt("90 seconds   •   Free practice",800,672,18,SUB)
 else:
  var rank=save_data.arena
  panel(Rect2(280,263,1040,462),true,Color("110e19df"))
  var group=encounter_pack(false,rank)
  var id=group.back() if rank%5==0 else group.front()
  var frame=beasts[id].stand[int(age*4)%8]
  var size=minf(1.39,210.0/maxf(1,-frame[5]))
  oval(Vector2(800,500),116,20,Color("00000076"))
  sprite(tex("foes/"+id),frame,Vector2(800,504),size,false)
  txt("Stage "+str(rank)+" / 100    •    "+id.capitalize(),800,562,32,GOLD,0,true)
  txt("Gold and core rewards left today   •   "+str(maxi(0,3-save_data.paid))+" / 3",800,620,24)
  txt("Boss every fifth stage. Major boss every tenth.",800,667,21,SUB)
 teamstrip(807)
 cta(["Begin Practice","Fight"][arena_tab],1314,806,359,["start",arena_tab+4])
func dungeons():
 image_at("codex/backgrounds/creation",800,450,1600,900)
 draw_rect(Rect2(0,0,1600,900),Color("090714c9"))
 draw_rect(Rect2(0,0,1600,85),Color("0907169c"))
 var cursor=get_local_mouse_position()
 btn("Village",139,43,217,["go","village"])
 image_at("codex/hud/map",604,43,55)
 txt("Daily Dungeons",833,43,41,LIGHT,0,true)
 for side in [-1,1]:
  var point=Vector2(800+side*254,45)
  draw_colored_polygon(PackedVector2Array([point-Vector2(0,2),point+Vector2(182*side,0),point+Vector2(0,2)]),GOLD)
  daily_gem(point,4,GOLD)
 wallet(false)
 daily_rule(34,1566,85)
 daily_gem(Vector2(800,85),6,GOLD)
 txt("Each dungeon allows two attempts per day across all ten levels. Attempts reset at midnight.",800,113,19,LIGHT)
 var tones=[Color("ffd36a"),Color("83ecff"),Color("e9a6ff")]
 var icons=["codex/kit/icons/gold","codex/kit/icons/exp",CORE]
 var cap=int(rules.daily_attempts)
 for i in 3:
  var x=50+i*510
  var center=x+240
  var card=Rect2(x,160,480,424)
  var hover=card.has_point(cursor)
  var selected=chosen_d==i
  var tone=tones[i]
  if selected:
   for n in range(1,6):
    draw_rect(card.grow(n*2),Color(1,.7,.23,.16-.026*n),false,2)
  panel(card,selected or hover,Color("15121dfa"))
  draw_rect(Rect2(x+6,166,468,412),Color("85634099"),false,1)
  daily_battle(i,x,tone)
  var src=Rect2(22,[44,551,1058][i],980,428)
  draw_texture_rect_region(tex("dframes"),Rect2(x+4,155,472,237),src,Color.WHITE if selected or hover else Color(.86,.86,.94))
  draw_line(Vector2(x+9,391),Vector2(x+471,391),tone,1.5)
  var mid=Vector2(center,391)
  for n in 5:draw_circle(mid,43+n*8,Color(tone,.037))
  daily_gem(mid,47,tone)
  daily_gem(mid,44,Color("12121d"))
  daily_gem(mid,41,Color("b8a384"))
  daily_gem(mid,39,Color("141020"))
  image_at(icons[i],center,391,51)
  txt(["Gold Dungeon","XP Dungeon","Monster Core Dungeon"][i],center,454,27,tone,0,true)
  txt(DUNGEONS[i],center,490,20,LIGHT)
  daily_rule(x+21,x+459,517)
  var left=maxi(0,cap-save_data.runs[i])
  txt("Suggested Lv. "+str([10,5,15][i]+(floor_d-1)*5),x+25,549,18,SUB,-1)
  txt("Attempts",x+311,549,18,SUB,-1)
  txt("%d / %d"%[left,cap],x+453,549,21,LIGHT if left else RED,1)
  if selected:
   panel(Rect2(center-72,141,144,33),true,Color("54321c"))
   txt("SELECTED",center,157,16,GOLD)
  mark(card,["type",i])
 txt("Level",128,653,25,GOLD,0,true)
 for j in 10:
  var x=264+132*j
  var picked=floor_d==j+1
  var hit=Rect2(x-48,605,96,96)
  var hover=hit.has_point(cursor)
  var size=95 if picked else (90 if hover else 82)
  var src=Rect2(887 if picked else 0,0,887,887)
  draw_texture_rect_region(tex("levels"),Rect2(x-size*.5,653-size*.5,size,size),src,Color(1.3,1.24,1.14) if hover else Color.WHITE)
  txt(j+1,x,653,29 if picked else 26,LIGHT)
  mark(hit,["tier",j+1])
 daily_rule(36,1564,717)
 draw_line(Vector2(308,752),Vector2(308,866),Color("896c50"),1)
 txt("Level "+str(floor_d),169,790,29,GOLD,0,true)
 txt("Enemy strength ×%.2f"%dungeon_strength(chosen_d,floor_d),169,830,18,SUB)
 txt("Clear reward",354,771,18,SUB,-1)
 image_at(icons[chosen_d],375,828,43)
 var reward_line=[str(floor_d*850)+" gold",str(floor_d*1200)+" XP",str(floor_d+2)+" monster cores"][chosen_d]
 txt(reward_line,413,828,22,tones[chosen_d],-1)
 txt("Your party",694,771,18,SUB,-1)
 for j in 4:
  var px=724+j*77
  if j<save_data.party.size():
   face_select(save_data.party[j],px,827,57,j==0,["lead",j])
  else:
   panel(Rect2(px-29,798,58,58))
   if j>=save_data.slots:image_at("codex/kit/icons/lock",px,827,29)
   else:txt("+",px,827,26)
 crest_button("roster","Party",1120,810,214,60,["go","roster"])
 if save_data.runs[chosen_d]<cap:
  cta("Enter Dungeon",1402,809,299,["start",chosen_d+1])
  txt("Uses 1 attempt",1402,858,16,SUB)
 else:
  crest_rail("dungeon",1402,809,299,69,Color(.52,.52,.56))
  txt("No entries left",1427,809,18,SUB,0,true)

func daily_gem(pt,r,tint):
 draw_colored_polygon(PackedVector2Array([pt-Vector2(0,r),pt+Vector2(r,0),pt+Vector2(0,r),pt-Vector2(r,0)]),tint)

func daily_rule(x0,x1,y):
 for k in 16:
  var dx=(x1-x0)/16.0
  draw_line(Vector2(x0+dx*k,y),Vector2(x0+dx*(k+1),y),Color(.85,.66,.35,.05+sin((k+.5)*PI/16)*.74),1.4)

func daily_battle(i,x,tone):
 var field=getres("maps/"+AREAS[i]+".jpg")
 var crop=Rect2(field.get_size()*Vector2(.057,.04),field.get_size()*Vector2(.886,.786))
 draw_texture_rect_region(field,Rect2(x+13,174,454,209),crop,Color(1.15,1.13,1.18))
 var beat=age*2.2+i
 var boss=BOSSES[i]
 var spot=Vector2(x+[259,300,287][i],306)
 oval(spot,64,16,Color("0b081d98"))
 oval(spot,60,15,Color(tone,.18))
 draw_set_transform(spot,0,Vector2(1,.28))
 draw_arc(Vector2.ZERO,59+2*sin(beat),0,TAU,40,Color(tone,.9),1.8,true)
 draw_set_transform(Vector2.ZERO)
 var pose=beasts[boss].attack1
 sprite(tex("foes/"+boss),pose[[2,4,4][i]%pose.size()],spot+Vector2(0,1.8*sin(beat)),.48,true)
 if i==0:
  daily_pose(0,x+171,322,"attack",4,.44)
  daily_pose(1,x+372,340,"ground_breaker",4,.41,true)
  daily_flash("whirl",3,x+181,293,80,beat)
  daily_flash("ground_breaker",10,x+308,335,95,beat)
  for j in 3:image_at(COIN,x+86+j*16,349-(j%2)*10+sin(beat+j)*2,15)
 elif i==1:
  daily_pose(0,x+172,331,"flurry",3,.49)
  daily_flash("flurry",14,x+232,292,102,beat)
  for j in 5:image_at("codex/kit/icons/exp",x+[97,137,322,371,219][j], [302,346,352,310,245][j]+sin(beat+j)*4,17)
 else:
  daily_pose(2,x+79,325,"split_arrow",8,.38)
  daily_pose(1,x+359,345,"attack",4,.41,true)
  daily_pose(0,x+179,319,"ultimate",7,.43)
  daily_flash("magic_arrow",1,x+132+11*sin(beat),291,48,beat)
  daily_flash("sun_spear",12,x+233,277,72,beat)
  daily_flash("ground_breaker",10,x+294,342,86,beat)
  for j in 3:image_at(CORE,x+380+j*16,260-(j%2)*10+sin(beat+j)*2,20)
 for j in 11:
  var spark=Vector2(x+50+fposmod(71*j+age*4,377),222+fposmod(83*j-age*17,140))
  draw_circle(spark,1.1+sin(beat+j)*.7,Color(tone,.82))

func daily_pose(id,x,y,act,cell,scale_factor,flip=false):
 var p=Vector2(x,y)
 oval(p,26,6,Color("08071ca3"))
 sprite(tex("guild/"+rules.heroes[id]),art.people[rules.heroes[id]][act].at.east[cell],p,scale_factor,flip,Color(1.2,1.18,1.18))

func daily_flash(name_key,idx,x,y,w,t):
 var fr=art.fx[name_key].at[idx]
 var h=w*fr[3]/fr[2]
 draw_texture_rect_region(tex("guild/fx/"+name_key),Rect2(x-w*.5,y-h*.5,w,h),Rect2(fr[0],fr[1],fr[2],fr[3]),Color(1.35,1.24,1.17,.85+.15*sin(t)))

func profiles():
 head("Save Profiles")
 panel(Rect2(275,209,1050,516),true)
 txt("Switch to "+("Journey" if qa else "the QA save")+"?",800,290,36,GOLD,0,true)
 txt("Journey begins with Halla and one party slot.",800,371,24)
 txt("QA starts with four heroes, all slots and 200,000 gold.",800,423,24)
 txt("Gold, upgrades, victories and entry limits are saved separately.",800,489,21,SUB)
 btn("Stay here",599,613,255,["go","village"])
 cta("Switch save",976,614,315,["toggle"])
func music_key(k):
 if k==KEY_ESCAPE:enter(music_origin)
 elif k in [KEY_UP,KEY_DOWN]:choose_music(posmod(music_choice+(1 if k==KEY_DOWN else -1),4))
 elif k>=KEY_1 and k<=KEY_4:choose_music(k-KEY_1)
 elif k in [KEY_LEFT,KEY_RIGHT]:set_music_volume(music_volume+(1 if k==KEY_RIGHT else -1))
 elif k==KEY_M:execute(["mute"])

func music_screen():
 title_landscape()
 shade(.64)
 fade_rect(Rect2(0,0,1600,293),"060413cc","06041300")
 btn("Back",157,61,226,["music_back"])
 outlined("Music Themes",800,65,46)
 for s in [-1,1]:gilded_line(800+236*s,65,s,168)
 txt("Select a theme to play throughout your journey.",800,122,20,SUB)
 var covers=["forest","throne","guild","solarium"]
 for i in 4:
  var y=222+126*i
  var area=Rect2(284,y-54,1032,108)
  var active_track=music_choice==i
  var audible=active_track and not muted and music_volume>0
  var hot=area.has_point(get_local_mouse_position())
  guild_box(area,active_track or hot,active_track)
  var scene=getres("maps/"+covers[i]+".jpg")
  var crop=scene.get_width()*(90.0/253.0)
  draw_texture_rect_region(scene,Rect2(294,y-45,253,90),Rect2(0,(scene.get_height()-crop)*.44,scene.get_width(),crop))
  draw_rect(Rect2(294,y-45,253,90),EDGE,false,1.0)
  var pt=Vector2(554,y)
  guild_diamond(pt,23,Color("4a2331") if active_track else DARK,GOLD if active_track else EDGE)
  txt(i+1,554,y,18,GOLD)
  txt(MUSIC_NAMES[i],616,y,31,GOLD if active_track else LIGHT,-1,true)
  if audible:
   for bar_id in 7:
    var amp=8+absf(sin(age*4.0+bar_id*.68))*19+absf(cos(age*2.7+bar_id*2.0))*7
    draw_rect(Rect2(965+bar_id*7,y-amp*.5,4,amp),GOLD)
  if active_track:txt("Playing" if audible else "Selected",1079,y,18,GOLD)
  elif hot:txt("Play",1079,y,18,LIGHT)
  var duration=ceili(getres("art/audio/music/"+MUSIC_FILES[i]+".ogg").get_length())
  txt("%d:%02d"%[int(duration/60),duration%60],1234,y,20,SUB)
  mark(area,["choose_music",i])
 guild_box(Rect2(284,694,1032,126))
 txt("Music volume",331,757,21,LIGHT,-1)
 for j in 11:
  var x=552+j*35
  var lit=j<=music_volume and j>0
  if j==0:txt("Off",x,757,17,GOLD if music_volume==0 else SUB)
  else:
   var height=18+j*2
   var over=Rect2(x-17,727,34,60).has_point(get_local_mouse_position())
   bevel(Rect2(x-12,757-height*.5,24,height),4,GOLD if lit else Color("241b2b"),LIGHT if over else EDGE,1)
  mark(Rect2(x-17,727,34,60),["music_level",j])
 txt(str(music_volume*10)+"%",973,757,20,GOLD)
 btn("Sound "+("off" if muted else "on"),1166,757,241,["mute"])
 txt("All sound is muted. Select the sound button to unmute." if muted else "1–4 or ↑ ↓ to select    •    ← → for volume    •    Esc to return",800,859,18,GOLD if muted else SUB)

func guide():
 head("Field Guide")
 panel(Rect2(173,182,1254,530))
 for j in HELPLINES.size():
  txt(str(j+1),224,238+j*60,20,GOLD)
  txt(HELPLINES[j],271,238+j*60,21,LIGHT,-1)
 btn("Sound "+("off" if muted else "on"),446,790,291,["mute"])
 crest_button("kit_music","Music",800,790,288,70,["music_menu"])
 btn("Title screen",1154,790,291,["title"])


func spend(price,key="gold"):
 if save_data[key]<price:
  notify("You need %d more %s." % [price-save_data[key],key])
  return false
 save_data[key]-=price
 return true
func execute(a):
 match a[0]:
  "estate":estate_action(a)
  "open_bag":open_pack(screen=="fight")
  "walk_to":
   enter("village")
   visit_stop(a[1])
  "forge":forge_action(a)
  "rally":issue_order(a[1])
  "title":open_title()
  "new_game":
   if qa:profile(false)
   if save_data.begun:choose_journey(journey_count+1)
   save_data.begun=true
   persist()
   selected_q=0
   floor_d=1
   chosen_d=0
   arena_tab=0
   practice_party=true
   auto_attack=true
   begin_intro()
  "skip_intro":end_intro()
  "next_line":intro_advance()
  "launch":
   profile(a[1])
   enter("village")
   say(save_data.party[0],"start_1",true)
  "saves":
   slot_view=journey
   enter("saves")
  "browse":slot_view=wrapi(slot_view+a[1],1,journey_count+1)
  "load_slot":
   choose_journey(slot_view)
   enter("village")
  "toggle":
   profile(not qa)
   if not qa and not save_data.begun:
    execute(["new_game"])
    return
   enter("village")
   notify("QA save loaded" if qa else "Journey loaded")
  "music_menu":
   music_origin=screen
   enter("music")
  "music_back":enter(music_origin)
  "choose_music":choose_music(a[1])
  "music_level":set_music_volume(a[1])
  "mute":
   muted=not muted
   voice_bus.stop()
   AudioServer.set_bus_mute(0,muted)
   music_update(0)
   audio_save()
  "select":
   selected=a[1]
   if selected in save_data.owned:say(selected,"start_1")
  "recruit":
   if selected in save_data.owned or not spend(int(rules.recruit[selected])):return
   save_data.owned.append(selected)
   if save_data.party.size()<save_data.slots:save_data.party.append(selected)
   notify(NAMES[selected]+(" joined the party." if selected in save_data.party else " joined the guild in reserve."))
   say(selected,"start_1",true)
   persist()
  "reserve":
   if save_data.party.size()<=1:
    notify("Keep at least one guildmate in your party.")
    return
   save_data.party.erase(selected)
   persist()
  "deploy","swap":
   if selected not in save_data.owned or selected in save_data.party:return
   if save_data.party.size()<save_data.slots:save_data.party.append(selected)
   elif a[0]=="swap":save_data.party[0]=selected
   say(selected,"start_1",true)
   persist()
  "unlock":
   var n=save_data.slots
   if n<4 and spend(int(rules.slots[n])):
    save_data.slots+=1
    notify("Slot %d unlocked. Choose a guildmate to deploy." % save_data.slots)
    persist()
  "gear":
   var j=a[1]
   var v=forge_rank(j)
   if selected in save_data.owned and v<15 and spend((v+1)*[420,375,2][j],"cores" if j==2 else "gold"):
    upgrade_fitted(selected,j)
    persist()
    notify(NAMES[selected]+"   •   "+GEAR[j]+" +"+str(v+1))
  "choose":selected_q=a[1]
  "chapter":
   if screen=="campaign":campaign_index=clampi(a[1],0,CHAPTERS.size()-1)
  "tab":arena_tab=a[1]
  "tour":
   tour_room=tower_theme(save_data.tower)
   tour_floor=posmod(save_data.tower-1,50)+1
   enter("floor_tour")
  "tour_room":
   tour_room=a[1]
   tour_floor=1+tour_room*10 if tour_room<5 else 1
  "tour_level":tour_floor=a[1]
  "spar":
   test_hero=a[1]
   practice_party=false
  "opponent":opponent=a[1]
  "party_spar":practice_party=true
  "type":chosen_d=a[1]
  "tier":floor_d=a[1]
  "start":
   var m=a[1]
   var rank=campaign_index+1 if m==7 else (floor_d if m in [1,2,3] else (save_data.arena if m==5 else (save_data.tower if m==6 else 1)))
   combat(m,rank)
  "pause":paused=not paused
  "auto":toggle_auto()
  "next_floor":advance_tower()
  "retry_tower":
   if mode==6 and screen=="fight" and result=="Defeat":fight_tower_floor()
  "skill":skill(team[active],a[1])
  "dodge":dodge()
  "switch":switch_to(a[1])
  "leave":enter(returning)
  _:super.execute(a)
func open_title():
 voice_bus.stop()
 profile(false)
 title_index=0
 at_title=0
 enter("title")
func end_intro():
 if screen!="intro":return
 voice_bus.stop()
 pos=Vector2(1800,1320)
 way=Vector2.DOWN
 enter("village")
 say(0,"start_1",true)
func title_actions():
 var opts=[]
 if save_data.begun:opts.append(["Continue",["launch",false]])
 opts.append(["New Game",["new_game"]])
 if journey_count>1:opts.append(["Load Journey",["saves"]])
 return opts
func title_landscape():
 var drift=sin(age*.13)*7+clampf((get_local_mouse_position().x-800)/800,-1,1)*3
 image_at("codex/menu/sky",800,450,1632,918)
 var birds=tex("codex/menu_anim/birds")
 draw_texture_rect_region(birds,Rect2(fposmod(80+age*67,2010)-118,215+31*sin(age*.46),183,183),Rect2(int(age*6)%4*128,0,128,128),Color(.52,.44,.52,.94))
 for j in 4:
  image_at("codex/menu/layers/"+["mountains","castle","village","trees"][j],800+drift*(j+1)*.56,450,1650,929)
 draw_rect(Rect2(0,0,1600,900),Color("11081925"))
 for j in 24:
  var size=18+(j%4)*4
  var v=Vector2(fposmod(j*337+age*(21+j%4*11)+47*sin(age*1.4+j),1710)-58,fposmod(j*173+age*(38+j%6*8),1060)-110)
  draw_texture_rect_region(tex("codex/menu_anim/leaf"),Rect2(v,Vector2(size,size)),Rect2((int(age*4)+j)%4*48,0,48,48),Color(1,1,1,.76))
func title_screen():
 title_landscape()
 var y=12*pow(1.0-minf(1,at_title/1.2),2)
 image_at("codex/kit/ui/death_emblem",800,153+y+sin(age*1.5)*3,200)
 outlined("Guildfall",800,311+y,117,Color("ffdfa1"))
 for s in [-1,1]:
  draw_line(Vector2(800+s*69,392),Vector2(800+s*312,392),Color("422124"),4)
  draw_line(Vector2(800+s*69,391),Vector2(800+s*312,391),GOLD,1.4)
 image_at("ui/kit/talk_crown",800,391,151,34)
 var opts=title_actions()
 for j in opts.size():
  var at=513+j*98
  var key={"new_game":"start_game","launch":"journey","saves":"loadslot"}[opts[j][1][0]]
  crest_button(key,opts[j][0],800,at,410,84,opts[j][1],j==title_index,28)
 if save_data.begun:
  var lead_id=save_data.party[0]
  outlined("Journey "+str(journey)+"   •   "+NAMES[lead_id]+"   Lv. "+str(level(lead_id)),800,450,18)
 btn("Sound "+("off" if muted else "on"),147,837,215,["mute"],false,50,19)
 crest_button("kit_music","Music",1193 if developer_tools else 1451,837,226,61,["music_menu"])
 if developer_tools:btn("QA save",1453,837,215,["launch",true],false,50,19)
 if at_title<.5:shade(.7*(1-at_title*2.0))
func save_list():
 title_landscape()
 shade(.65)
 panel(Rect2(298,145,1004,612))
 txt("Load Journey",800,232,46,GOLD,0,true)
 var src="user://journey.json" if slot_view==1 else "user://journey%d.json"%slot_view
 var data=JSON.parse_string(FileAccess.get_file_as_string(src))
 txt("Journey "+str(slot_view)+" of "+str(journey_count),800,312,25,LIGHT)
 if data is Dictionary and data.has("party"):
  for j in data.party.size():
   framed_face(int(data.party[j]),800+130*(j-(data.party.size()-1)*.5),434,107)
  txt("%d gold     •     %d cores" % [data.gold,data.cores],800,549,24,GOLD)
  cta("Continue",998,662,328,["load_slot"])
 btn("Previous",470,310,227,["browse",-1])
 btn("Next",1130,310,227,["browse",1])
 btn("Back",602,662,268,["title"])

# Aurelis hall. The desks and notice board share the village's live destinations.
func guild_diamond(p,size,fill,border):
 var points=PackedVector2Array([p+Vector2.UP*size,p+Vector2.RIGHT*size,p+Vector2.DOWN*size,p+Vector2.LEFT*size])
 draw_colored_polygon(points,fill)
 points.append(points[0])
 draw_polyline(points,border,1.7,true)

func guild_box(r,bright=false,red=false):
 var cut=12.0
 var ink=GOLD if bright else Color("bb996c")
 for j in 3:
  var box=r.grow(-4.5 if j==2 else 0.0)
  if j==0:box.position.y+=5
  var l=box.position.x
  var t=box.position.y
  var b=box.end.y
  var e=box.end.x
  var pts=PackedVector2Array([Vector2(l+cut,t),Vector2(e-cut,t),Vector2(e,t+cut),Vector2(e,b-cut),Vector2(e-cut,b),Vector2(l+cut,b),Vector2(l,b-cut),Vector2(l,t+cut)])
  if j==0:
   draw_colored_polygon(pts,Color("08041499"))
   continue
  if j==1:
   var topcol=Color("62252f") if red else Color("26202e")
   var basecol=Color("34151e") if red else Color("120f19")
   draw_polygon(pts,PackedColorArray([topcol,topcol,topcol,basecol,basecol,basecol,basecol,topcol]))
  pts.append(pts[0])
  draw_polyline(pts,ink if j==1 else Color(ink,.46),2.1 if j==1 else 1.0,true)
  cut=9.5

func guild_sign(x,y,w,caption,detail,icon_path,route,hotspot,highlight):
 var r=Rect2(x-w*.5,y-35,w,70)
 var lit=r.has_point(get_local_mouse_position()) or hotspot.has_point(get_local_mouse_position())
 var color=GOLD if lit or highlight else Color("caab7b")
 if lit:r.position.y-=3
 y=r.get_center().y
 guild_box(r,highlight or lit,highlight or lit)
 for side in [-1,1]:guild_diamond(Vector2(x+side*w*.5,y),3.5,color,color)
 var tip=Vector2(x,y+36)
 draw_colored_polygon(PackedVector2Array([tip-Vector2(12,0),tip+Vector2(0,12),tip+Vector2(12,0)]),color)
 image_at(icon_path,r.position.x+39,y,47)
 txt(caption,x+25,y-11,21,GOLD if highlight or lit else LIGHT,0,true)
 txt(detail,x+25,y+14,16,Color("efcf90"))
 var act=["forge","details"] if route=="shop" and screen=="shop" else ["go",route]
 mark(r.grow(3),act)
 mark(hotspot,act)

func guild_mission_strip():
 var cleared=(save_data.quests & (1<<selected_q))!=0
 var reward_gold=[650,1050,1475][selected_q] if cleared else DROPS[selected_q]
 var r=Rect2(212,720,1176,140)
 guild_box(r,true)
 guild_box(Rect2(227,734,117,111))
 image_at("ui/kingdom/crest_ironridge",285,790,94)
 txt("Replay mission" if cleared else "Selected mission",370,754,17,GOLD,-1)
 txt(QUESTS[selected_q],370,792,25,LIGHT,-1,true)
 txt("Lv. %d    •    %d / 4 deployed" % [[1,5,10][selected_q],save_data.party.size()],370,827,18,SUB,-1)
 draw_line(Vector2(712,744),Vector2(712,835),EDGE,1.3)
 txt("Rewards",746,762,18,GOLD,-1)
 image_at(COIN,764,808,36)
 txt(reward_gold,791,808,20,LIGHT,-1)
 image_at("codex/kit/icons/exp",882,808,36)
 txt("%d XP" % (350+200*selected_q),906,808,20,LIGHT,-1)
 cta("Accept Mission",1183,790,333,["start",0])
 for side in [-1,1]:
  var p=Vector2(800+side*635,790)
  var target=Rect2(p-Vector2(35,35),Vector2(70,70))
  guild_diamond(p,28,Color("5b2931") if target.has_point(get_local_mouse_position()) else Color("211a24"),GOLD)
  var arrow=PackedVector2Array([p+Vector2(-side*4,-9),p+Vector2(side*5,0),p+Vector2(-side*4,9)])
  draw_polyline(arrow,GOLD,3,true)
  mark(target,["choose",posmod(selected_q+side,QUESTS.size())])

func guild_menu():
 bg("guild")
 var leader=save_data.party[0]
 var members=[6,1,0,2,7,4]
 var index=members.find(leader)
 if index>=0:members[index]=4
 var spots=[Vector2(232,638),Vector2(399,611),Vector2(1245,636),Vector2(547,692),Vector2(1060,697)]
 var dirs=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]
 for i in spots.size():
  oval(spots[i],54,12,Color("090511a6"))
  hero(members[i],spots[i],dirs[i],"stand",-1,1.0)
 var center=Vector2(800,636)
 oval(center,82,21,Color("ffb34f30"))
 oval(center,63,16,Color("1007119f"))
 ring(center,83+sin(age*3)*1.5,Color("f3bf67"))
 hero(leader,center,Vector2.UP,"stand",-1,1.08)
 for i in 40:
  var mote=Vector2(75+fposmod(93*i+6*sin(i+age),1430),112+fposmod(i*112-age*19,594))
  draw_circle(mote,1.4,Color(1,.82,.45,.37+.32*sin(i+age*2)))
 btn("Village",141,50,215,["go","village"])
 outlined("Aurelis Guild Hall",800,48,39)
 for side in [-1,1]:
  var p=Vector2(800+230*side,48)
  draw_line(p,p+Vector2(111*side,0),Color("dfb675"),1.3,true)
  guild_diamond(p,3.5,GOLD,GOLD)
 wallet()
 var remaining=8-save_data.owned.size()
 var pending=0
 for i in QUESTS.size():
  if (save_data.quests & (1<<i))==0:pending+=1
 var detail="%d new missions" % pending if pending>1 else ("1 new mission" if pending==1 else "Replay missions")
 guild_sign(308,170,351,"Recruit Guildmates","%d available" % remaining if remaining else "Manage party","ui/icons/item/guild_badge","roster",Rect2(121,209,366,290),false)
 guild_sign(800,152,300,"Mission Board",detail,"codex/achievements/contracts","quests",Rect2(648,200,304,260),true)
 guild_sign(1278,170,299,"Armory","Weapons & armor","codex/kit/icons/attack","shop",Rect2(1096,209,378,287),false)
 guild_mission_strip()


# Village world positions are feet in pixels. Only the view and pointer use camera coordinates.
var town=JSON.parse_string(FileAccess.get_file_as_string("res://willowbrook.json"))
var streets=AStarGrid2D.new()
var paths_ready=false
var walking_path=PackedVector2Array()
var stop_name=""
var blocked=[]
var talking_target=-1
var outdoor=[]
var outdoors_clock=0.0
const MAP_OFFSET=Vector2(165,85)
const MAP_FACTOR=.353
func pair(v):return Vector2(v[0],v[1])
func world_box(v):return Rect2(v[0],v[1],v[2],v[3])
func setup_world():
 if paths_ready:return
 streets.region=Rect2i(0,0,181,111)
 streets.cell_size=Vector2(20,20)
 streets.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 streets.update()
 for rect in town.collision:blocked.append(world_box(rect).grow(13))
 for x in 181:
  for y in 111:
   if not can_stand(Vector2(20*x,20*y)):streets.set_point_solid(Vector2i(x,y),true)
 for i in 5:
  outdoor.append({"p":pair(town.npc[i]),"act":"idle","left":false})
 paths_ready=true
func can_stand(p):
 if not world_box(town.bounds).has_point(p):return false
 for b in blocked:
  if b.has_point(p):return false
 return true
func cell_for(pt):
 var here=Vector2i((pt/20.0).round())
 for radius in 24:
  for dy in range(-radius,radius+1):
   for dx in range(-radius,radius+1):
    if maxi(absi(dx),absi(dy))!=radius:continue
    var v=here+Vector2i(dx,dy)
    if streets.is_in_boundsv(v) and not streets.is_point_solid(v):return v
 return Vector2i(90,66)
func world_cam():return (pos-Vector2(800,427 if npc_id>=8 else 656)).clamp(Vector2.ZERO,Vector2(2000,1300)).round()
func world_name(k):
 if k.begins_with("home"):return HOME_NAMES[int(k.substr(4))]
 return {"guild":"Guild Hall","shop":"Armory","quests":"Quest Board","dungeons":"Dungeons","arena":"Arena Road","estate":"My Home"}.get(k,"")
func route_to(point,k="",person=-1):
 setup_world()
 stop_name=k
 talking_target=person
 var path=streets.get_point_path(cell_for(pos),cell_for(point))
 walking_path.clear()
 for i in path.size():
  if i==0 and pos.distance_to(path[0])<7:continue
  if i>0 and i+1<path.size() and path[i]-path[i-1]==path[i+1]-path[i]:continue
  walking_path.append(path[i])
 if walking_path.size()==0:walking_path.append(pos)
 goal=walking_path[-1]
func visit_stop(k):
 var door=pair(town.sites[k].door)
 route_to(door,k)
func find_speaker(i):
 var p=outdoor[i].p
 var arrival=p+Vector2(104 if pos.x>p.x else -104,20)
 if not can_stand(arrival):arrival=p+Vector2(0,94)
 if not can_stand(arrival):arrival=p-Vector2(0,84)
 route_to(arrival,"",i)
func halt_walk():
 walking_path.clear()
 stop_name=""
 talking_target=-1
 goal=Vector2.ZERO
 moving=false
func arrive():
 var k=stop_name
 var id=talking_target
 halt_walk()
 if id>=0:
  way=pos.direction_to(outdoor[id].p)
  npc_talk(id+8)
 elif k.begins_with("home"):open_home(int(k.substr(4)))
 elif k!="":
  way=Vector2.UP
  snd("portal" if k=="dungeons" else "gate",-18)
  enter(k)
func nearest_stop():
 var target=""
 var dist=200.0
 for i in outdoor.size():
  var d=pos.distance_to(outdoor[i].p)
  if d<dist:
   target=str(i)
   dist=d
 for key in town.sites:
  var d=pos.distance_to(pair(town.sites[key].door))
  if d<dist:
   target=key
   dist=d
 return target
func interact():
 var dest=nearest_stop()
 if dest=="":notify("Walk closer or press M to pick a destination.")
 elif dest.is_valid_int():find_speaker(int(dest))
 else:visit_stop(dest)
func town_tap(p,full=false):
 var point=(p-MAP_OFFSET)/MAP_FACTOR if full else p+world_cam()
 if full:enter("village")
 for j in outdoor.size():
  var feet=outdoor[j].p
  if Rect2(feet-Vector2(61,164),Vector2(122,184)).has_point(point) or (full and point.distance_to(feet)<75):
   find_speaker(j)
   return
 for k in town.sites:
  var s=town.sites[k]
  if world_box(s.rect).grow(8).has_point(point) or point.distance_to(pair(s.door))<62:
   visit_stop(k)
   return
 if Rect2(0,0,3600,2200).has_point(point):route_to(point)
func tick_neighbors(dt):
 outdoors_clock+=dt
 for i in outdoor.size():
  if talking_target==i or npc_id==i+8 or npc_dancing(i+8):
   outdoor[i].act="idle"
   continue
  var anchor=pair(town.npc[i])
  var t=fposmod(outdoors_clock+i*3.7,23.0)
  var amount=clampf((t-1)/4,0,1)-clampf((t-10)/4,0,1)
  var offset=[Vector2(244,0),Vector2(-248,0),Vector2(176,0),Vector2(-297,0),Vector2(-235,0)][i]
  var target=anchor+amount*offset
  var now=outdoor[i].p
  var next=now.move_toward(target,dt*92)
  if not can_stand(next):next=now
  if now.distance_to(next)>.04:
   outdoor[i].act="walk"
   outdoor[i].left=next.x<now.x
  else:outdoor[i].act="dance" if (i in [0,2,4] and t>=15 and t<22) or (i in [1,3] and t>5 and t<9) else "idle"
  outdoor[i].p=next
func travel(delta):
 setup_world()
 if npc_id>=0:return
 tick_neighbors(delta)
 var dir=keys_dir()
 if dir!=Vector2.ZERO:
  halt_walk()
  way=dir
  var dx=dir*delta*421
  var old=pos
  if can_stand(pos+Vector2(dx.x,0)):pos.x+=dx.x
  if can_stand(pos+Vector2(0,dx.y)):pos.y+=dx.y
  moving=old!=pos
 elif walking_path.size()>0:
  moving=true
  var distance=delta*480
  while distance>0 and walking_path.size()>0:
   var dest=walking_path[0]
   var d=pos.distance_to(dest)
   if d>1:way=pos.direction_to(dest)
   pos=pos.move_toward(dest,distance)
   distance-=d
   if d<.01 or pos.distance_to(dest)<.01:walking_path.remove_at(0)
  if walking_path.is_empty():
   arrive()
   return
 else:moving=false
 if moving and age>=voice_after and age>4:
  say(save_data.party[0],"walk_"+str(randi_range(1,6)))
  voice_after=age+19
func estate_exterior(origin,factor):
 var s=town.sites.estate
 if save_data.home_rank<2:return
 var img=getres("maps/"+s.rank_art[save_data.home_rank-1]+".png")
 draw_texture_rect(img,Rect2(origin+pair(s.origin)*factor,pair(s.overlay_size)*factor),false)
func village():
 setup_world()
 var cam=world_cam()
 draw_texture_rect_region(getres("maps/willowbrook.jpg"),Rect2(0,0,1600,900),Rect2(cam,Vector2(1600,900)))
 estate_exterior(-cam,1.0)
 for l in town.lamps:
  var p=pair(l)-cam
  if Rect2(-60,-60,1720,1020).has_point(p):aura(p,66,79,Color(1,.66,.21,.12+.08*sin(age*6+l[0])))
 var flame=pair(town.portal)-cam
 aura(flame,74,119,Color(.65,.29,1,.29+.16*sin(age*3)))
 var fountain=pair(town.fountain)-cam
 var frame=int(age*9)%16
 draw_texture_rect_region(tex("environments/kingdom/props/fountain"),Rect2(fountain-Vector2(97.5,187.9),Vector2(195,187.9)),Rect2((frame%4)*192,int(frame/4)*185,192,185))
 for i in 55:
  var mote=Vector2(fposmod(78*i+age*12,1600),fposmod(113*i-age*20,900))
  draw_circle(mote,1.3+sin(age+i)*.7,Color(1,.83,.45,.64))
 for k in town.sites:
  var s=town.sites[k]
  var p=pair(s.door)-cam
  var hover=world_box(s.rect).has_point(get_local_mouse_position()+cam)
  if p.x<0 or p.x>1600 or p.y<95 or p.y>1050:continue
  if k=="dungeons":
   if hover:ring(p,52,GOLD)
   continue
  if k=="arena":image_at("codex/kit/icons/attack",p.x,p.y-251+sin(age*3)*5,54)
  var y=p.y-297 if k!="quests" else p.y-166
  if k.begins_with("home"):y=p.y-287
  if k=="arena":y=p.y-193
  if k=="estate":
   p.x=s.label[0]-cam.x
   y=s.label[1]-cam.y
  if y>777:continue
  if p.y>900 and not hover:continue
  if p.y>194:outlined(world_name(k),p.x,maxf(146,y),22 if k.begins_with("home") else 24,GOLD if hover or stop_name==k else LIGHT)
 if goal!=Vector2.ZERO:ring(goal-cam,29,GOLD)
 var order=[0,1,2,3,4,5]
 order.sort_custom(func(a,b):return (pos.y if a==5 else outdoor[a].p.y)<(pos.y if b==5 else outdoor[b].p.y))
 for i in order:
  if i==5:
   var at=pos-cam
   oval(at,50,13,Color("09041999"))
   ring(at,54,GOLD)
   hero(save_data.party[0],at,way,"walk" if moving else "stand",-1,1.07)
   continue
  var pt=outdoor[i].p-cam
  if pt.x<0 or pt.x>1600 or pt.y<100 or pt.y>1000:continue
  draw_villager(i+8,pt,1.0,outdoor[i].act,outdoor[i].left)
  if pt.y>=265 and npc_id!=i+8:outlined(VILLAGERS[i+8][0],pt.x,pt.y-173,18,GOLD)
  if npc_id<0 and pos.distance_to(outdoor[i].p)<190:ink("E   Talk",pt-Vector2(0,199),17,LIGHT)
 fade_rect(Rect2(0,0,1600,155),"090616bf","09061600")
 fade_rect(Rect2(0,704,1600,196),"09061600","070415f2")
 if npc_id>=0:return
 village_overlay()
 var near=nearest_stop()
 if age>=until and npc_id<0:
  var line="WASD or click to walk    •    E to interact    •    M for map    •    I for backpack"
  if stop_name!="":line="Walking to "+world_name(stop_name)
  elif talking_target>=0:line="Meet "+VILLAGERS[8+talking_target][0]
  elif near!="":line="E   "+("Talk to "+VILLAGERS[int(near)+8][0] if near.is_valid_int() else "Enter "+world_name(near))
  ink(line,Vector2(800,752),19,LIGHT)
func town_map():
 setup_world()
 draw_rect(Rect2(0,0,1600,900),Color("0d0915"))
 outlined("Willowbrook",800,42,36)
 btn("Village",141,43,212,["go","village"])
 var dims=Vector2(3600,2200)*MAP_FACTOR
 draw_texture_rect(getres("maps/willowbrook.jpg"),Rect2(MAP_OFFSET,dims),false)
 estate_exterior(MAP_OFFSET,MAP_FACTOR)
 draw_rect(Rect2(MAP_OFFSET,dims),EDGE,false,2)
 for k in town.sites:
  var s=town.sites[k]
  var p=pair(s.door)*MAP_FACTOR+MAP_OFFSET
  var y=p.y-82 if k!="quests" else p.y-41
  var r=Rect2(p.x-91,y-22,182,44)
  if k=="estate":
   p=MAP_OFFSET+pair(s.map_label)*MAP_FACTOR-Vector2(0,11)
   y=p.y
   r=Rect2(p-Vector2(70,20),Vector2(140,40))
  ink(world_name(k),Vector2(p.x,y),18,GOLD if k.begins_with("home") else LIGHT,true)
  mark(r,["walk_to",k])
 for i in 5:
  var p=outdoor[i].p*MAP_FACTOR+MAP_OFFSET
  draw_villager(i+8,p,.37)
  ink(VILLAGERS[i+8][0],p+Vector2(0,11),15,Color("97e5fb"))
 var here=MAP_OFFSET+pos*MAP_FACTOR
 ring(here,21,GOLD)
 hero(save_data.party[0],here,way,"stand",-1,.41)
 crest_arrow(here-Vector2(0,74))
 txt("Choose a building or resident to walk there.    •    M to close",800,882,17,GOLD)


# Willowbrook residents. Each entry has a greeting and two independent conversation branches.
const HOME_NAMES=["Miller’s Cottage","The Old Hearth","Smith’s Quarters","The Tailor’s House","Keeper’s Lodge","The Apothecary","The Gem House","The Lantern Inn"]
const VILLAGERS=[
 ["Nell","Miller","Hello, hello! I’ve kept the mill running all night. Every time it stops, I hear boots on the bridge.",
  "Whose boots?","The king’s men used to whistle as they marched. These ones make no sound except the clatter of mail.",
  "Can we help?","Try the North Road contract. When the wagons get through, I can give the children bread again."],
 ["Aldren","Village elder","Ah, hello, young one. Eight wet cloaks drying by my fire, and nobody to tell me where they came from.",
  "Who brought us?","A mage with blue flame on his sleeves. He counted your heartbeats twice before he let go of his staff.",
  "Where is my guild?","They woke before you did. Ask at the Guild Hall. Some of them left word there before they took the road."],
 ["Bram","Smith","Good steel is honest. People are not. See the notch beneath your spearhead? A sword caught it.",
  "Can you mend it?","I left my finest tools at the Armory. Spend gold there to sharpen a weapon or strengthen your armor.",
  "What struck it?","A royal sword. I know the grooves. I used to make them for the guard before the dead took their posts."],
 ["Silas","Tailor","Oh, those sleeves! Come in, quickly. The seam tells me you once wore the crown’s colors.",
  "Is it that obvious?","There are six stitch holes where the old crest used to be. The palace paid extra for every one.",
  "Make us a banner?","When all eight of you stand together again, bring me a scrap of cloth from each cloak. I’ll sew them into one."],
 ["Oren","Keeper of records","Hush. The books are sleeping. I found something curious in an old royal decree.",
  "What did you find?","A ledger of villages marked for tribute. Willowbrook is next. Somebody crossed out the word gold and wrote souls.",
  "Where can we train?","The Archive of Echoes holds memories of old battles. Enter the XP Dungeon and let your party learn from them."],
 ["Perrin","Apothecary","Do not touch the green one. Is that blue foxglove on your sleeves? Did you come through the marsh?",
  "Do you know Liora?","She took the last of my feverfew to the refugees. If she joins you, protect her. She can bring a fallen ally back.",
  "What about the mist?","Leave a candle burning at your back. If the flame turns green, the hollow beasts are already close."],
 ["Vesta","Gem cutter","Every stone has a story. This one lies. The monster cores from the depths have started to whisper.",
  "What do they say?","Names. Yesterday one spoke mine. I wrapped it in wool and buried it under the step.",
  "Can I use the cores?","Take them to the Armory. Invest them in skill mastery to make your attack skills hit harder."],
 ["Hettie","Innkeeper","Sit down. You look frozen. The stew is hot and nobody here asks for a family name.",
  "Any news?","A rider came from Aurelis last night. She paid for a room, slept in her boots and left before dawn.",
  "Did my friends stay?","A swordsman and an archer. They argued over the last apple, then split it four ways for the children."],
 ["Mara","Market vendor","Fresh bread! Rolls, still warm. For someone who’s been through what you have, just a smile.",
  "How did you know?","The whole market saw that blue flash by the river. We sent blankets up to the elder’s house.",
  "Where’s the gold?","Try the Forgotten Vault in the Gold Dungeon. Its guardian has a heavy swing. Move as soon as you see the red circle."],
 ["Fen","Caravan trader","Hello there. Quiet day, so far. My horses won’t take the north road to Aurelis.",
  "What spooked them?","A pack of hounds with silver collars. Someone trained them to run straight for the driver.",
  "Any advice?","Keep a sturdy fighter up front and let your archer work from behind. You can change leaders even in the middle of a fight."],
 ["Iona","Watch captain","My guards need rest. You will do. I could use someone who knows how to handle a fight.",
  "Where do you train?","At Suncrest Colosseum. Choose Practice Arena and you can spar with any guildmate, even before recruiting them.",
  "What about the tower?","Every floor is harder. If you reach a floor you can’t clear, strengthen your party and try that floor again."],
 ["Elen","Messenger","Careful in the dark. This basket is heavier than it looks. There are letters sewn into the lining.",
  "Any for the guild?","Just a scrap of blue parchment. It reads, ‘Find each other before he finds you.’ No signature.",
  "Where are you going?","The farms first, then the inn. If the roads hold, I’ll take the refugees’ letters on to Aurelis."],
 ["Oswin","Road warden","Good day to you. I painted the mile markers myself. This morning one pointed straight into the river.",
  "Was it magic?","There was a handprint in the paint. Six fingers, all bone. Draw your own conclusions.",
  "Where can I help?","Read the Quest Board. We need someone to clear the North Road, and the guild pays well for the first victory."]
]
var home_resident=Vector2(838,448)
const HOME_DOOR=Vector2(800,768)
var home_index=0
var home_pos=Vector2.ZERO
var home_goal=Vector2.ZERO
var home_dir=Vector2.UP
var home_moving=false
var home_intent=0
var npc_id=-1
var npc_reply=0
var npc_focus=0

const RESIDENT_CUES=["val_street_2","elder_hello_1","val_smith_2","val_robes_1","val_books_1","val_potions_1","val_jewels_2","val_tavern_1","val_baker","hunter_hello_1","val_captain_2","val_street_6","val_street_1"]
var villager_dances={}
var villager_gesture=0.0
var home_motion=0.0
var home_action="idle"
var home_left=false

func npc_dancing(id):
 return age<villager_dances.get(id,-1.0)

func draw_villager(id,foot:Vector2,scale_factor=1.0,action="idle",go_left=false):
 var phase=int(age*5+id*2)%6
 var source=Rect2(phase*128,id*192,128,192)
 var frame=-1
 var p=foot
 var flip=go_left
 var elapsed=age-villager_gesture
 if npc_id==id:
  flip=false
  if elapsed<2.25:frame=16+clampi(int(elapsed*5.4),0,11)
 elif action=="dance" or npc_dancing(id):
  var timer=age-(villager_dances[id]-5.6) if npc_dancing(id) else age+id*.3
  var step=int(timer*10)%14
  frame=[8,9,10,11,12,13,14,15,8,16,17,18,17,16][step]
  flip=step>=5 and step<=7
  var lift=abs(sin(timer*PI/.35))
  p+=Vector2(sin(timer*TAU/1.4)*19,-13*lift)*scale_factor
 elif action=="walk":
  frame=int(age*10+id)%8
 else:
  flip=false
 if frame>=0:source=Rect2(frame*112,id*168,112,168)
 oval(foot,42*scale_factor,10*scale_factor,Color("08031387"))
 draw_set_transform(p,0,Vector2(-scale_factor if flip else scale_factor,scale_factor))
 draw_texture_rect_region(tex("homes/motion" if frame>=0 else "homes/folk"),Rect2(-53,-151,106,159),source)
 draw_set_transform(Vector2.ZERO)

func resident_move(dt):
 home_action="idle"
 if home_intent==1 or npc_dancing(home_index) or home_resident.distance_to(home_pos)<161:return
 home_motion=fposmod(home_motion+dt,19.0)
 if home_motion>13.3 and home_motion<16.1:
  home_action="dance"
  return
 var target=Vector2(838,448)
 if home_motion>2 and home_motion<7:target.x=685
 elif home_motion>=7 and home_motion<12:target.x=970
 if absf(target.x-home_resident.x)>1.0:
  home_left=target.x<home_resident.x
  home_action="walk"
  home_resident=home_resident.move_toward(target,dt*74)

func open_home(id):
 if id<0 or id>=HOME_NAMES.size():return
 home_index=id
 home_resident=Vector2(838,448)
 home_motion=0
 home_action="idle"
 home_pos=Vector2(783,695)
 home_dir=Vector2.UP
 home_goal=Vector2.ZERO
 home_intent=0
 npc_id=-1
 home_moving=false
 enter("home")
 snd("gate",-18)

func home_leave():
 home_intent=0
 home_goal=Vector2.ZERO
 home_moving=false
 npc_id=-1
 enter("village")
 snd("gate",-19)

func home_update(d):
 if npc_id>=0:return
 resident_move(d)
 var direction=keys_dir()
 if direction!=Vector2.ZERO:
  home_goal=Vector2.ZERO
  home_intent=0
 elif home_goal!=Vector2.ZERO:
  direction=home_pos.direction_to(home_goal)
 home_moving=direction!=Vector2.ZERO
 if home_moving:
  home_dir=direction
  var step=320*d
  if home_goal!=Vector2.ZERO:step=minf(step,home_pos.distance_to(home_goal))
  home_pos=(home_pos+direction*step).clamp(Vector2(480,384),Vector2(1135,780))
  var gap=home_pos-home_resident
  if gap.length()<62 and home_intent!=2:
   home_pos=home_resident+gap.normalized()*62
   if home_goal!=Vector2.ZERO and home_intent==0:home_goal=Vector2.ZERO
 if home_goal!=Vector2.ZERO and home_pos.distance_to(home_goal)<5:
  home_goal=Vector2.ZERO
  home_moving=false
  var intent=home_intent
  home_intent=0
  if intent==1:npc_talk(home_index)
  if intent==2:home_leave()

func home_interact():
 if home_pos.distance_to(home_resident)<195:
  home_dir=home_pos.direction_to(home_resident)
  npc_talk(home_index)
 else:
  home_intent=1
  home_goal=(home_resident+home_pos.direction_to(home_resident)*-119).clamp(Vector2(480,384),Vector2(1135,780))

func home_key(k):
 if k==KEY_ESCAPE:
  home_leave()
 elif k==KEY_E or k==KEY_ENTER:
  if home_pos.distance_to(HOME_DOOR)<52:home_leave()
  else:home_interact()
 elif k>=KEY_1 and k<=KEY_4:lead(k-KEY_1)

func home_tap(p):
 if Rect2(28,19,228,67).has_point(p):
  home_leave()
 elif Rect2(660,783,280,90).has_point(p):
  home_intent=2
  home_goal=HOME_DOOR
 elif Rect2(home_resident-Vector2(102,223),Vector2(204,248)).has_point(p):
  home_interact()
 elif p.y>177:
  home_intent=0
  home_goal=p.clamp(Vector2(480,384),Vector2(1135,780))

func home_draw():
 draw_texture_rect(getres("art/homes/home_"+str(home_index)+".jpg"),Rect2(0,0,1600,900),false)
 var near=home_pos.distance_to(home_resident)<195
 if home_goal!=Vector2.ZERO:ring(home_goal,28,GOLD)
 if home_pos.y<home_resident.y:home_player()
 draw_villager(home_index,home_resident,1.08,home_action,home_left)
 if home_pos.y>=home_resident.y:home_player()
 if npc_id<0:outlined(VILLAGERS[home_index][0],home_resident.x,247,25,GOLD)
 if near and npc_id<0 and not npc_dancing(home_index) and home_action!="dance":outlined("E   Talk",home_resident.x,277,17)
 outlined(HOME_NAMES[home_index],800,53,37)
 if npc_id<0:
  btn("Village",142,53,228,["home_leave"])
  var exit_ready=home_pos.distance_to(HOME_DOOR)<52
  btn("E   Leave" if exit_ready else "Leave house",800,834,270,["home_leave"],exit_ready)
  txt("Click "+VILLAGERS[home_index][0]+" or press E to talk",49,843,18,LIGHT,-1)
  txt("1–4   Change leader",1548,843,18,SUB,1)

func home_player():
 oval(home_pos,47,12,Color("08031389"))
 ring(home_pos,49,GOLD)
 hero(save_data.party[0],home_pos,home_dir,"walk" if home_moving else "stand",-1,1.08)

func npc_talk(id):
 if id<0 or id>=VILLAGERS.size():return
 npc_id=id
 npc_reply=0
 npc_focus=0
 home_moving=false
 home_goal=Vector2.ZERO
 home_intent=0
 goal=Vector2.ZERO
 site=-1
 moving=false
 buttons.clear()
 until=0
 villager_gesture=age
 villager_dances.erase(id)
 voice_bus.stop()
 if not muted:
  voice_bus.stream=getres("art/homes/voice/"+RESIDENT_CUES[id]+".ogg")
  voice_bus.play()
  voice_after=age+3.0

func npc_answer(i):
 buttons.clear()
 voice_bus.stop()
 if i==3 or i==2:
  if i==3:
   villager_dances[npc_id]=age+5.6
   snd("footstep",-13)
  npc_id=-1
  return
 villager_gesture=age
 if npc_reply!=0:
  npc_reply=0
 else:
  npc_reply=i+1
 npc_focus=0
 snd("ui_confirm",-18)

func npc_key(k):
 if k==KEY_ESCAPE or k==KEY_3:
  npc_answer(2)
 elif k==KEY_D:npc_answer(3)
 elif k in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
  var opts=[0,1,3,2] if npc_reply==0 else [0,3,2]
  npc_focus=opts[posmod(opts.find(npc_focus)+(1 if k in [KEY_RIGHT,KEY_DOWN] else -1),opts.size())]
 elif k in [KEY_ENTER,KEY_SPACE,KEY_E]:npc_answer(npc_focus)
 elif k==KEY_1:npc_answer(0)
 elif k==KEY_2 and npc_reply==0:npc_answer(1)

func npc_tap(p):
 for b in buttons:
  if b[0].has_point(p) and b[1][0]=="npc_choice":
   npc_answer(b[1][1])
   return

func dialogue_choice(label,idx,x,w):
 var rect=Rect2(x-w*.5,757,w,74)
 var hot=rect.has_point(get_local_mouse_position())
 var focus=hot or npc_focus==idx
 var fs=21
 while fs>17 and sans.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w-38:fs-=1
 var at=rect.position.x+32
 if focus:
  var p=Vector2(at-21,794)
  draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-7),p+Vector2(5,0),p+Vector2(-4,7)]),GOLD)
 txt(label,at,794,fs,GOLD if focus else LIGHT,-1)
 mark(rect,["npc_choice",idx])

func npc_draw():
 buttons.clear()
 var data=VILLAGERS[npc_id]
 draw_rect(Rect2(0,0,1600,900),Color("08031355"))
 fade_rect(Rect2(0,480,1600,155),"08061300","080613f4")
 draw_rect(Rect2(0,635,1600,265),Color("080613f4"))
 var source=Rect2((npc_id%4)*224,int(npc_id/4.0)*224,224,224)
 draw_texture_rect_region(tex("homes/people"),Rect2(96,598,208,208),source)
 draw_rect(Rect2(96,598,208,208),Color("a4855d99"),false,1.0)
 txt(data[0],361,602,33,GOLD,-1,true)
 txt(data[1],1504,603,20,SUB,1)
 draw_line(Vector2(360,635),Vector2(1503,635),EDGE,1)
 var line=data[2+2*npc_reply]
 var words=line.split(" ")
 var row=""
 var y=672
 for word in words:
  var next=word if row=="" else row+" "+word
  if sans.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x>1127:
   txt(row,361,y,23,LIGHT,-1)
   y+=36
   row=word
  else:row=next
 txt(row,361,y,23,LIGHT,-1)
 draw_line(Vector2(360,749),Vector2(1503,749),Color("93846e70"),1)
 dialogue_choice(data[3] if npc_reply==0 else "Ask something else",0,511,321)
 if npc_reply==0:dialogue_choice(data[5],1,852,321)
 dialogue_choice("Dance",3,1123,180)
 dialogue_choice("Goodbye",2,1377,250)

var tour_room=0
var tour_floor=1

func floor_tour():
 var tower=tour_room<5
 if tower:
  bg(TOWER_MAPS[tour_room])
  tower_art(tour_room,age,tour_floor)
 else:
  bg(AREAS[tour_room-5])
  dress_floor(tour_room,tour_floor)
 fade_rect(Rect2(0,0,1600,195),"070612fd","08041700")
 fade_rect(Rect2(0,655,1600,245),"08051300","070615ff")
 var heading=TOWER_NAMES[tour_room] if tower else DUNGEONS[tour_room-5]
 outlined(heading,800,48,38)
 btn("Back",133,51,187,["go","arena"])
 var note="Tower floor "+str(tour_floor) if tower else "Dungeon level "+str(tour_floor)
 txt(note+"   •   Preview",800,95,20,GOLD)
 txt("No entry spent",1458,49,18,SUB)
 for i in 8:
  var x=135+i*190
  var rect=Rect2(x-86,719,172,58)
  var focus_room=tour_room==i
  var accent=FLOOR_LIGHT[i].lerp(Color.WHITE,.16)
  var over=rect.has_point(get_local_mouse_position())
  bevel(rect,10,Color("150f1d").lerp(accent,.25 if focus_room else .06),GOLD if over or focus_room else accent,2)
  var label="Floors %d–%d"%[10*i+1,10*i+10] if i<5 else ["Gold","XP","Monster Core"][i-5]
  txt(label,x,748,18,LIGHT if focus_room or over else accent)
  mark(rect,["tour_room",i])
 for i in 10:
  var n=tour_room*10+i+1 if tower else i+1
  var x=206+132*i
  var picked=n==tour_floor
  var src=Rect2(887 if picked else 0,0,887,887)
  draw_texture_rect_region(tex("levels"),Rect2(x-38,801,76,76),src)
  txt(n,x,839,21,LIGHT)
  mark(Rect2(x-41,798,82,82),["tour_level",n])

func tower_menu():
 bg("spire")
 fade_rect(Rect2(0,0,1600,204),"06051adb","09071c00")
 fade_rect(Rect2(0,628,1600,272),"07061800","07051af9")
 for i in 59:
  var point=Vector2(fposmod(i*139.1+sin(age*.41+i)*30,1574),734-fposmod(i*96.7+age*(8+i%9),735))
  var pulse=.5+.45*sin(age*2+i)
  if i%6==0:jewel(point.x,point.y,1.3+pulse*2.8,Color(1,.91,.69,pulse))
  else:draw_circle(point,.81+pulse,Color(.75,.88,1,pulse))
 btn("Village",137,53,211,["go","village"])
 outlined("Endless Tower",800,53,44)
 for s in [-1,1]:gilded_line(800+211*s,55,s,106)
 wallet()
 arena_buttons(165)
 var floor_no=save_data.tower
 var enemies=encounter_pack(true,floor_no)
 var loot=tower_loot(floor_no)
 var nameplate=tower_title(floor_no)
 var cx=1174
 guild_box(Rect2(850,241,648,473),true)
 image_at("spire/spire",905,298,37,89)
 image_at("spire/orb",1432,299,47,81)
 txt("Floor "+str(floor_no),cx,279,32,GOLD,0,true)
 txt(nameplate,cx,323,21,LIGHT)
 draw_line(Vector2(947,352),Vector2(1397,352),EDGE,1.1,true)
 for i in enemies.size():
  var id=enemies[i]
  var frame=beasts[id].stand[int(age*6)%8]
  var gap=minf(187.0,581.0/enemies.size())
  var x=cx+(i-(enemies.size()-1)*.5)*gap
  var p=Vector2(x,521)
  var s=minf(minf(1.14,151.0/maxf(1,-frame[5])),gap*1.10/frame[2])
  aura(p-Vector2(0,55),119,108,Color("7557ff36"))
  oval(p,66,14,Color("06041989"))
  sprite(tex("foes/"+id),frame,p,s,i!=0)
 txt("%d "%enemies.size()+("enemy" if enemies.size()==1 else "enemies")+"    •    Scaled to your party",cx,562,18,SUB)
 draw_line(Vector2(903,593),Vector2(1445,593),EDGE,1.2,true)
 txt("Clear rewards",cx,620,18,GOLD,0,true)
 for i in 3:
  var x=955+i*174
  image_at([COIN,"codex/kit/icons/exp",CORE][i],x,663,37)
  txt(as_number(loot[i])+(" XP" if i==1 else ""),x+29,663,20,LIGHT,-1)
 var milestone=floor_no+posmod(-floor_no,5)
 var note=("Boss" if milestone%10==0 else "Miniboss")+" on floor "+str(milestone)
 ink(TOWER_NAMES[tower_theme(floor_no)],Vector2(325,651),29,LIGHT,true)
 ink(note,Vector2(325,690),19,GOLD)
 btn("Floor Guide",691,674,246,["tour"],false,57,20)
 guild_box(Rect2(44,743,1512,127),false)
 teamstrip(806)
 crest_button("climb","Climb",1314,806,339,88,["start",6])


# Dynamic route markers are separate from the parchment so saves can change the route.
const CAMPAIGN_PINS=[Vector2(172,648),Vector2(423,576),Vector2(252,461),Vector2(437,375),Vector2(166,305),Vector2(359,221),Vector2(559,347),Vector2(832,533)]
const CAMPAIGN_NUMBERS=["I","II","III","IV","V","VI","VII","VIII"]
const CAMPAIGN_TONES=[Color("206451"),Color("952f23"),Color("393139")]

func campaign_menu():
 bg("guild")
 shade(.85)
 draw_texture_rect(getres("maps/realm.png"),Rect2(35,120,1055,703),false)
 campaign_route()
 btn("Village",121,54,193,["go","village"])
 image_at("codex/hud/map",611,54,52)
 outlined("Campaign Map",830,53,40)
 for side in [-1,1]:gilded_line(800+246*side,54,side,190)
 txt("%d of 8 complete" % save_data.campaign,1540,54,20,GOLD,1)
 draw_line(Vector2(42,101),Vector2(1558,101),EDGE,1.3,true)
 jewel(800,101,7,GOLD)
 for i in CAMPAIGN_PINS.size():campaign_pin(i)
 for i in 3:
  var pos_x=85+i*160
  draw_circle(Vector2(pos_x,856),10,GOLD)
  draw_circle(Vector2(pos_x,856),8,CAMPAIGN_TONES[i])
  txt(["Complete","Current","Locked"][i],pos_x+22,856,18,LIGHT,-1)
 campaign_card(campaign_index)
 crest_button("change","Change Party",1412,855,277,71,["go","roster"])

func campaign_route():
 for i in 7:
  var a=CAMPAIGN_PINS[i]
  var b=CAMPAIGN_PINS[i+1]
  var bend=(a+b)*.5+Vector2(0,-41 if i!=5 else -76)
  var n=ceili(a.distance_to(b)/12.0)
  for j in range(2,n-1):
   var t=float(j)/n
   var p=a.lerp(bend,t).lerp(bend.lerp(b,t),t)
   draw_circle(p,4,Color("39211ce6"))
   draw_circle(p,2.35,Color("fff0a6") if i<save_data.campaign else Color("cba56c"))
func campaign_pin(i):
 var pt=CAMPAIGN_PINS[i]
 var done=i<save_data.campaign
 var available=i==save_data.campaign
 var chosen=i==campaign_index
 var w=maxf(127,sans.get_string_size(CHAPTERS[i].zone,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+34)
 var offset_x=-17 if i==3 else (15 if i==6 else 0)
 var label_rect=Rect2(pt.x-w*.5+offset_x,pt.y+31,w,37)
 var tap_rect=Rect2(pt.x-66+offset_x,pt.y-70,132,141)
 var lit=tap_rect.has_point(get_local_mouse_position()) or label_rect.has_point(get_local_mouse_position())
 var tint=CAMPAIGN_TONES[0 if done else (1 if available else 2)]
 var edge=Color("ffdf88") if chosen or lit else Color("e8c480")
 var radius=25 if chosen else 21
 if chosen or lit:
  aura(pt,70,70,Color("fda94f9a"))
  draw_arc(pt,radius+7+sin(age*3),0,TAU,64,Color("fff1ac"),2.4,true)
 draw_circle(pt,radius+4,Color("3c2519"))
 draw_circle(pt,radius+1,edge)
 draw_circle(pt,radius-1.7,tint)
 if done:
  draw_polyline(PackedVector2Array([pt+Vector2(-10,0),pt+Vector2(-3,7),pt+Vector2(10,-8)]),Color("fff5ba"),4.4,true)
 else:txt(CAMPAIGN_NUMBERS[i],pt.x,pt.y,19 if i<7 else 16,Color("ffebb7"),0,true)
 bevel(label_rect,8,Color("612326") if chosen else Color("261b18fa"),edge,1.7)
 txt(CHAPTERS[i].zone,label_rect.get_center().x,label_rect.get_center().y,19,GOLD if chosen else LIGHT)
 mark(tap_rect,["chapter",i])


func campaign_card(i):
 var ch=CHAPTERS[i]
 var won=i<save_data.campaign
 var locked=i>save_data.campaign
 var cx=1337
 guild_box(Rect2(1114,135,445,678),true)
 var artmap=getres("maps/"+ch.map+(".png" if ch.map=="sunpit" else ".jpg"))
 var wide=artmap.get_width()
 var high=wide*202.0/426.0
 draw_texture_rect_region(artmap,Rect2(1124,145,426,202),Rect2(0,(artmap.get_height()-high)*.25,wide,high))
 var rival=ch.waves.back().back()
 var frame=beasts[rival].stand[int(age*5)%beasts[rival].stand.size()]
 var scale_enemy=minf(1.05,123.0/maxf(1.0,frame[3]))
 var at=Vector2(cx,301)
 oval(at,53,12,Color("08041199"))
 sprite(tex("foes/"+rival),frame,at,scale_enemy,true)
 fade_rect(Rect2(1124,280,426,67),"100b1500","110c17ef")
 ink("%d waves    •    "%ch.waves.size()+rival.capitalize(),Vector2(cx,323),18,LIGHT,false,4)
 draw_line(Vector2(1120,347),Vector2(1550,347),EDGE,1.4,true)
 txt("Chapter "+CAMPAIGN_NUMBERS[i]+"    •    Lv. "+str(ch.level),cx,381,20,GOLD,0,true)
 var font_size=mini(35,floori(35.0*391.0/maxf(1.0,serif.get_string_size(ch.name,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x)))
 txt(ch.name,cx,426,font_size,LIGHT,0,true)
 draw_line(Vector2(1152,461),Vector2(1522,461),EDGE,1.1,true)
 var line=""
 var ty=493
 for word in ch.story.split(" ",false):
  var test=word if line=="" else line+" "+word
  if sans.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x>370:
   txt(line,1152,ty,19,LIGHT,-1)
   ty+=26
   line=word
  else:line=test
 txt(line,1152,ty,19,LIGHT,-1)
 var payout=campaign_loot(i)
 txt("Replay rewards" if won else "Chapter rewards",1152,637,19,GOLD,-1)
 for j in 3:
  var x=[1168,1301,1442][j]
  image_at([COIN,"codex/kit/icons/exp",CORE][j],x,682,34)
  txt(as_number(payout[j])+(" XP" if j==1 else ""),x+25,682,17,LIGHT,-1)
 if locked:
  image_at("codex/kit/icons/lock",1209,754,28)
  txt("Clear Chapter "+CAMPAIGN_NUMBERS[i-1]+" first",1361,754,19,SUB)
 else:crest_button("chapter","Replay Chapter" if won else "Begin Chapter",cx,754,368,86,["start",7])



var pack_from="village"
func open_pack(after_win=false):
 if screen not in ["shop","roster","village","dungeons","fight"]:return
 if screen=="fight" and (result!="Victory" or mode==6):return
 pack_from=screen
 halt_walk()
 screen="pack"
 estate_source=false
 estate_pending=""
 estate_bags=true
 estate_index=-1
 until=0
 var bag=save_data.backpack
 if not bag.is_empty():
  estate_index=bag.size()-1
  if not after_win and pack_from in ["roster","shop"]:
   for i in bag.size():
    if bag[i][0]==selected:estate_index=i
 buttons.clear()

func pack_draw():
 bg("guild")
 estate_inventory()
 if estate_pending!="":estate_confirm()

func pack_loadout(id,slot):
 panel(Rect2(916,167,638,608))
 framed_face(id,1006,236,92)
 txt(NAMES[id],1080,214,27,GOLD,-1,true)
 txt(ROLE[id]+"   •   Lv. "+str(level(id)),1080,252,18,SUB,-1)
 txt("Equipped",1507,233,18,GREEN,1)
 for s in 5:
  var y=339+s*90
  var grade=equipped_grade(id,s)
  var tint=RARITY_COLORS[grade]
  var row=Rect2(944,y-40,579,80)
  if s==slot:
   bevel(row,7,Color("43312e"),GOLD,1.2)
  else:draw_line(Vector2(964,y+43),Vector2(1503,y+43),Color("51404a"),1)
  image_at(loadout_icon(id,s),997,y,69)
  txt(loadout_name(id,s),1055,y-13,20,LIGHT,-1)
  txt(SLOT_KEYS[s].capitalize()+"   •   "+RARITIES[grade],1055,y+16,16,tint,-1)
  txt("+"+str(item_rank(id,s)),1483,y,22,GOLD,1)

func change_line(item):
 var id=item[0]
 var slot=item[1]
 var was=item_rank(id,slot)
 var new_rank=spare_rank(item)
 var step=[11,4,4,4,2 if id==7 else 14][slot]
 var stat=["attack","health","health","health","healing" if id==7 else "skill damage"][slot]
 var amount=(new_rank-was)*step
 return "Same "+stat if amount==0 else ("%+d%% base "%amount)+stat

func gear_confirm():
 var item=estate_items()[estate_index]
 var id=item[0]
 var slot=item[1]
 var old=item_rank(id,slot)
 var new_rank=spare_rank(item)
 panel(Rect2(333,159,934,588),true)
 txt("Equip "+NAMES[id]+"?",800,222,35,GOLD,0,true)
 txt(loadout_name(id,slot)+"   •   "+SLOT_KEYS[slot].capitalize(),800,272,21,LIGHT)
 for j in 2:
  var x=601+398*j
  var rank=old if j==0 else new_rank
  var grade=gear_tier(rank)
  txt("Equipped" if j==0 else ("Storage" if estate_source else "Backpack"),x,333,19,SUB)
  aura(Vector2(x,420),98,92,Color(RARITY_COLORS[grade],.27))
  image_at(loadout_icon(id,slot,grade),x,417,117)
  txt(RARITIES[grade]+"  +"+str(rank),x,510,22,RARITY_COLORS[grade],0,true)
 draw_line(Vector2(766,416),Vector2(834,416),GOLD,3,true)
 draw_polyline(PackedVector2Array([Vector2(819,402),Vector2(834,416),Vector2(819,430)]),GOLD,3,true)
 txt(change_line(item),800,557,22,GREEN if new_rank>old else (RED if new_rank<old else SUB))
 txt("The old item will return to your backpack with its upgrades.",800,601,19,LIGHT)
 crest_button("cancel_item","Cancel",622,680,278,73,["estate","back"])
 crest_button("kit_equip","Confirm",978,680,278,73,["estate","accept"])

# Willowbrook player residence
var estate_bags=false
var estate_source=false
var estate_index=-1
var estate_pending=""
var estate_pos=Vector2(795,566)
var estate_walk=false
var estate_dir=Vector2.DOWN
var estate_goal=Vector2.ZERO

func estate_open():
 estate_pos=Vector2(795,566)
 estate_goal=Vector2.ZERO
 estate_dir=Vector2.DOWN
 estate_walk=false
 estate_pending=""
 estate_bags=false
 estate_index=-1
 estate_source=false
 buttons.clear()

func estate_back():
 buttons.clear()
 if estate_pending!="":estate_pending=""
 elif screen=="pack":
  screen=pack_from
  estate_bags=false
  until=0
 elif estate_bags:estate_bags=false
 else:enter("village")

func estate_update(dt):
 if estate_bags or estate_pending!="":return
 var d=keys_dir()
 if d!=Vector2.ZERO:estate_goal=Vector2.ZERO
 elif estate_goal!=Vector2.ZERO:
  if estate_pos.distance_to(estate_goal)<4:estate_goal=Vector2.ZERO
  else:d=estate_pos.direction_to(estate_goal)
 estate_walk=d!=Vector2.ZERO
 if estate_walk:
  estate_dir=d
  var distance=minf(dt*305,estate_pos.distance_to(estate_goal)) if estate_goal!=Vector2.ZERO else dt*305
  estate_pos=(estate_pos+d*distance).clamp(Vector2(526,433),Vector2(1034,627))

func estate_key(k):
 if k==KEY_ESCAPE:estate_back()
 elif estate_pending!="":return
 elif k in [KEY_E,KEY_I]:
  if estate_bags:estate_back()
  else:estate_action(["estate","open"])
 elif screen=="estate" and k>=KEY_1 and k<=KEY_4:lead(k-KEY_1)

func estate_items():
 return save_data.vault if estate_source else save_data.backpack

func estate_action(a):
 if screen not in ["estate","pack"]:return
 var op=a[1]
 if estate_pending!="" and op not in ["accept","back"]:return
 match op:
  "back":estate_back()
  "open":
   estate_bags=true
   estate_source=save_data.backpack.is_empty() and not save_data.vault.is_empty()
   estate_index=0 if not estate_items().is_empty() else -1
   estate_walk=false
   estate_goal=Vector2.ZERO
  "walk":
   estate_goal=get_local_mouse_position().clamp(Vector2(526,433),Vector2(1034,627))
  "home","chest":
   if save_data["home_rank" if op=="home" else "chest_rank"]<3:estate_pending=op
  "select":
   estate_source=a[2]
   estate_index=a[3]
  "equip":
   if estate_index<0 or estate_index>=estate_items().size():return
   if estate_source and save_data.backpack.size()>=bag_capacity():
    holdings_warning("Backpack full! Make room for the old equipment first.")
    return
   estate_pending=op
  "move":
   if screen=="pack":return
   if holdings_transfer(estate_source,estate_index):
    estate_source=not estate_source
    estate_index=estate_items().size()-1
  "sell","salvage":
   if estate_index>=0 and estate_index<estate_items().size():estate_pending=op
  "accept":
   match estate_pending:
    "equip":
     if equip_loot(estate_source,estate_index):
      if estate_source:estate_index=save_data.backpack.size()-1
      estate_source=false
    "home","chest":holdings_upgrade(estate_pending=="home")
    "sell","salvage":
     if holdings_trade(estate_source,estate_index,estate_pending=="salvage"):
      estate_index=mini(estate_index,estate_items().size()-1)
      if screen=="estate" and estate_index<0 and (not save_data.vault.is_empty() or not save_data.backpack.is_empty()):
       estate_source=not estate_source
       estate_index=0
   estate_pending=""
 buttons.clear()

func estate_room():
 var level_id=save_data.home_rank
 bg("estate"+str(level_id))
 var stacks=save_data.chest_rank
 for j in stacks:
  var x=1144+(j-(stacks-1)*.5)*96
  var y=519 if j==0 else 518
  var w=176 if stacks==1 else (136 if stacks==2 else 114)
  var opened=estate_bags and j==0
  var h=w if opened else w*.75
  oval(Vector2(x,y-4),w*.55,12,Color("12091b95"))
  image_at("estate/storage_trunk_open" if opened else "estate/storage_trunk",x,y-h*.5,w,h)
 var id=save_data.party[0]
 oval(estate_pos,59,14,Color("10091589"))
 hero(id,estate_pos,estate_dir,"walk" if estate_walk else "stand",-1,1.22)
 mark(Rect2(473,310,541,341),["estate","walk"])
 mark(Rect2(1019,373,248,167),["estate","open"])
 if estate_bags:return
 crest_arrow(Vector2(1144,352+4*sin(age*3)))
 txt("Your Home",800,51,36,LIGHT,0,true)
 txt(["Timber Cottage","Sunlit House","Willowbrook Manor"][level_id-1],800,91,18,GOLD)
 crest_button("home_exit","Village",157,53,245,63,["estate","back"])
 wallet()
 txt("WASD to walk    •    E to open storage    •    1–4 to change leader",800,664,18,LIGHT)
 for i in 3:
  var x=283+i*517
  panel(Rect2(x-244,696,488,175))
  var caption=["House   •   Lv. "+str(level_id),"Backpack   •   %d / %d" % [save_data.backpack.size(),bag_capacity()],"Storage   •   %d / %d" % [save_data.vault.size(),vault_capacity()]][i]
  var full=(i==1 and save_data.backpack.size()>=bag_capacity()) or (i==2 and save_data.vault.size()>=vault_capacity())
  txt(caption,x,727,24,RED if full else GOLD,0,true)
  if i==1:
   txt("Full! Make room before battle." if full else "Spare gear from victorious battles",x,764,18,RED if full else SUB)
   crest_button("bag_open","Manage items",x,822,331,69,["estate","open"])
  else:
   var rank=level_id if i==0 else save_data.chest_rank
   if rank==3:
    txt("Fully upgraded",x,794,23,GREEN)
    continue
   var cost=(HOME_PRICES if i==0 else CHEST_PRICES)[rank]
   txt(("+4 backpack slots" if i==0 else "+6 storage slots")+"   •   "+as_number(cost)+" gold",x,764,18,SUB)
   crest_button("home_upgrade" if i==0 else "chest_upgrade","Improve house" if i==0 else "Expand chest",x,822,340,69,["estate","home" if i==0 else "chest"])

func estate_grid(vault):
 var items=save_data.vault if vault else save_data.backpack
 var capacity=vault_capacity() if vault else bag_capacity()
 var cols=6 if vault else 4
 var start=932 if vault else 52
 var spread=101
 var x0=start+cols*spread*.5
 var full=items.size()>=capacity
 panel(Rect2(start-16,167,cols*spread+32,608))
 txt("Storage" if vault else "Backpack",x0,209,28,GOLD,0,true)
 txt("%d / %d" % [items.size(),capacity]+("   •   Full" if full else " slots used"),x0,248,19,RED if full else SUB)
 for j in cols*4:
  var x=start+(j%cols)*spread+50
  var y=324+int(j/cols)*113
  var r=Rect2(x-45,y-45,90,90)
  image_at("codex/ui/slot",x,y,90)
  if j>=capacity:
   image_at("codex/kit/icons/lock",x,y,29,29,Color(.82,.8,.76,.76))
  elif j<items.size():
   var item=items[j]
   var tier_color=RARITY_COLORS[item[2]]
   draw_rect(r.grow(-4),tier_color,false,2)
   image_at(loadout_icon(item[0],item[1],item[2]),x,y,74)
   ink("+"+str(spare_rank(item)),Vector2(x+23,y+27),15,LIGHT,false,4)
   if (estate_index==j and estate_source==vault) or r.has_point(get_local_mouse_position()):corners(r.grow(3))
   mark(r,["estate","select",vault,j])
 txt("Upgrade the chest for more space." if vault and capacity<24 else ("Improve the house for more space." if not vault and capacity<16 else "All slots unlocked."),x0,743,17,SUB)

func estate_inventory():
 shade(.81)
 buttons.clear()
 var at_home=screen=="estate"
 crest_button("bag_back","Home" if at_home else "Back",158,52,241,65,["estate","back"])
 txt("Your belongings",800,52,36,LIGHT,0,true)
 wallet()
 estate_grid(false)
 if at_home:estate_grid(true)
 else:
  var owner=selected if pack_from in ["shop","roster"] and selected in save_data.owned else save_data.party[0]
  var pick=save_data.backpack[estate_index] if estate_index>=0 and estate_index<save_data.backpack.size() else [owner,-1]
  pack_loadout(pick[0],pick[1])
 panel(Rect2(495,167,397,608),true)
 var items=estate_items()
 var x=694
 if estate_index<0 or estate_index>=items.size():
  image_at("codex/hud/bag",x,361,117)
  txt("No gear yet",x,480,26,GOLD,0,true)
  txt("Win a battle with rewards",x,538,19)
  txt("to collect your first item.",x,572,19)
 else:
  var item=items[estate_index]
  var grade=item[2]
  var tint=RARITY_COLORS[grade]
  var current=item_rank(item[0],item[1])
  var rank=spare_rank(item)
  txt(RARITIES[grade]+"  +"+str(rank),x,211,22,tint,0,true)
  aura(Vector2(x,286),101,86,Color(tint,.33))
  image_at(loadout_icon(item[0],item[1],grade),x,287,112)
  txt(loadout_name(item[0],item[1]),x,371,23,GOLD,0,true)
  txt(NAMES[item[0]]+"   •   "+SLOT_KEYS[item[1]].capitalize()+"   •   Wearing +"+str(current),x,410,17,SUB)
  txt(change_line(item),x,443,18,GREEN if rank>current else (RED if rank<current else SUB))
  crest_button("kit_equip","Equip",x,503,317,64,["estate","equip"])
  if at_home:crest_button("get_item" if estate_source else "store_item","Retrieve" if estate_source else "Deposit",x,574,317,62,["estate","move"])
  crest_button("sell_item","Sell   "+as_number(LOOT_GOLD[grade])+" gold",x,647 if at_home else 597,317,62,["estate","sell"])
  var amount=LOOT_CORES[grade]
  crest_button("salvage_item","Salvage   "+str(amount)+(" core" if amount==1 else " cores"),x,719 if at_home else 693,336,63,["estate","salvage"])
 var full=save_data.backpack.size()>=bag_capacity()
 txt("Backpack full! Store, sell or salvage gear to collect new loot." if full else "Equip a guildmate’s gear to swap it with the item they are wearing.",800,829,21,RED if full else SUB)

func estate_confirm():
 shade(.74)
 buttons.clear()
 if estate_pending=="equip":
  gear_confirm()
  return
 var caption=""
 var detail=""
 var warning=""
 if estate_pending in ["home","chest"]:
  var house=estate_pending=="home"
  var rank=save_data.home_rank if house else save_data.chest_rank
  var cost=(HOME_PRICES if house else CHEST_PRICES)[rank]
  caption="Improve your house?" if house else "Expand your chest?"
  detail="Spend "+as_number(cost)+" gold to reach level "+str(rank+1)+"."
  warning="Renovate the room and add 4 backpack slots." if house else "Add 6 permanent storage slots."
 else:
  var item=estate_items()[estate_index]
  var salvage=estate_pending=="salvage"
  var amount=(LOOT_CORES if salvage else LOOT_GOLD)[item[2]]
  caption=("Salvage " if salvage else "Sell ")+loadout_name(item[0],item[1])+"?"
  detail=RARITIES[item[2]]+"   •   Receive "+str(amount)+((" core" if amount==1 else " cores") if salvage else " gold")
  warning="This removes one spare item permanently."
 panel(Rect2(344,258,912,385),true)
 txt(caption,800,333,33,GOLD,0,true)
 txt(detail,800,410,24)
 txt(warning,800,464,20,SUB)
 crest_button("cancel_item","Cancel",625,560,265,70,["estate","back"])
 crest_button("confirm_item","Confirm",975,560,268,70,["estate","accept"])

func estate_draw():
 estate_room()
 if estate_bags:estate_inventory()
 if estate_pending!="":estate_confirm()

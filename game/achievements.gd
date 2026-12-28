extends "res://guild.gd"

# Permanent keys identify rewards in each Journey, even if the book is reordered.
# key, name, objective, target, gold, cores
const HONORS=[
 ["road","Roadwarden","Clear The North Road contract.",1,150,0],
 ["contracts","A Guild’s Word","Clear all three village contracts.",3,400,0],
 ["signal","Light the Watch","Complete Chapter VI.",6,650,1],
 ["crossing","Across the River","Escort the wagon in Chapter VII.",7,800,1],
 ["silence","Break the Silence","Defeat the Bell Keeper.",1,600,2],
 ["aurelis","Home at Last","Defend Aurelis in Chapter VIII.",8,1200,2],
 ["recruit","A Second Oath","Recruit a second guildmate.",2,150,0],
 ["squad","Four in the Field","Deploy four heroes together.",4,350,0],
 ["reunion","Together Again","Recruit all eight guildmates.",8,800,1],
 ["mill","Bread for All","Restore Nell’s mill in Willowbrook.",1,400,0],
 ["voyage","Far Afield","Claim an expedition reward.",1,200,0],
 ["scholar","Field Scholar","Record ten foes in Oren’s journal.",10,300,1],
 ["steel","Tempered Steel","Equip a weapon at rank +3 or higher.",3,250,0],
 ["armor","Well Guarded","Match 3 armor pieces, Uncommon+.",3,300,1],
 ["depths","Into the Depths","Win in all three daily dungeons.",3,450,1],
 ["arena","Arena Victor","Win stage 10 in the Monster Arena.",10,500,1],
 ["spire","A Star Above","Clear Endless Tower floor 10.",10,550,1],
 ["sky","Beyond the Clouds","Clear Endless Tower floor 50.",50,1250,3],
 ["first_ascent","First Ascent","Clear Endless Tower floor 5.",5,200,0],
 ["canopy","Above the Canopy","Clear Endless Tower floor 20.",20,400,1],
 ["frost","Heart of Winter","Clear Endless Tower floor 30.",30,500,1],
 ["forge","Clockwork Fire","Clear Endless Tower floor 40.",40,600,1],
 ["highrise","Among the Stars","Clear Endless Tower floor 75.",75,950,2],
 ["pinnacle","Sunspire","Clear Endless Tower floor 100.",100,1300,3],
 ["tracks","Twin Tracks","Find both wild canines of the forest.",2,125,0],
 ["raiders","The Warband","Discover the three raider types.",3,175,0],
 ["crypt","The King’s Dead","Find the king and his three retainers.",4,350,1],
 ["patrol","Night Watch","Find all three tower sentries.",3,200,0],
 ["lords","Lords of the Tower","Discover all five tower bosses.",5,500,1],
 ["bestiary","Master Naturalist","Discover all 26 monsters.",26,1000,2],
 ["veteran","Veteran","Raise a guildmate to level 45.",45,500,1],
 ["edge","Masterwork","Equip a weapon at rank +15.",15,550,1],
 ["champion","Crowned in Sand","Win stage 50 in the Monster Arena.",50,600,1],
 ["estate","Hearth and Hoard","Fully upgrade your home and chest.",6,450,0],
 ["scout","Beyond the Map","Collect ten expedition rewards.",10,350,1],
 ["tactician","Counterplay","Record counters for five monsters.",5,300,1]]
const HONOR_TABS=["Story","Guild","Trials","Tower","Journal","Mastery"]
const HONOR_FRAMES=["bronze","gold","jade"]
const TOWER_GOALS=["spire","sky","first_ascent","canopy","frost","forge","highrise","pinnacle"]
# The Keeper has its own journal entry even though the captain shares its sprite.
const JOURNAL_SPECIES=MOBS+["ancient_guardian","abyssal_beast"]+SPIRE_GUARDS+SPIRE_MINIBOSSES+SPIRE_BOSSES+["bell_keeper"]
const HUNTS={
 "tracks":["field_hound","mountain_wolf"],
 "raiders":["orc_fighter","orc_shaman","troll_chief"],
 "crypt":["skeleton_warrior","shadow_assassin","fallen_champion","forgotten_king"],
 "patrol":SPIRE_GUARDS,"lords":SPIRE_BOSSES,"bestiary":JOURNAL_SPECIES}
var sight_category="bestiary"
var sight_page=0
var sight_origin="honors"
const HONOR_PAGE_SIZE=6
var honor_origin="village"
var honor_tab=0
var loading_honors=false
var honor_save_due=false
var last_honor=-1
var honor_until=0.0

func profile(test):
 # Reset_day may ask to save while legacy fields are still being read.
 loading_honors=true
 honor_save_due=false
 super.profile(test)
 honor_tab=0
 honor_until=0.0
 honor_origin="village"
 last_honor=-1
 var previous=save_data.get("honors",{})
 save_data.honors={}
 for def in HONORS:
  var value=trip_index(previous,def[0])
  if value in [1,2]:save_data.honors[def[0]]=value
 var mask=trip_index(save_data,"dungeon_mask")
 save_data.dungeon_mask=mask if mask>=0 and mask<=7 else 0
 save_data.expeditions_done=maxi(0,trip_index(save_data,"expeditions_done"))
 loading_honors=false
 var updated=sync_honors(false)
 if honor_save_due or updated:super.persist()

func three_count(mask):
 return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

func sightings_for(keys,counters=false):
 var total=0
 for key in keys:
  if not save_data.journal.has(key):continue
  if counters and save_data.journal[key].get("counter","").strip_edges().is_empty():continue
  total+=1
 return total

func honor_progress(key):
 if key in TOWER_GOALS:return maxi(0,save_data.tower-1)
 if HUNTS.has(key):return sightings_for(HUNTS[key])
 match key:
  "road":return save_data.quests&1
  "contracts":return three_count(save_data.quests)
  "signal","crossing","aurelis":return save_data.campaign
  "silence":return int(save_data.get("bell_trophy",false)==true)
  "recruit","reunion":return save_data.owned.size()
  "squad":return save_data.party.size()
  "mill":return int(save_data.mill==true)
  "voyage":return save_data.expeditions_done
  "scholar":return sightings_for(JOURNAL_SPECIES)
  "tactician":return sightings_for(JOURNAL_SPECIES,true)
  "veteran":
   var highest=0
   for id in save_data.owned:highest=maxi(highest,level(id))
   return highest
  "estate":return save_data.home_rank+save_data.chest_rank
  "edge","steel","armor":
   var best=0
   for id in save_data.owned:
    if key!="armor":best=maxi(best,item_rank(id,0))
    else:best=maxi(best,armor_set_info(id).pieces)
   return best
  "depths":return three_count(save_data.dungeon_mask)
  "arena","champion":return maxi(0,save_data.arena-1)
  "scout":return save_data.expeditions_done
 return 0

func sync_honors(announce=true):
 if loading_honors or not save_data.has("honors"):return false
 var changed=false
 for i in HONORS.size():
  var def=HONORS[i]
  var key=def[0]
  if save_data.honors.has(key) or honor_progress(key)<def[3]:continue
  save_data.honors[key]=1
  changed=true
  if announce:
   last_honor=i
   honor_until=age+3.6
 return changed

func persist():
 if loading_honors:
  honor_save_due=true
  return
 sync_honors()
 super.persist()

func save_checkpoint():
 sync_honors(false)
 super.save_checkpoint()

func rewards_ready(tab=-1):
 var count=0
 for i in HONORS.size():
  if tab!=-1 and floori(float(i)/HONOR_PAGE_SIZE)!=tab:continue
  if save_data.honors.get(HONORS[i][0],0)==1:count+=1
 return count

func claim_honor(key):
 if screen!="honors" or save_data.honors.get(key,0)!=1:return
 for def in HONORS:
  if def[0]!=key:continue
  # Write the receipt and both currencies together before changing live values.
  var next=save_data.duplicate(true)
  next.honors[key]=2
  next.gold+=def[4]
  next.cores+=def[5]
  if not write_checkpoint(save_path(),next):
   notify("Could not save. Your reward is still available.")
   return
  save_data.honors[key]=2
  save_data.gold=next.gold
  save_data.cores=next.cores
  buttons.clear()
  snd("coin")
  var bonus="   •   +%d "%def[5]+("core" if def[5]==1 else "cores") if def[5]>0 else ""
  notify(def[1]+"   •   +"+as_number(def[4])+" gold"+bonus)
  return

func honor_action(a):
 match a[0]:
  "honors":
   if screen not in ["village","ledger"]:return
   honor_origin=screen
   if sync_honors(false):persist()
   honor_tab=0
   for tab in HONOR_TABS.size():
    if rewards_ready(tab)>0:
     honor_tab=tab
     break
   honor_until=0
   enter("honors")
  "honor_tab":
   if screen!="honors" or a[1]<0 or a[1]>=HONOR_TABS.size():return
   honor_tab=a[1]
   buttons.clear()
  "honor_back":
   if screen=="honors":enter(honor_origin)
  "claim_honor":claim_honor(a[1])
  "find_foes":
   if screen not in ["honors","journal"] or not HUNTS.has(a[1]):return
   sight_origin=screen
   sight_category=a[1]
   sight_page=0
   enter("sightings")
  "sight_page":
   if screen!="sightings":return
   sight_page=posmod(a[1],sight_pages())
   buttons.clear()
  "sight_back":
   if screen=="sightings":enter(sight_origin)


func honor_marker(p,count):
 if not count:return
 draw_circle(p,18,Color("170c1b"))
 draw_circle(p,15,Color("962637"))
 draw_arc(p,16,0,TAU,40,GOLD,1.6,true)
 txt(count,p.x,p.y,16,LIGHT)

func framed_honor(key,state,mid,side):
 # Both layers use the same center, including the compact HUD and reward sizes.
 image_at("honor_frames/"+HONOR_FRAMES[state],mid.x,mid.y,side,side)
 image_at("honors/"+key,mid.x,mid.y,side*.64,side*.64)

func village_overlay():
 super.village_overlay()
 var r=Rect2(388,23,243,59)
 var available=rewards_ready()
 guild_box(r,available>0 or r.has_point(get_local_mouse_position()),available>0)
 framed_honor("sky",1 if available else 0,Vector2(425,52),59)
 txt("Achievements",532,52,17,LIGHT,0,true)
 honor_marker(Vector2(624,27),available)
 mark(r,["honors"])
 if available:txt("B    •    Collect rewards",510,103,17,GOLD)

func ledger_screen():
 super.ledger_screen()
 var ready=rewards_ready()
 tree_button("Achievements",800,834,383,72,["honors"],ready>0)
 honor_marker(Vector2(965,811),ready)
 txt("G   •   Guild Ledger",398,835,18,SUB)
 txt("B   •   Achievements",1205,835,18,SUB)

func honor_notice():
 if last_honor<0 or age>=honor_until or not save_data.has("honors"):return
 if screen=="fight" and result=="":return
 if screen not in ["fight","expeditions","mill","shop","pack","roster","orders","village","estate"]:return
 if screen=="fight" and mode==6:return
 var def=HONORS[last_honor]
 if save_data.honors.get(def[0],0)!=1:return
 var center=Vector2(800,187 if screen!="fight" else 147)
 var r=Rect2(center-Vector2(243,36),Vector2(486,72))
 guild_box(r,true)
 framed_honor(def[0],1,Vector2(r.position.x+50,center.y),70)
 txt("Achievement earned",center.x+26,center.y-14,16,GOLD)
 txt(def[1],center.x+26,center.y+12,21,LIGHT,0,true)

func honor_card(index,x,y):
 var def=HONORS[index]
 var key=def[0]
 var state=save_data.honors.get(key,0)
 var done=state>0
 var ready=state==1
 var goal=def[3]
 var progress=goal if done else mini(goal,honor_progress(key))
 guild_box(Rect2(x,y,719,184),ready,ready)
 var mid=Vector2(x+94,y+92)
 framed_honor(key,state,mid,176)
 var left=x+187
 var fs=27
 while fs>19 and serif.get_string_size(def[1],HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>330:fs-=1
 txt(def[1],left,y+42,fs,GOLD if done else LIGHT,-1,true)
 txt(def[2],left,y+86,18,LIGHT if done else SUB,-1)
 image_at(COIN,left+14,y+137,32)
 txt(as_number(def[4])+" gold",left+40,y+137,19,GOLD,-1)
 if def[5]>0:
  image_at(CORE,left+185,y+137,31)
  txt("%d "%def[5]+("core" if def[5]==1 else "cores"),left+210,y+137,19,Color("ebcaff"),-1)
 if ready:
  tree_button("Claim",x+606,y+134,185,57,["claim_honor",key],true)
 elif done:
  guild_diamond(Vector2(x+537,y+136),5,GREEN,GREEN)
  txt("Claimed",x+613,y+136,19,GREEN,0,true)
 else:
  txt("%d / %d"%[progress,goal],x+614,y+42,19,SUB)
  if HUNTS.has(key):
   tree_button("Find foes",x+606,y+134,183,54,["find_foes",key])
  else:
   bevel(Rect2(x+538,y+130,151,13),5,Color("100b19"),Color("78604a"),1)
   if progress>0:fade_rect(Rect2(x+540,y+132,147.0*progress/goal,9),"ffe4a1","c48731")

func honors_screen():
 desk_header("Achievements",["honor_back"],"Guild Ledger" if honor_origin=="ledger" else "Village","council",0)
 draw_rect(Rect2(0,822,1600,78),DARK)
 draw_line(Vector2(65,822),Vector2(1535,822),EDGE,1.4)
 for j in HONOR_TABS.size():
  var cx=800+(j-(HONOR_TABS.size()-1)*.5)*246
  tree_button(HONOR_TABS[j],cx,175,222,61,["honor_tab",j],j==honor_tab)
  honor_marker(Vector2(cx+99,154),rewards_ready(j))
 for slot in HONOR_PAGE_SIZE:
  honor_card(honor_tab*HONOR_PAGE_SIZE+slot,65+(slot%2)*751,230+floori(slot/2.0)*199)
 var count=save_data.honors.size()
 var waiting=rewards_ready()
 txt("%d / %d earned"%[count,HONORS.size()],333,856,21,LIGHT,0,true)
 for j in HONORS.size():
  var lit=save_data.honors.has(HONORS[j][0])
  var color=GOLD if lit else Color("513f3d")
  guild_diamond(Vector2(512.5+j*15+floori(j/6.0)*10,856),5.3,color,EDGE)
 var caption="All rewards claimed" if count==HONORS.size() and waiting==0 else ("%d ready to claim"%waiting if waiting else "No rewards pending")
 txt(caption,1260,856,21,GOLD if waiting else SUB)

func sight_pages():
 return ceili(HUNTS[sight_category].size()/10.0)

func encounter_hint(key):
 if key=="bell_keeper":return "Bell Keeper challenge   •   After Chapter VI"
 for i in CHAPTERS.size():
  var chapter=CHAPTERS[i]
  for w in chapter.waves.size():
   if key in chapter.waves[w]:
    return chapter.name+"   •   Wave %d"%(w+1)
 # Use the current floor as the starting point since the tower repeats.
 for offset in 50:
  var floor_no=save_data.tower+offset
  if key in encounter_pack(true,floor_no):return "Endless Tower   •   Floor %d"%floor_no
 return "Location unknown"

func journal_screen():
 super.journal_screen()
 tree_button("All monsters",433,53,211,53,["find_foes","bestiary"])

func sightings_screen():
 desk_header("Monster Guide",["sight_back"],"Achievements" if sight_origin=="honors" else "Field Journal","guild",0)
 draw_rect(Rect2(0,108,1600,77),DARK)
 draw_rect(Rect2(0,788,1600,112),DARK)
 var group=HUNTS[sight_category]
 var discovered=sightings_for(group)
 var sorted=[]
 for known in [false,true]:
  for key in group:
   if save_data.journal.has(key)==known:sorted.append(key)
 txt("%d / %d discovered     •     Meet a foe in battle to add it to Oren’s journal."%[discovered,group.size()],800,152,21,GOLD)
 var first=sight_page*10
 var end=mini(sorted.size(),first+10)
 var dy=(5-ceili((end-first)/2.0))*58
 for i in range(first,end):
  var key=sorted[i]
  var known=save_data.journal.has(key)
  var x=94+(i%2)*720
  var y=204+dy+floori((i-first)/2.0)*116
  if i==end-1 and i%2==0:x+=360
  guild_box(Rect2(x,y,691,103),known)
  var kind="ironridge_captain" if key=="bell_keeper" else key
  var anim=beasts[kind].stand
  var frame=anim[int(age*5)%anim.size()]
  var sc=minf(86.0/frame[2],83.0/frame[3])
  var at=Vector2(x+67,y+90)
  oval(at,37,7,Color("0a0711aa"))
  sprite(tex("foes/"+kind),frame,at,sc,false,Color.WHITE if known else Color(.60,.57,.7))
  txt(key.capitalize(),x+135,y+32,22,GOLD if known else LIGHT,-1,true)
  txt(encounter_hint(key),x+135,y+69,18,SUB,-1)
  txt("Recorded" if known else "Unseen",x+651,y+32,17,GREEN if known else SUB,1)
 if sight_pages()>1:
  tree_button("Previous",575,835,255,60,["sight_page",posmod(sight_page-1,sight_pages())])
  txt("%d / %d"%[sight_page+1,sight_pages()],800,835,21,GOLD)
  tree_button("Next",1025,835,255,60,["sight_page",posmod(sight_page+1,sight_pages())])
 else:txt("Previously cleared tower encounters return every 50 floors.",800,835,18,SUB)

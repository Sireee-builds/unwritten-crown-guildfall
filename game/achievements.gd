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
 ["sky","Beyond the Clouds","Clear Endless Tower floor 50.",50,1250,3]]
const HONOR_TABS=["Story","Guild","Trials"]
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

func honor_progress(key):
 match key:
  "road":return save_data.quests&1
  "contracts":return three_count(save_data.quests)
  "signal","crossing","aurelis":return save_data.campaign
  "silence":return int(save_data.get("bell_trophy",false)==true)
  "recruit","reunion":return save_data.owned.size()
  "squad":return save_data.party.size()
  "mill":return int(save_data.mill==true)
  "voyage":return save_data.expeditions_done
  "scholar":return save_data.journal.size()
  "steel","armor":
   var best=0
   for id in save_data.owned:
    if key=="steel":best=maxi(best,item_rank(id,0))
    else:best=maxi(best,armor_set_info(id).pieces)
   return best
  "depths":return three_count(save_data.dungeon_mask)
  "arena":return maxi(0,save_data.arena-1)
  "spire","sky":return maxi(0,save_data.tower-1)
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
  if tab!=-1 and floori(i/6.0)!=tab:continue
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
   if screen!="honors" or a[1] not in [0,1,2]:return
   honor_tab=a[1]
   buttons.clear()
  "honor_back":
   if screen=="honors":enter(honor_origin)
  "claim_honor":claim_honor(a[1])


func honor_marker(p,count):
 if not count:return
 draw_circle(p,18,Color("170c1b"))
 draw_circle(p,15,Color("962637"))
 draw_arc(p,16,0,TAU,40,GOLD,1.6,true)
 txt(count,p.x,p.y,16,LIGHT)

func village_overlay():
 super.village_overlay()
 var r=Rect2(388,23,243,59)
 var available=rewards_ready()
 guild_box(r,available>0 or r.has_point(get_local_mouse_position()),available>0)
 image_at("honors/sky",425,51,53)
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
 image_at("honors/"+def[0],r.position.x+50,center.y,61)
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
 if done:aura(mid,150,150,Color(1,.68,.26,.28 if ready else .14))
 draw_circle(mid,68,Color("110c1a99"))
 draw_arc(mid,69,0,TAU,80,Color("a27a45") if done else Color("594751"),1.3,true)
 image_at("honors/"+key,mid.x,mid.y,128,128,Color.WHITE if done else Color(.8,.77,.85))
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
  bevel(Rect2(x+538,y+130,151,13),5,Color("100b19"),Color("78604a"),1)
  if progress>0:fade_rect(Rect2(x+540,y+132,147.0*progress/goal,9),"ffe4a1","c48731")

func honors_screen():
 desk_header("Achievements",["honor_back"],"Guild Ledger" if honor_origin=="ledger" else "Village","council",.76)
 for j in HONOR_TABS.size():
  var cx=800+(j-1)*333
  tree_button(HONOR_TABS[j],cx,175,301,65,["honor_tab",j],j==honor_tab)
  honor_marker(Vector2(cx+134,155),rewards_ready(j))
 for slot in HONOR_PAGE_SIZE:
  honor_card(honor_tab*HONOR_PAGE_SIZE+slot,65+(slot%2)*751,230+floori(slot/2.0)*199)
 var count=save_data.honors.size()
 var waiting=rewards_ready()
 txt("%d / %d earned"%[count,HONORS.size()],333,856,21,LIGHT,0,true)
 for j in HONORS.size():
  var lit=save_data.honors.has(HONORS[j][0])
  var color=GOLD if lit else Color("513f3d")
  guild_diamond(Vector2(553+j*29,856),7,color,EDGE)
 var caption="All rewards claimed" if count==HONORS.size() and waiting==0 else ("%d ready to claim"%waiting if waiting else "No rewards pending")
 txt(caption,1260,856,21,GOLD if waiting else SUB)

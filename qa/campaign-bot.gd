extends SceneTree

# This suite can read the project assets but never opens a real save file.
class Trial:
 extends "res://main.gd"
 var last_save={}
 func save_path():return "user://guildfall-tests/no-campaign-file.json"
 func persist():last_save=save_data.duplicate(true)
 func _ready():
  add_child(voice_bus)
  muted=true
  profile(false)

var a
var failures=0
var checks=0
var views=0
var battles=0
var first_prizes=[]
var checked_sprites={}

func _initialize():
 run.call_deferred()

func verify(ok,note):
 checks+=1
 if not ok:
  failures+=1
  if failures<=30:print("FAIL ",note)

func frame():
 a.queue_redraw()
 await process_frame
 await process_frame
 views+=1
 var viewport_rect=Rect2(0,0,1600,900)
 verify(not a.buttons.is_empty(),"No controls on "+a.screen)
 for i in a.buttons.size():
  var rect=a.buttons[i][0]
  var action=a.buttons[i][1]
  verify(rect.has_area() and viewport_rect.encloses(rect),str("Invalid target ",a.screen," ",action," ",rect))
  for j in i:
   var other=a.buttons[j]
   verify(not rect.intersects(other[0]),str("Overlap ",a.screen," ",action," and ",other[1]))
 if a.screen=="campaign":
  var nodes=a.buttons.filter(func(b):return b[1][0]=="chapter")
  verify(nodes.size()==8,"Expected eight map nodes")
  for i in 8:
   verify(has_action(["chapter",i]),"Missing chapter node "+str(i+1))

func has_action(action):
 for b in a.buttons:
  if b[1]==action:return true
 return false

func click(action):
 for b in a.buttons:
  if b[1]==action:
   a.tap(b[0].get_center())
   return true
 verify(false,str("Cannot find ",action," on ",a.screen))
 return false

func enter_map():
 a.enter("campaign")
 await frame()
 verify(a.campaign_index==mini(a.save_data.campaign,7),"Entry should select the next chapter, capped at eight")

func only_sightings_changed(before,encountered):
 # Entering a battle records actual first sightings without unlocking prizes.
 var expected=before.duplicate(true)
 for kind in encountered:
  if kind in expected.journal:continue
  var note=a.save_data.journal.get(kind,{})
  if note.is_empty() or note.loot!="" or note.counter!="" or note.place=="" or note.style=="":return false
  expected.journal[kind]=note
 return a.save_data==expected

func navigation_and_locks():
 verify(a.CHAPTERS.size()==8,"Expected eight chapter definitions")
 verify(a.save_data.get("campaign",-1)==0,"A new Journey should start with no cleared chapters")
 await enter_map()
 var untouched=a.save_data.duplicate(true)
 click(["go","roster"])
 await frame()
 verify(a.screen=="roster","Missing campaign roster route")
 click(["go","campaign"])
 await frame()
 verify(a.screen=="campaign","Roster did not return to campaign")
 for index in range(1,8):
  click(["chapter",index])
  await frame()
  verify(a.campaign_index==index,"Locked map node cannot be inspected: "+str(index+1))
  # Exercise the action itself, including when its button is disabled.
  if has_action(["start",7]):click(["start",7])
  else:a.execute(["start",7])
  verify(a.screen=="campaign","Skipped locked chapter "+str(index+1))
  verify(a.save_data==untouched,"Locked chapter changed save")
  if a.screen!="campaign":await enter_map()
  else:await frame()
 click(["chapter",0])
 await frame()
 verify(a.campaign_index==0,"Chapter one did not select")
 if not click(["start",7]):return
 verify(a.screen=="fight" and a.mode==7 and a.tier==1,"Chapter one launch")
 if a.screen!="fight":return
 await frame()
 click(["pause"])
 await frame()
 click(["leave"])
 await frame()
 verify(a.screen=="campaign" and only_sightings_changed(untouched,["field_hound"]),"Retreat must preserve campaign state except for one sighting")
 var after_retreat=a.save_data.duplicate(true)
 if not click(["start",7]):return
 # Reach defeat through the normal all-allies-down check.
 for member in a.team:member.hp=0
 a.update_combat(.05)
 verify(a.result=="Defeat" and a.save_data==after_retreat,"Defeat changed progress")
 await frame()
 click(["leave"])
 await frame()
 verify(a.screen=="campaign","Defeat return")

func enemy_assets(location):
 verify(a.foes.size()>0,location+" no foes")
 for f in a.foes:
  if f.id>=0:
   verify(f.id<a.rules.heroes.size(),location+" invalid hero id")
   continue
  var key=f.kind
  verify(a.beasts.has(key),location+" unknown monster "+str(key))
  if not a.beasts.has(key) or checked_sprites.has(key):continue
  checked_sprites[key]=true
  var path="res://art/foes/"+key+".png"
  verify(ResourceLoader.exists(path,"Texture2D"),location+" missing sprite "+path)
  for animation in ["stand","walk","attack1"]:
   verify(not a.beasts[key].get(animation,[]).is_empty(),location+" missing "+key+" "+animation)

func play_round(index):
 var wave_seen=0
 for tick in 3600:
  if not a.result.is_empty():break
  if wave_seen!=a.wave:
   wave_seen=a.wave
   enemy_assets("Chapter %d wave %d"%[index+1,a.wave])
  if tick%5==0:
   var lead=a.team[a.active]
   var target=a.nearest(lead,a.foes)
   if lead.hp>0 and target!=null:
    if a.focus==null or a.focus.hp<=0:a.battle_tap(target.p-Vector2(0,65))
    for j in [3,2,1,0]:
     if lead.skills[j]<=0:
      a.skill(lead,j)
      if lead.skills[j]>0:break
  a.age+=.05
  a.update_combat(.05)
 battles+=1
 verify(a.result=="Victory" and wave_seen==a.waves,"Did not clear chapter %d in 180 seconds, got %s"%[index+1,a.result])
 return a.result=="Victory"

func story_round(index,replay):
 var count=a.save_data.campaign
 var note=("Replay " if replay else "Chapter ")+str(index+1)
 click(["chapter",index])
 await frame()
 verify(a.campaign_index==index,note+" wrong selection")
 var old=a.save_data.duplicate(true)
 if not click(["start",7]):return false
 verify(a.screen=="fight" and a.mode==7 and a.tier==index+1,note+" wrong battle")
 if a.screen!="fight" or a.mode!=7:return false
 verify(only_sightings_changed(old,a.CHAPTERS[index].waves[0]),note+" charged on entry or recorded unencountered monsters")
 var payout=[a.win_gold,a.win_xp,a.win_cores]
 await frame()
 if not play_round(index):return false
 await frame()
 var earned=[a.save_data.gold-old.gold,a.save_data.xp[old.party[0]]-old.xp[old.party[0]],a.save_data.cores-old.cores]
 verify(earned==payout,note+" wrong payment "+str(earned)+" expected "+str(payout))
 for id in old.party:verify(a.save_data.xp[id]-old.xp[id]==payout[1],note+" wrong XP for "+a.NAMES[id])
 if replay:
  var first=first_prizes[index]
  var reduced=false
  for i in 3:
   verify(earned[i]>=0 and earned[i]<=first[i],note+" invalid repeat prize")
   if earned[i]<first[i]:reduced=true
  verify(reduced,note+" repeated the full first-clear payment")
 else:
  verify(earned[0]>0 or earned[1]>0 or earned[2]>0,note+" no first-clear payment")
  first_prizes.append(earned)
 var expected=count if replay else index+1
 verify(a.save_data.campaign==expected and expected<=8,note+" bad progression count")
 verify(a.last_save.get("campaign",-1)==expected,note+" progress missing from save")
 verify(a.save_data.runs==old.runs and a.save_data.paid==old.paid and a.save_data.tower==old.tower,note+" unrelated limits changed")
 var paid=a.save_data.duplicate(true)
 a.finish(true)
 a.update_combat(.05)
 verify(a.save_data==paid,note+" reward granted twice")
 click(["leave"])
 await frame()
 verify(a.screen=="campaign" and a.campaign_index==mini(expected,7),note+" incorrect Continue route")
 print(note," reward ",earned," cleared=",a.save_data.campaign)
 return true

func story():
 # Use an isolated, upgraded party. Play every battle through targeting,
 # skills, ally AI and normal wave completion. Never force a victory.
 a.profile(true)
 a.save_data.campaign=0
 a.save_data.xp.fill(60*600)
 for attr in ["weapon","armor","talent"]:a.save_data[attr].fill(15)
 await enter_map()
 for index in 8:
  if not await story_round(index,false):return
  # A replay before the end must not advance to an unearned chapter.
  if index==0:
   if not await story_round(index,true):return
 verify(a.save_data.campaign==8,"The final chapter did not complete the campaign")
 await enter_map()
 for index in 8:
  if not await story_round(index,true):return
 verify(a.save_data.campaign==8,"Replays exceeded or reduced the campaign completion cap")

func tower():
 var original=a.save_data.duplicate(true)
 var encountered=[]
 for rank in range(1,51):
  a.enter("arena")
  a.combat(6,rank)
  verify(a.mode==6 and a.tier==rank,"Tower floor "+str(rank))
  enemy_assets("Tower floor "+str(rank))
  for unit in a.foes:
   verify(a.beasts.has(unit.kind),"Unresolved tower enemy "+str(unit.kind))
   if unit.kind not in encountered:encountered.append(unit.kind)
 verify(only_sightings_changed(original,encountered),"Spawning tower floors changed unrelated progress")
 print("Validated 50 tower floors and ",checked_sprites.size()," distinct enemy sprite sheets across both modes")

func run():
 seed(14209)
 a=Trial.new()
 root.add_child(a)
 a.set_process(false)
 await navigation_and_locks()
 await story()
 tower()
 print("Campaign battles=",battles," views=",views," checks=",checks," failures=",failures)
 a.queue_free()
 await process_frame
 quit(int(failures>0))

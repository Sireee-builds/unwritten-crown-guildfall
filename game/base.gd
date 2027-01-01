extends Node2D

const GOLD=Color("ffda8f")
const LIGHT=Color("fff2d6")
const SUB=Color("d8cbbf")
const GREEN=Color("96edbf")
const RED=Color("ff9691")
const EDGE=Color("a5865b")
const DARK=Color("14101df8")
const NAMES=["Halla","Garrick","Kestrel","Edda","Torren","Corvin","Nyra","Liora"]
const ROLE=["Spear Fighter","Swordsman","Archer","Alchemist","Shield Bearer","Storm Mage","Assassin","Healer"]
const KIT=[
 ["flurry","leap","whirl","sun_spear"],["cleave","ground_breaker","war_cry","crownbreaker"],
 ["split_arrow","pinning_shot","arrow_rain","great_hunt"],["fire_bottle","frost_bottle","brave_brew","the_big_one"],
 ["shield_bash","challenge","shield_wall","lions_bastion"],["chain_spark","gust","storm_cloud","eye_of_the_storm"],
 ["shadow_step","poisoned_blades","smoke","thousand_cuts"],["mend","circle_of_light","second_breath","dawnlight"]]
const COIN="codex/hud/gold"
const CORE="ui/icons/item/dark_crystal"
const PLACES=["Guild Hall","Quest Board","Armory","Arena","Dungeons"]
const MARKS=[Vector2(318,167),Vector2(800,157),Vector2(1280,135),Vector2(119,420),Vector2(1480,500)]
const DESTS=[Vector2(320,474),Vector2(800,444),Vector2(1280,474),Vector2(232,576),Vector2(1370,576)]
const PATHS=["guild","quests","shop","arena","dungeons"]
var serif=preload("res://art/fonts/Cinzel-Bold.woff2")
var sans=preload("res://art/fonts/Inter-SemiBold.woff2")
var rules=JSON.parse_string(FileAccess.get_file_as_string("res://rules.json"))
var art=JSON.parse_string(FileAccess.get_file_as_string("res://sprites.json"))
var beasts=JSON.parse_string(FileAccess.get_file_as_string("res://beasts.json"))
var store={}
var save_data={}
var qa=false
var journey=1
var journey_count=1
var damaged_journey=false
var screen="village"
var age=0.0
var pos=Vector2(1800,1320)
var goal=Vector2.ZERO
var way=Vector2.DOWN
var moving=false
var site=-1
var buttons=[]
var toast=""
var until=0.0
var muted=false
var voice_bus=AudioStreamPlayer.new()
var voice_after=0.0
var hint_until=0.0

# Music preferences are per installation, independent of Journey and test saves.
const MUSIC_FILES=["theme_1","theme_2","festival_1","festival_2"]
const MUSIC_NAMES=["Theme I","Theme II","Festival I","Festival II"]
var music_players=[]
var music_choice=0
var music_volume=7
var fx_volume=7
var voice_volume=7
var music_origin="title"
var music_unlocked=false
var music_envelope=[0.0,0.0,0.0,0.0]
var music_duck=0.0

func audio_path():
 return "user://music.cfg"

func music_init():
 if not music_players.is_empty():return
 var cfg=ConfigFile.new()
 if cfg.load(audio_path())==OK:
  music_choice=clampi(int(cfg.get_value("audio","theme",0)),0,3)
  music_volume=clampi(int(cfg.get_value("audio","volume",7)),0,10)
  fx_volume=clampi(int(cfg.get_value("audio","effects",7)),0,10)
  voice_volume=clampi(int(cfg.get_value("audio","voice",7)),0,10)
  muted=bool(cfg.get_value("audio","mute_all",false))
 apply_voice_volume()
 AudioServer.set_bus_mute(0,muted)
 for i in 4:
  var channel=AudioStreamPlayer.new()
  channel.volume_db=-80
  channel.name="Music"+str(i+1)
  add_child(channel)
  var song=getres("art/audio/music/"+MUSIC_FILES[i]+".ogg")
  if song!=null:song.loop=true
  channel.stream=song
  music_players.append(channel)

func _exit_tree():
 for channel in music_players:
  channel.stop()
  channel.stream=null
 music_players.clear()

func audio_save():
 if music_players.is_empty():return
 var cfg=ConfigFile.new()
 cfg.set_value("audio","theme",music_choice)
 cfg.set_value("audio","volume",music_volume)
 cfg.set_value("audio","effects",fx_volume)
 cfg.set_value("audio","voice",voice_volume)
 cfg.set_value("audio","mute_all",muted)
 if cfg.save(audio_path())!=OK:notify("Audio options could not be saved.")

func music_unlock():
 if music_players.is_empty() or music_unlocked:return
 music_unlocked=true
 music_update(0)

func music_update(dt):
 if not music_unlocked:return
 var talking=voice_bus.playing or screen=="intro"
 music_duck=move_toward(music_duck,1.0 if talking else 0.0,dt*(7 if talking else 2))
 var target_db=(0.0 if screen in ["title","music","saves","settings","credits"] else -3.0)-4.0*music_duck
 for i in music_players.size():
  var player=music_players[i]
  var target=1.0 if i==music_choice and music_volume>0 and not muted else 0.0
  if target>0.0 and not player.playing and player.stream!=null:
   player.volume_db=-80.0
   player.play()
  if not player.playing:continue
  music_envelope[i]=move_toward(music_envelope[i],target,dt*1.65)
  var gain=music_envelope[i]*music_volume*.1
  player.volume_db=target_db+linear_to_db(maxf(.0001,gain))
  if target==0 and music_envelope[i]<=0:player.stop()

func choose_music(i):
 if i<0 or i>=4:return
 # Only the loudest outgoing track continues through a rapid switch.
 var previous=-1
 for j in music_players.size():
  if j==i or not music_players[j].playing:continue
  if previous<0 or music_envelope[j]>music_envelope[previous]:previous=j
 for j in music_players.size():
  if j!=i and j!=previous and music_players[j].playing:
   music_players[j].stop()
   music_envelope[j]=0.0
 music_choice=i
 if music_volume==0:music_volume=7
 music_unlock()
 music_update(0.0)
 audio_save()

func set_music_volume(v):
 music_volume=clampi(v,0,10)
 music_update(0.0)
 audio_save()

var developer_tools=false
func _ready():
 if OS.has_feature("web"):
  developer_tools=JavaScriptBridge.get_interface("window").location.search=="?qa=1"
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 add_child(voice_bus)
 music_init()
 var slots=ConfigFile.new()
 var indexed=slots.load(slots_path())==OK
 if indexed:
  journey_count=maxi(1,slots.get_value("slots","count",1))
  journey=clampi(slots.get_value("slots","current",1),1,journey_count)
 recover_journey_index(indexed)
 profile(false)
 screen="title"
 randomize()

# A failed index write must not hide later saves or let New Game reuse
# an occupied slot. Match only the exact save and checkpoint filenames.
func recover_journey_index(indexed):
 var directory=journey_path(1).get_base_dir()
 if not DirAccess.dir_exists_absolute(directory):return
 var suffix=RegEx.create_from_string("[0-9]+$")
 var last_auto=0
 for filename in DirAccess.get_files_at(directory):
  if not filename.ends_with(".json"):continue
  var number=suffix.search(filename.get_basename())
  var n=int(number.get_string()) if number else 1
  if n<1:continue
  if filename==journey_path(n).get_file():last_auto=maxi(last_auto,n)
  elif filename!=snapshot_path(n).get_file():continue
  journey_count=maxi(journey_count,n)
 if last_auto>0 and (not indexed or not FileAccess.file_exists(journey_path(journey))):
  journey=last_auto

func choose_journey(n):
 journey=n
 journey_count=maxi(journey_count,n)
 var slots=ConfigFile.new()
 slots.set_value("slots","count",journey_count)
 slots.set_value("slots","current",journey)
 if slots.save(slots_path())!=OK:notify("Could not remember this Journey.")
 profile(false)
const PLAYER_NAME_LIMIT=16
var name_spaces=RegEx.create_from_string("[\\p{Z}\\p{Cc}\\p{Cf}]+")
func clean_player_name(value,founder:int) -> String:
 var player=""
 if value is String:
  player=name_spaces.sub(value," ",true).strip_edges().left(PLAYER_NAME_LIMIT).strip_edges()
 if not player.is_empty():return player
 return NAMES[founder] if founder>=0 and founder<NAMES.size() else NAMES[0]

func player_label(data) -> String:
 return clean_player_name(data.get("player_name",""),int(data.get("starter",0)))

func fitted_text_size(label:String,available:float,preferred:int) -> int:
 while preferred>12 and sans.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,preferred).x>available:
  preferred-=1
 return preferred

func set_starter(id:int) -> bool:
 # Only a fresh Journey can choose its free recruit. Changing the party
 # leader later must leave both the founder and purchased slots intact.
 if qa or save_data.get("begun",true) or id<0 or id>=NAMES.size():return false
 if damaged_journey:
  # Keep the unreadable slot and its checkpoint available for recovery.
  choose_journey(journey_count+1)
  if damaged_journey or save_data.begun:return false
 save_data.starter=id
 save_data.player_name=NAMES[id]
 save_data.party=[id]
 save_data.owned=[id]
 save_data.slots=1
 return true

func save_integer(value):
 return (value is int or value is float) and value==int(value)

# Both Continue and the checkpoint browser must validate the same fields
# before indexing arrays. Legacy saves can omit fields added in later builds.
func profile_data(path):
 var json=JSON.new()
 if json.parse(FileAccess.get_file_as_string(path))!=OK:return {}
 var data=json.data
 if not data is Dictionary or data.is_empty():return {}
 if not data.get("day","") is String or not data.get("begun",true) is bool:return {}
 for key in ["starter","slots","gold","cores","quests","campaign","tower","arena","paid","home_rank","chest_rank"]:
  if data.has(key) and not save_integer(data[key]):return {}
 for key in ["owned","party"]:
  if not data.has(key):continue
  var group=data[key]
  if not group is Array or group.is_empty() or group.size()>(4 if key=="party" else NAMES.size()):return {}
  var seen=[]
  for id in group:
   if not save_integer(id) or id<0 or id>=NAMES.size() or id in seen:return {}
   seen.append(id)
 for key in ["xp","weapon","armor","talent","helm","boots","runs"]:
  if not data.has(key):continue
  var values=data[key]
  if not values is Array or values.size()!=(3 if key=="runs" else NAMES.size()):return {}
  if not values.all(save_integer):return {}
 for key in ["backpack","vault"]:
  var items=data.get(key,[])
  if not items is Array:return {}
  for item in items:
   if not item is Array or item.size()<3 or not item.all(save_integer):return {}
   if item[0]<0 or item[0]>=NAMES.size() or item[1]<0 or item[1]>=SLOT_RANK.size() or item[2]<0 or item[2]>=LOOT_GRADE.size():return {}
 return data

func profile(test):
 qa=test
 damaged_journey=false
 save_data={"begun":false,"starter":0,"gold":0,"cores":0,"slots":1,"owned":[0],"party":[0],"xp":[0,0,0,0,0,0,0,0],"weapon":[0,0,0,0,0,0,0,0],"armor":[0,0,0,0,0,0,0,0],"talent":[0,0,0,0,0,0,0,0],"quests":0,"campaign":0,"tower":1,"arena":1,"day":"","runs":[0,0,0],"paid":0}
 if qa:
  save_data.gold=200000
  save_data.cores=80
  save_data.party=[0,1,2,7]
  save_data.owned=[0,1,2,7]
  save_data.slots=4
  save_data.xp.fill(5400)
 var path=save_path()
 if FileAccess.file_exists(path):
  var loaded=profile_data(path)
  if loaded.is_empty():
   damaged_journey=true
   notify("Journey %d could not be read. Check Load Game for a manual save."%journey)
  else:
   save_data.merge(loaded,true)
   if not loaded.has("begun"):save_data.begun=true
 for k in ["starter","slots","gold","cores","quests","campaign","tower","arena","paid"]:
  save_data[k]=int(save_data[k])
 for k in ["party","owned","xp","armor","weapon","talent","runs"]:
  for j in save_data[k].size():
   save_data[k][j]=int(save_data[k][j])
 if save_data.starter<0 or save_data.starter>=NAMES.size():save_data.starter=0
 save_data.player_name=player_label(save_data)
 save_data.campaign=clampi(save_data.campaign,0,8)
 init_holdings()
 reset_day()
 pos=Vector2(1800,1320)
func slots_path():
 return "user://journeys.cfg"
func journey_path(n):
 return "user://journey.json" if n==1 else "user://journey%d.json"%n
func snapshot_path(n):
 return "user://checkpoint%d.json"%n
func save_path():
 return "user://lab.json" if qa else journey_path(journey)
func persist():
 # Initializing daily counters must never overwrite a damaged autosave.
 if damaged_journey:return
 var f=FileAccess.open(save_path(),FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(save_data))
  f.close()
 else:
  notify("Save unavailable in this browser.")
func reset_day():
 var today=Time.get_date_string_from_system()
 if today>save_data.day:
  save_data.day=today
  save_data.runs=[0,0,0]
  save_data.paid=0
  persist()
func level(i):
 return mini(100,1+int(save_data.xp[i]/600.0))
func getres(path):
 if not store.has(path):
  if path.ends_with(".jpg"):
   # Keep the original JPEG in the pack instead of re-encoding decoded pixels.
   var picture=Image.new()
   var status=picture.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://"+path))
   if status!=OK:
    push_error("Unable to decode "+path)
    return null
   store[path]=ImageTexture.create_from_image(picture)
  else:
   var resource=load("res://"+path)
   # Build the same smaller texture levels once on demand, keeping them out
   # of the download. Never generate levels for multi-frame combat atlases.
   if resource is Texture2D and (path.begins_with("art/crests/") or path.begins_with("art/guild/faces/") or path in ["art/dframes.png","art/levels.png","art/regalia.png","maps/realm.png"]):
    var pixels=resource.get_image()
    if pixels and not pixels.has_mipmaps() and pixels.generate_mipmaps()==OK:
     resource=ImageTexture.create_from_image(pixels)
   store[path]=resource
 return store[path]
func tex(k):
 return getres("art/"+k+".png")
func apply_voice_volume():
 if voice_volume==0:voice_bus.stop()
 voice_bus.volume_db=-4.0+linear_to_db(maxf(.0001,voice_volume/7.0))
func snd(name,vol=-12.0):
 if muted or fx_volume==0:return
 var node=AudioStreamPlayer.new()
 add_child(node)
 node.stream=getres("art/audio/sfx/"+name+".wav")
 node.volume_db=vol+linear_to_db(fx_volume/7.0)
 node.finished.connect(node.queue_free)
 node.play()
func say(id,line,priority=false):
 if muted or voice_volume==0 or (not priority and (age<voice_after or voice_bus.playing)):return
 var k="art/audio/guild/"+rules.heroes[id]+"_"+line+".ogg"
 if ResourceLoader.exists("res://"+k):
  voice_bus.stream=getres(k)
  voice_bus.play()
  voice_after=age+2.7
func notify(s):
 toast=s
 until=age+2.45
func corners(r,strong=true):
 var sz=minf(41.0,minf(r.size.x,r.size.y)*.32)
 var img=tex("codex/kit/ui/slot_selected")
 var half=img.get_size()*.5
 for i in 4:
  var anchor=Vector2(i%2,int(i/2.0))
  draw_texture_rect_region(img,Rect2(r.position+(r.size-Vector2(sz,sz))*anchor,Vector2(sz,sz)),Rect2(half*anchor,half),Color(1.35,1.25,1,.99 if strong else .6))
func panel(r,sel=false,fill=DARK):
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var h=r.size.y
 if h>60 and w>60 and fill==DARK:
  var img=tex("codex/ui/card" if h>215 else "codex/ui/status_frame")
  var pad=Vector2(24,24) if h>215 else Vector2(14,14)
  RenderingServer.canvas_item_add_nine_patch(get_canvas_item(),r,Rect2(Vector2.ZERO,img.get_size()),img.get_rid(),pad,pad)
  if sel or (h in [280,355,498] and r.has_point(get_local_mouse_position())):
   corners(r,sel)
  return
 var d=minf(10,h*.18)
 var pts=PackedVector2Array([Vector2(x+d,y),Vector2(x+w-d,y),Vector2(x+w,y+d),Vector2(x+w,y+h-d),Vector2(x+w-d,y+h),Vector2(x+d,y+h),Vector2(x,y+h-d),Vector2(x,y+d)])
 draw_colored_polygon(pts,fill)
 pts.append(pts[0])
 draw_polyline(pts,GOLD if sel else EDGE,2.4 if sel else 1.5,true)
func txt(s,x,y,size=22,col=LIGHT,align=0,fancy=false):
 var font=serif if fancy else sans
 var ss=str(s)
 var w=font.get_string_size(ss,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var p=Vector2(round(x-w*(align+1)*.5),round(y+(font.get_ascent(size)-font.get_descent(size))*.5))
 draw_string(font,p+Vector2(1,2),ss,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("090412ed"))
 draw_string(font,p,ss,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func image_at(k,x,y,w,h=0,mod=Color.WHITE):
 var hh=h if h>0 else w
 draw_texture_rect(tex(k),Rect2(x-w*.5,y-hh*.5,w,hh),false,mod)
func mark(r,action):
 buttons.append([r,action])
# Art follows the action. State changes such as a dodge cooldown keep their crest.
func action_crest(label,a):
 match a[0]:
  "go":
   if label=="Back":return "back"
   if label=="Recruit":return "recruit"
   if label=="Train for XP":return "train"
   return {"shop":"forge","map":"roadmap","dungeons":"delve"}.get(a[1],a[1])
  "forge":
   if label=="Upgrade Mastery":return "master"
   return "forge" if a[1]=="item" else a[1]
  "start":
   if a[1]==0:return "mission" if label=="Accept Mission" else "contract"
   if a[1]==4:return "spar"
   return "fight" if a[1]==5 else "dungeon"
  "leave":return {"Quit":"quit","Retreat":"retreat","Return":"return"}.get(label,"victory")
  "browse":return "prev" if a[1]<0 else "next"
  "home_leave":return "home_exit" if label=="Village" else "leave_home"
  "title":return "back" if label=="Back" else "start_game"
  "skip_battle":return "skip"
  "music_back":return "back"
  "mute":return "sound"
  "launch","toggle","load_slot":return "journey"
 return a[0]
func btn(s,x,y,w,action,hot=false,h=52,fs=21):
 crest_button(action_crest(s,action),s,x,y,w,h+6,action,hot,fs)
func cta(s,x,y,w,action):
 crest_button(action_crest(s,action),s,x,y,w,minf(76,w*.23),action,false,25)
func frame_square(x,y,side,is_skill=false,tint=Color.WHITE):
 var src=Rect2(932 if is_skill else 44,21,800,820)
 var dst=Rect2(x-side*.5,y-side*.524,side,side*1.025)
 draw_texture_rect_region(tex("regalia"),dst,src,tint)
func framed_face(id,x,y,side,lit=true,dead=false):
 var light=Color.WHITE if lit else Color(.74,.75,.82)
 if dead:light=Color(.45,.43,.49)
 image_at("guild/faces/"+rules.heroes[id],x,y,side*.88,side*.88,Color(.4,.38,.42) if dead else Color.WHITE)
 frame_square(x,y,side,false,light)
func outlined(s,x,y,fs,front=LIGHT):
 var size=serif.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
 var at=Vector2(round(x-size.x*.5),round(y+(serif.get_ascent(fs)-serif.get_descent(fs))*.5))
 draw_string_outline(serif,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,6,Color("100919e8"))
 draw_string(serif,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,front)
func bg(id):
 draw_texture_rect(getres("maps/"+id+(".png" if id=="sunpit" else ".jpg")),Rect2(0,0,1600,900),false)
func oval(at,rx,ry,col):
 draw_set_transform(at,0,Vector2(1,ry/rx))
 draw_circle(Vector2.ZERO,rx,col)
 draw_set_transform(Vector2.ZERO)
func ring(at,r,col):
 draw_set_transform(at,0,Vector2(1,.29))
 draw_arc(Vector2.ZERO,r,0,TAU,54,col,4,true)
 draw_set_transform(Vector2.ZERO)
func bar(x,y,w,h,pct,col):
 draw_rect(Rect2(x-2,y-2,w+4,h+4),Color("140f17"))
 draw_rect(Rect2(x,y,w,h),Color("44333d"))
 draw_rect(Rect2(x,y,w*clamp(pct,0,1),h),col)
 draw_rect(Rect2(x,y,w*clamp(pct,0,1),2),Color(1,1,1,.27))
func sprite(texture,cell,p,sc,flip=false,tint=Color.WHITE):
 var src=Rect2(cell[0],cell[1],cell[2],cell[3])
 draw_set_transform(p,0,Vector2(-sc if flip else sc,sc))
 draw_texture_rect_region(texture,Rect2(Vector2(cell[4],cell[5]),src.size),src,tint)
 draw_set_transform(Vector2.ZERO)
func hero(i,p,dir,act="stand",progress=-1.0,sc=1.0,tint=Color.WHITE):
 var k=rules.heroes[i]
 var anim=art.people[k][act].at
 var face="east" if abs(dir.x)>.55 else ("north" if dir.y<0 else "south")
 if act=="walk" and abs(dir.x)>.3 and abs(dir.y)>.3:face="north-east" if dir.y<0 else "south-east"
 if not anim.has(face):face="east" if anim.has("east") else "south"
 var frames=anim[face]
 var j=int((age+i)*(11 if act=="walk" else 4))%frames.size() if progress<0 else clampi(int(progress*frames.size()),0,frames.size()-1)
 sprite(tex("guild/"+k),frames[j],p,sc,dir.x<0,tint)
func keys_dir():
 return Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
func enter(target):
 screen=target
 goal=Vector2.ZERO
 site=-1
 moving=false
 buttons.clear()
func village_overlay():
 var lead=save_data.party[0]
 image_at("guild/ui/companion_frame",192,72,348,107)
 framed_face(lead,72,72,91)
 var player=save_data.player_name
 var named=player!=NAMES[lead]
 txt(NAMES[lead],126,40 if named else 49,23 if named else 25,LIGHT,-1,true)
 txt("Lv. "+str(level(lead)),343,40 if named else 48,18,GOLD,1)
 if named:txt(player,235,67,fitted_text_size(player,215,17),SUB)
 var capped=level(lead)>=100
 var xp=save_data.xp[lead]%600
 bar(134,87,201,15,1.0 if capped else xp/600.0,Color("4fd4af"))
 txt("MAX" if capped else str(xp)+" / 600 XP",234,94,14)
 mark(Rect2(20,21,343,98),["go","roster"])
 crest_button("campaign","Campaign",800,49,292,88,["go","campaign"])
 txt("Willowbrook    •    "+("Ch. "+str(save_data.campaign+1) if save_data.campaign<8 else "Cleared"),800,102,19,GOLD)
 wallet()
 var labels=["Party","Quests","Arena","Dungeons","Map","Help","My Home"]
 var keys=["roster","quests","arena","delve","roadmap","help","homestead"]
 var routes=["roster","quests","arena","dungeons","map","help","estate"]
 for j in 7:
  crest_button(keys[j],labels[j],128+j*224,829,210,64,["walk_to" if j==6 else "go",routes[j]])
 for j in range(1,save_data.party.size()):
  var y=177+91*(j-1)
  var rect=Rect2(36,y-35,72,72)
  framed_face(save_data.party[j],72,y,74,rect.has_point(get_local_mouse_position()))
  draw_circle(Vector2(38,y+24),13,DARK)
  draw_arc(Vector2(38,y+24),13,0,TAU,24,GOLD,1.5,true)
  txt(j+1,38,y+23,16,GOLD)
  mark(rect,["lead",j])
func wallet(show_save=true):
 for i in 2:
  var x=1276+i*207
  image_at("crests/gold" if i==0 else "crests/core",x,50,196,55)
  var amount=str(save_data.gold if i==0 else save_data.cores)
  var split=amount.length()-3
  while split>0:
   amount=amount.insert(split,",")
   split-=3
  txt(amount,x+20,50,18 if amount.length()<9 else 15,GOLD if i==0 else Color("efcbff"))
 if qa and show_save:txt("QA SAVE",1482,91,15,GOLD)
func lead(j):
 if j>=save_data.party.size():return
 save_data.party.push_front(save_data.party.pop_at(j))
 persist()
 say(save_data.party[0],"start_1",true)
func tap(p):
 for j in range(buttons.size()-1,-1,-1):
  if buttons[j][0].has_point(p):
   execute(buttons[j][1])
   return
func execute(a):
 match a[0]:
  "lead":lead(a[1])
  "go":enter(a[1])
func footer():
 if age<until:
  var w=sans.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+62
  var y=734 if screen=="village" else (151 if screen=="fight" else 116)
  var x=800
  if screen=="title":y=756
  panel(Rect2(x-w/2,y-25,w,50),true)
  txt(toast,x,y,21,LIGHT)



# The two plain rails stretch independently. The ends and center jewel keep
# their proportions, even for a price, a long reply, or a very small target.
const LONG_BANNERS=["unlock","recruit","master","buy","talk1","talk2","mission","salvage_item"]
const ORIGINAL_BANNERS=["auto","pause","tower","climb","practice","monster","change","chapter","campaign","party"]
func crest_layout(key,w,h):
 var texture=tex("crests/"+key)
 var wide=key in LONG_BANNERS
 var old=key in ORIGINAL_BANNERS
 var unit=texture.get_width()*1.0/texture.get_height()
 var height=minf(h,w*(.19 if wide else (.31 if old else .35)))
 var natural=height*unit
 var end_l=natural*(.245 if wide else (.321 if old else .418))
 var end_r=natural*(.086 if wide else (.123 if old else .153))
 return [height,end_l,end_r]
func crest_rail(key,x,y,w,h,color):
 var texbtn=tex("crests/"+key)
 var width=float(texbtn.get_width())
 var height=float(texbtn.get_height())
 var size=crest_layout(key,w,h)[0]
 var scale_bar=size/height
 var middle=.55 if key in LONG_BANNERS else .61
 if key in ORIGINAL_BANNERS:middle=.562
 var parts=[0.0,.464,middle-.075,middle+.075,.772,1.0]
 if key in LONG_BANNERS or key in ORIGINAL_BANNERS:parts[1]=.379
 var grow=(w-width*scale_bar)*.5
 var extra=[0.0,0.0,grow,grow,2*grow,2*grow]
 var dest=[]
 for j in 6:dest.append(round(x-w*.5+parts[j]*width*scale_bar+extra[j]))
 var top=round(y-size*.5)
 for j in 5:
  var src=Rect2(round(parts[j]*width),0,round(parts[j+1]*width)-round(parts[j]*width),height)
  draw_texture_rect_region(texbtn,Rect2(dest[j],top,dest[j+1]-dest[j],round(size)),src,color)
func crest_button(key,label,x,y,w,h,action,selected_state=false,requested_size=0):
 var rect=Rect2(x-w*.5,y-h*.5,w,h)
 var hover=rect.has_point(get_local_mouse_position())
 var color=Color.WHITE
 if key=="auto" and not selected_state:color=Color(.67,.64,.74)
 elif key in ["practice","monster","tower"] and not selected_state:color=Color(.78,.76,.85)
 if hover:color*=Color(1.25,1.25,1.25,1)
 if selected_state:color*=Color(1.17,1.13,1.05,1.0)
 crest_rail(key,x,y,w,h,color)
 var box=crest_layout(key,w,h)
 var space=w-box[1]-box[2]-10
 var size=requested_size if requested_size>0 else mini(25,roundi(h*.355))
 var reg=key in ["auto","pause","dodge","unlock","details","collection","delve","guild","sell_item","salvage_item","recruit"]
 var face=sans if reg else serif
 var fs=mini(size,roundi(box[0]*.385))
 while fs>12 and face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>space:fs-=1
 var center=x+(box[1]-box[2])*.5
 var adjust={"save_game":.025,"load_game":.036,"settings":.024,"credits":.019,"campaign":.042,"recruit":-.028,"bag_open":.112,"bag_back":.052,"home_upgrade":.038,"chest_upgrade":.039,"get_item":.026}.get(key,0.0)
 txt(label,center,y+box[0]*adjust,fs,GOLD if selected_state or hover else LIGHT,0,not reg)
 if selected_state and key in ["practice","monster","tower","journey","start_game","loadslot"]:
  draw_colored_polygon(PackedVector2Array([Vector2(x-8,y+h*.5),Vector2(x+8,y+h*.5),Vector2(x,y+h*.5+7)]),GOLD)
 mark(rect,action)

# Item rows are [hero, slot, grade, exact rank]. Legacy drops omit rank.
# Only protected copies have a fifth value (1). While worn, that copy's
# lock lives on its hero's fitted slot and moves back with the gear on swap.
const HOME_PRICES=[0,4500,14000]
const CHEST_PRICES=[0,2500,8000]
const LOOT_GOLD=[110,230,460,870,1700]
const LOOT_CORES=[1,1,2,4,8]
const LOOT_GRADE=["Common","Uncommon","Rare","Epic","Legendary"]

# Originals used one rank for the whole armour set. A -1 override follows
# that rank until its first individual swap, so existing saves keep full HP.
const SLOT_RANK=[0,1,1,1,2]
const RANK_FIELDS=["weapon","armor","talent"]
func gear_tier(rank:int) -> int:
 return clampi(int(rank/3.0),0,4)

func item_rank(id:int,slot:int) -> int:
 if slot==1 and save_data.helm[id]>=0:return save_data.helm[id]
 if slot==3 and save_data.boots[id]>=0:return save_data.boots[id]
 return save_data[RANK_FIELDS[SLOT_RANK[slot]]][id]

func equipped_grade(id,slot):
 return gear_tier(item_rank(id,slot))

# Compare just the hero's helm, body armor and boots. Previewing a swap or
# a smith upgrade uses the same calculation as a hit, without editing gear.
func armor_set_info(id:int,replace_slot:int=-1,replacement_rank:int=0,smith:bool=false):
 var counts=[0,0,0,0,0]
 var best=0
 for slot in [1,2,3]:
  var rank=replacement_rank if slot==replace_slot else item_rank(id,slot)
  var grade=gear_tier(rank+int(smith))
  if grade==0:continue
  counts[grade]+=1
  if counts[grade]>counts[best]:best=grade
 var n=counts[best]
 return {"grade":best,"pieces":n,"reduction":maxi(0,n-1)*2}

func equipment_reduction(id:int) -> int:
 if id<0 or id>=NAMES.size():return 0
 return armor_set_info(id).reduction

func spare_rank(item):
 # Three-field items from older journeys have no extra refinements.
 return int(item[3]) if item.size()>3 else int(item[2])*3

func spare_locked(item) -> bool:
 return item is Array and item.size()>=5 and item[4]==1

func fitted_locked(id:int,slot:int) -> bool:
 if id<0 or id>=NAMES.size() or slot<0 or slot>=5:return false
 return (save_data.gear_locks[id] & (1<<slot))!=0

func set_fitted_lock(id:int,slot:int,enabled:bool):
 if enabled:save_data.gear_locks[id]|=1<<slot
 else:save_data.gear_locks[id]&=~(1<<slot)

func toggle_fitted_lock(id:int,slot:int) -> bool:
 if id not in save_data.owned or id<0 or id>=NAMES.size() or slot<0 or slot>=5:return false
 var enable=not fitted_locked(id,slot)
 set_fitted_lock(id,slot,enable)
 finish_gear_lock(enable)
 return true

func toggle_spare_lock(from_vault:bool,index:int) -> bool:
 var src=save_data.vault if from_vault else save_data.backpack
 if index<0 or index>=src.size():return false
 var item=src[index]
 if not item is Array or item.size() not in [3,4,5]:return false
 var enable=not spare_locked(item)
 # A new row keeps two identical drops independent, even with a shared array.
 var copy=[item[0],item[1],item[2],spare_rank(item)]
 if enable:copy.append(1)
 src[index]=copy
 finish_gear_lock(enable)
 return true

func finish_gear_lock(enabled:bool):
 notify("Item locked against sale, salvage and upgrades." if enabled else "Item unlocked.")
 persist()
 snd("equip")

func forge_locked(id:int,kind:int) -> bool:
 for slot in 5:
  if SLOT_RANK[slot]==kind and item_rank(id,slot)<15 and fitted_locked(id,slot):return true
 return false

func armor_sum(id,upgrade=0):
 var total=0
 for slot in [1,2,3]:total+=mini(15,item_rank(id,slot)+upgrade)
 return total

func armor_floor(id):
 return mini(item_rank(id,1),mini(item_rank(id,2),item_rank(id,3)))

func upgrade_fitted(id,k):
 if forge_locked(id,k):return
 var fields=[RANK_FIELDS[k]]
 if k==1:fields=["armor","helm","boots"]
 for key in fields:
  if save_data[key][id]>=0:save_data[key][id]=mini(15,save_data[key][id]+1)

func equip_loot(from_vault:bool,index:int) -> bool:
 var src=save_data.vault if from_vault else save_data.backpack
 if index<0 or index>=src.size():return false
 var item=src[index]
 if not item is Array or item.size() not in [3,4,5]:return false
 if item.size()==5 and not spare_locked(item):return false
 var id=int(item[0])
 var slot=int(item[1])
 var rank=spare_rank(item)
 if id not in save_data.owned or id<0 or id>=NAMES.size() or slot<0 or slot>4:
  holdings_warning("Recruit this guildmate to use their gear.")
  return false
 if rank<0 or rank>15 or gear_tier(rank)!=int(item[2]):return false
 if from_vault and save_data.backpack.size()>=bag_capacity():
  holdings_warning("Backpack full! Make room for the old equipment first.")
  return false
 var old=item_rank(id,slot)
 var returned=[id,slot,gear_tier(old),old]
 if fitted_locked(id,slot):returned.append(1)
 set_fitted_lock(id,slot,spare_locked(item))
 # Replace in place, so a full backpack can still be used to swap.
 if from_vault:
  src.remove_at(index)
  save_data.backpack.append(returned)
 else:src[index]=returned
 if slot==2:
  save_data.helm[id]=item_rank(id,1)
  save_data.boots[id]=item_rank(id,3)
 var field=["weapon","helm","armor","boots","talent"][slot]
 save_data[field][id]=rank
 persist()
 snd("equip")
 notify(NAMES[id]+" equipped "+LOOT_GRADE[gear_tier(rank)]+" +"+str(rank)+". Previous item returned to your backpack.")
 return true

func init_holdings():
 var locks=save_data.get("gear_locks",[])
 if not locks is Array:locks=[]
 save_data.gear_locks=[]
 for id in NAMES.size():
  save_data.gear_locks.append(int(locks[id]) & 31 if id<locks.size() else 0)
 for field in ["helm","boots"]:
  if not save_data.has(field):save_data[field]=[-1,-1,-1,-1,-1,-1,-1,-1]
  for id in NAMES.size():save_data[field][id]=clampi(int(save_data[field][id]),-1,15)
 for prop_name in ["home_rank","chest_rank"]:
  save_data[prop_name]=clampi(int(save_data.get(prop_name,1)),1,3)
 for prop_name in ["backpack","vault"]:
  if not save_data.has(prop_name):save_data[prop_name]=[]
  for item in save_data[prop_name]:
   for j in item.size():item[j]=int(item[j])

func bag_capacity():
 return 4+4*save_data.home_rank

func vault_capacity():
 return 6+6*save_data.chest_rank

func holdings_warning(message):
 notify(message)
 until=age+4.2
 return message

func award_loot(battle_mode,rank,gold_gain,xp_gain,core_gain):
 if battle_mode==4 or (gold_gain<=0 and xp_gain<=0 and core_gain<=0):return ""
 if save_data.backpack.size()>=bag_capacity():
  return holdings_warning("Backpack full! No loot taken. Store items at home.")
 var id=save_data.party.pick_random()
 var slot=randi_range(0,4)
 var intensity=clampi(rank,1,10)
 if battle_mode==5:intensity=ceili(rank/10.0)
 if battle_mode==6:intensity=mini(10,ceili(rank/5.0))
 var quality=clampi(floori((randi_range(0,62)+intensity*7)/28.0),0,4)
 var rank_found=quality*3
 if battle_mode in [1,2,3] and quality==0:rank_found=1 if rank<6 else 2
 save_data.backpack.append([id,slot,quality,rank_found])
 var name_text=["Weapon","Helm","Armor","Boots","Accessory"][slot]
 if has_method("loadout_name"):name_text=call("loadout_name",id,slot)
 var count=save_data.backpack.size()
 var full=count==bag_capacity()
 if full:holdings_warning("Backpack full! Store, sell or salvage spare gear.")
 return "%s %s   •   %s" % [LOOT_GRADE[quality],name_text,"Bag full" if full else "Bag %d/%d" % [count,bag_capacity()]]

func holdings_upgrade(home):
 var key="home_rank" if home else "chest_rank"
 var current=save_data[key]
 if current>=3:return false
 var cost=(HOME_PRICES if home else CHEST_PRICES)[current]
 if save_data.gold<cost:
  holdings_warning("You need %d more gold." % (cost-save_data.gold))
  return false
 save_data.gold-=cost
 save_data[key]+=1
 persist()
 snd("level_up")
 notify("House improved. Four extra backpack slots!" if home else "Chest expanded. Six extra storage slots!")
 return true

func holdings_transfer(from_vault,index):
 var src=save_data.vault if from_vault else save_data.backpack
 var dest=save_data.backpack if from_vault else save_data.vault
 if index<0 or index>=src.size():return false
 if dest.size()>=(bag_capacity() if from_vault else vault_capacity()):
  holdings_warning("Backpack full! Store or sell an item first." if from_vault else "Storage full! Retrieve an item or upgrade the chest.")
  return false
 dest.append(src.pop_at(index))
 persist()
 snd("equip")
 return true

func holdings_trade(from_vault,index,salvage):
 var src=save_data.vault if from_vault else save_data.backpack
 if index<0 or index>=src.size():return false
 var item=src[index]
 if spare_locked(item):
  holdings_warning("Unlock this item before selling or salvaging it.")
  return false
 var grade=item[2]
 var value=(LOOT_CORES if salvage else LOOT_GOLD)[grade]
 var currency="cores" if salvage else "gold"
 save_data[currency]+=value
 src.remove_at(index)
 persist()
 snd("coin")
 notify("Received %d %s." % [value,"core" if salvage and value==1 else currency])
 return true

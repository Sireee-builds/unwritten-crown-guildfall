extends "res://prologue.gd"

const SCENES=["Road to Aurelis","Moonlit Crossing","Lantern Reel","River Fair"]
var slot_view=1
var at_title=0.0
var title_index=0
var journey_previews={}
var manual_preview={}

func shade(alpha=.76):
 draw_rect(Rect2(0,0,1600,900),Color(0.035,0.021,0.066,alpha))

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

func music_key(k):
 if k==KEY_ESCAPE:enter(music_origin)
 elif k in [KEY_UP,KEY_DOWN]:choose_music(posmod(music_choice+(1 if k==KEY_DOWN else -1),4))
 elif k>=KEY_1 and k<=KEY_4:choose_music(k-KEY_1)
 elif k in [KEY_LEFT,KEY_RIGHT]:set_music_volume(music_volume+(1 if k==KEY_RIGHT else -1))
 elif k==KEY_M:execute(["mute"])


func title_actions():
 var opts=[]
 if save_data.begun:opts.append(["Continue",["launch",false],"journey",360,414])
 opts.append(["New Game",["new_game"],"start_game",360,508])
 opts.append(["Load Game",["saves"],"load_game",360,602])
 opts.append(["Save Game",["save_game"],"save_game",360,696])
 opts.append(["Music",["music_menu"],"kit_music",123,818])
 opts.append(["Settings",["settings"],"settings",361,818])
 opts.append(["Credits",["credits"],"credits",599,818])
 return opts

func scene_texture(i):
 return getres("art/themes/"+MUSIC_FILES[i]+".jpg")

func title_landscape():
 draw_texture_rect(scene_texture(music_choice),Rect2(0,0,1600,900),false)
 if screen!="title":return
 var points=PackedVector2Array([Vector2.ZERO,Vector2(875,0),Vector2(875,900),Vector2(0,900)])
 draw_polygon(points,PackedColorArray([Color("060417cd"),Color("07041600"),Color("07041600"),Color("080512df")]))
 fade_rect(Rect2(0,634,1600,266),"07041000","070410ea")
 for j in 42:
  var p=Vector2(fposmod(j*311+age*(6+j%7)+18*sin(age+j),1670)-35,fposmod(j*137-age*(10+j%8),970)-35)
  var light=.34+.3*sin(j+age*1.8)
  aura(p,11,11,Color(1,.56,.18,.24*light))
  draw_circle(p,1+j%3*.55,Color(1,.91,.61,light))

func melody_bars(x,y):
 for j in 7:
  var amp=5.0
  if music_unlocked and not muted and music_volume>0:
   amp+=absf(sin(age*4.0+j*.68))*18+absf(cos(age*2.7+j*2.0))*6
  draw_rect(Rect2(x+j*7,y-amp*.5,4,amp),GOLD)

func title_screen():
 title_landscape()
 var drop=12*pow(1.0-minf(1,at_title/1.2),2)
 var width=482 if save_data.begun else 562
 var y=167 if save_data.begun else 208
 image_at("brand/logo",360,y+drop+sin(age*1.25)*1.8,width,width*2.0/3.0)
 if save_data.begun:
  var id=save_data.party[0]
  outlined("Journey %d   •   %s   Lv. %d"%[journey,NAMES[id],level(id)],360,343,20)
 else:
  for side in [-1,1]:gilded_line(360+side*103,427,side,95)
  outlined("Unwritten Crown",360,427,18,GOLD)
 var opts=title_actions()
 for j in opts.size():
  var row=opts[j]
  var small=row[4]==818
  crest_button(row[2],row[0],row[3],row[4],222 if small else 399,63 if small else 81,row[1],j==title_index,21 if small else 28)
 if developer_tools:btn("QA save",1453,837,215,["launch",true],false,50,19)
 else:
  var state="Muted" if muted or music_volume==0 else MUSIC_NAMES[music_choice]
  txt(state,1546,793,18,GOLD,1)
  var scene_title=SCENES[music_choice]
  var width_px=serif.get_string_size(scene_title,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x
  melody_bars(1481-width_px,834)
  txt(scene_title,1548,834,29,LIGHT,1,true)
 if at_title<.5:shade(.7*(1-at_title*2.0))

func menu_header(label,subtitle,back_action=["title"]):
 title_landscape()
 shade(.68)
 fade_rect(Rect2(0,0,1600,272),"060413cc","06041300")
 btn("Back",157,61,226,back_action)
 outlined(label,800,65,46)
 var margin=serif.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,46).x*.5+37
 for side in [-1,1]:gilded_line(800+margin*side,65,side,138)
 txt(subtitle,800,122,20,SUB)

func volume_row(name,action,value,x,y,step):
 txt(name,x-246,y,23,LIGHT,-1)
 for j in 11:
  var at=x+j*step
  var area=Rect2(at-step*.5+1,y-32,step-2,64)
  var over=area.has_point(get_local_mouse_position())
  if j==0:txt("Off",at,y,17,GOLD if value==0 or over else SUB)
  else:
   var height=19+j*2.1
   bevel(Rect2(at-step*.35,y-height*.5,step*.7,height),4,GOLD if j<=value else Color("241b2b"),LIGHT if over else EDGE,1)
  mark(area,[action,j])
 txt(str(value*10)+"%",x+10*step+117,y,22,GOLD,1)

func music_screen():
 menu_header("Music Themes","Choose the music for your journey and the artwork on the title screen.",["music_back"])
 for i in 4:
  var y=217+127*i
  var area=Rect2(94,y-56,642,112)
  var selected_track=music_choice==i
  guild_box(area,selected_track or area.has_point(get_local_mouse_position()),selected_track)
  var art_box=Rect2(108,y-46,164,92)
  draw_texture_rect(scene_texture(i),art_box,false)
  draw_rect(art_box,EDGE,false,1.4)
  guild_diamond(Vector2(275,y),19,DARK,GOLD if selected_track else EDGE)
  txt(i+1,275,y,16,GOLD)
  txt(MUSIC_NAMES[i],318,y-19,19,GOLD if selected_track else SUB,-1)
  txt(SCENES[i],318,y+16,26,LIGHT,-1,true)
  var duration=ceili(getres("art/audio/music/"+MUSIC_FILES[i]+".ogg").get_length())
  txt("%d:%02d"%[int(duration/60),duration%60],701,y,19,SUB,1)
  mark(area,["choose_music",i])
 guild_box(Rect2(774,161,732,493),true)
 draw_texture_rect(scene_texture(music_choice),Rect2(786,173,708,398),false)
 draw_rect(Rect2(786,173,708,398),EDGE,false,1.3)
 melody_bars(806,612)
 txt(SCENES[music_choice],877,612,27,GOLD,-1,true)
 txt("Playing" if music_unlocked and not muted and music_volume>0 else "Selected",1470,612,19,SUB,1)
 guild_box(Rect2(94,699,1412,118))
 volume_row("Music volume","music_level",music_volume,399,758,53)
 btn("Unmute all" if muted else "Mute all",1311,758,277,["mute"],false,58,21)
 txt("All sound is muted." if muted else "1–4 to select    •    Left and right arrows for volume    •    Esc to return",800,858,18,GOLD if muted else SUB)

func settings_screen():
 menu_header("Settings","Audio preferences apply to every Journey on this device.")
 guild_box(Rect2(260,196,1080,437))
 for i in 3:
  var y=289+i*125
  volume_row(["Music","Sound effects","Voices"][i],["music_level","volume_fx","volume_voice"][i],[music_volume,fx_volume,voice_volume][i],610,y,55)
  if i<2:draw_line(Vector2(329,y+62),Vector2(1271,y+62),Color("a5865b75"),1.5)
 crest_button("sound","Unmute all" if muted else "Mute all",521,698,340,74,["mute"])
 crest_button("kit_music","Music Themes",1080,698,366,74,["music_menu"])
 txt("All sound is muted." if muted else "Changes are saved automatically.",800,807,21,GOLD if muted else SUB)

func credits_screen():
 menu_header("Credits","Unwritten Crown  •  Guildfall")
 guild_box(Rect2(308,174,984,634))
 image_at("brand/icon",800,274,136)
 for i in 4:
  var topic=["Game design and direction","Characters, environments and audio","Development and additional illustrations","Engine and typefaces"][i]
  var credit=["Sireee-builds","Unwritten Crown asset library","OpenAI Codex and image generation","Godot 4.7.2   •   Cinzel   •   Inter"][i]
  txt(topic,800,379+108*i,18,SUB)
  txt(credit,800,419+108*i,27,GOLD,0,true)
  if i<3:
   for side in [-1,1]:gilded_line(800+side*11,453+108*i,side,152)


# Only read profiles when selecting a row. Browsing never switches the live party.
func read_journey(path):
 if not FileAccess.file_exists(path):return {}
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary or not data.get("begun",true):return {}
 var group=data.get("party",[])
 if not group is Array or group.is_empty() or group.size()>4:return {}
 for hero in group:
  if not (hero is float or hero is int) or int(hero)<0 or int(hero)>=NAMES.size():return {}
 return data

func write_checkpoint(path,data):
 var temp=path+".tmp"
 var f=FileAccess.open(temp,FileAccess.WRITE)
 if f==null:return false
 var content=JSON.stringify(data)
 f.store_string(content)
 f.close()
 if FileAccess.get_file_as_string(temp)!=content:return false
 return DirAccess.rename_absolute(temp,path)==OK

func save_checkpoint():
 if qa:
  notify("Switch to a Journey to save your progress.")
  return
 if not save_data.begun:
  notify("Start a new game before saving.")
  return
 reset_day()
 if write_checkpoint(snapshot_path(journey),save_data):
  notify("Journey %d saved. Find your checkpoint in Load Game."%journey)
 else:notify("Unable to save this checkpoint.")

func view_journey(n):
 slot_view=wrapi(n,1,journey_count+1)
 journey_previews.clear()
 var first=clampi(slot_view-1,1,maxi(1,journey_count-2))
 for j in range(first,mini(first+3,journey_count+1)):
  journey_previews[j]=read_journey(journey_path(j))
 manual_preview=read_journey(snapshot_path(slot_view))

func load_journey(manual):
 var n=slot_view
 if manual:
  var copy=read_journey(snapshot_path(n))
  if copy.is_empty():
   notify("The checkpoint is unavailable.")
   return
  # A restored checkpoint gets its own autosave. Keep both original files.
  n=journey_count+1
  while FileAccess.file_exists(journey_path(n)):n+=1
  if not write_checkpoint(journey_path(n),copy):
   notify("Could not create a new Journey.")
   return
 elif read_journey(journey_path(n)).is_empty():
  notify("This autosave is unavailable.")
  return
 choose_journey(n)
 enter("village")
 if manual:notify("Checkpoint restored in Journey %d."%n)

func save_details(data,manual,y):
 guild_box(Rect2(743,y-119,747,272),not manual)
 txt("Manual save" if manual else "Autosave",1118,y-79,29,GOLD,0,true)
 if data.is_empty():
  txt("No manual save yet" if manual else "No autosave available",1118,y+4,25,LIGHT)
  if manual:txt("Use Save Game on the title screen or in the Field Guide.",1118,y+60,18,SUB)
  return
 for i in data.party.size():
  framed_face(int(data.party[i]),916+76*(i-(data.party.size()-1)*.5),y-9,68)
 txt("%d gold   •   %d cores"%[data.get("gold",0),data.get("cores",0)],1291,y-23,20,LIGHT)
 txt("Chapters cleared   %d / 8"%data.get("campaign",0),1291,y+10,18,SUB)
 if manual:crest_button("loadslot","Restore copy",1118,y+88,351,67,["restore_save"])
 else:crest_button("journey","Continue",1118,y+88,351,67,["load_slot"])

func save_list():
 menu_header("Load Game","Restoring a manual save creates a new Journey and keeps your original progress.")
 if journey_count==1 and journey_previews[1].is_empty() and manual_preview.is_empty():
  guild_box(Rect2(360,216,880,486))
  image_at("brand/icon",800,325,142)
  txt("No saved journeys yet",800,456,32,GOLD,0,true)
  txt("Your first autosave appears when you begin a new game.",800,518,21,SUB)
  crest_button("start_game","New Game",800,614,354,74,["new_game"])
  return
 guild_box(Rect2(110,195,593,580))
 txt("Journey %d of %d"%[slot_view,journey_count],406,250,30,GOLD,0,true)
 var row=0
 for n in journey_previews:
  var data=journey_previews[n]
  var y=355+121*row
  var area=Rect2(136,y-50,541,100)
  guild_box(area,slot_view==n or area.has_point(get_local_mouse_position()),slot_view==n)
  if not data.is_empty():
   var lead_id=int(data.party[0])
   framed_face(lead_id,195,y,72)
   txt("Journey %d"%n,255,y-16,24,LIGHT,-1,true)
   txt("%s   •   Tower floor %d"%[NAMES[lead_id],data.get("tower",1)],255,y+17,18,SUB,-1)
  else:txt("Journey %d"%n,255,y,22,LIGHT,-1,true)
  if n==journey:txt("Current",645,y-16,18,GOLD,1)
  mark(area,["pick_slot",n])
  row+=1
 if journey_count==1 and not journey_previews[1].is_empty():
  var progress=clampi(int(journey_previews[1].get("campaign",0)),0,CHAPTERS.size())
  var chapter=CHAPTERS[mini(progress,CHAPTERS.size()-1)]
  var cover=Rect2(136,431,541,305)
  draw_texture_rect(getres("maps/"+chapter.map+".jpg"),cover,false)
  fade_rect(Rect2(136,562,541,174),"06041300","060413f6")
  draw_rect(cover,EDGE,false,1.6)
  var next="Chapter %d   •   %s"%[progress+1,chapter.zone] if progress<CHAPTERS.size() else "Campaign complete"
  txt(next,406,655,18,GOLD)
  txt(chapter.name,406,698,28,LIGHT,0,true)
 if journey_count>1:
  btn("Previous",274,705,244,["browse",-1],false,55)
  btn("Next",539,705,244,["browse",1],false,55)
 save_details(journey_previews[slot_view],false,314)
 save_details(manual_preview,true,622)
 txt("Each Journey keeps its latest manual save and its own autosave on this device.",800,842,19,SUB)

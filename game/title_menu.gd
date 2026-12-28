extends "res://willowbrook.gd"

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


const OATH_LINE="The crown betrayed us. Our oath is to each other."
var exit_choice=0

# -1 opens Willowbrook at dusk with Road to Aurelis. Other scenes and
# their soundtrack files share the same index.
var backdrop: int = -1

func _ready() -> void:
 super._ready()
 title_index=1 if save_data.begun else 0
 if not developer_tools:rotate_title_pair()
 # Resolve the scene first, so native playback never starts the previous
 # visit's track. Web playback still waits for a click or key press.
 if not OS.has_feature("web") and DisplayServer.get_name()!="headless":music_unlock()

func rotate_title_pair() -> void:
 var visits:=ConfigFile.new()
 if visits.load(audio_path()+".scene")==OK:
  backdrop=wrapi(int(visits.get_value("title","last",-2))+1,-1,MUSIC_FILES.size())
 # A launch must preserve a zero music level. Explicit track selection
 # uses choose_music(), which can turn music back on.
 music_choice=maxi(0,backdrop)
 audio_save()
 remember_scene()

func remember_scene() -> void:
 if developer_tools or qa:return
 var visits:=ConfigFile.new()
 visits.set_value("title","last",backdrop)
 if visits.save(audio_path()+".scene")!=OK:notify("This browser could not remember the title scene.")

func choose_music(i):
 if i<0 or i>=MUSIC_FILES.size():return
 super.choose_music(i)
 backdrop=i
 remember_scene()

func music_landscape() -> void:
 # Give each illustration its own moving foreground while keeping the
 # characters in the painting clear of the menu and bright effects.
 var shift:Vector2=breeze*Vector2(-11,-6)
 draw_texture_rect(scene_texture(backdrop),Rect2(Vector2(-16,-9)+shift,Vector2(1632,918)),false)
 match backdrop:
  0:
   var birds=Vector2(fposmod(age*52+124,2050)-108,101+52*sin(age*.3))+shift
   draw_texture_rect_region(tex("codex/menu_anim/birds"),Rect2(birds,Vector2(95,95)),Rect2(int(age*5)%4*128,0,128,128),Color(.53,.4,.4,.88))
   image_at("codex/menu_anim/cloud_0",175+137*sin(age*.066),175,475,153,Color(1,.92,.86,.43))
  1:
   village_light(Vector2(1272,704)+shift,180,.54+.09*sin(age*3.1))
   for i in 29:
    var shine=Vector2(255+fposmod(i*83.3,560),488+fposmod(i*42.32,145))+shift
    shine.x+=sin(age*.72+i)*9
    draw_line(shine,shine+Vector2(4+i%11,0),Color(.77,.93,1,.28+.26*sin(age*2.3+i)),2)
  2:
   lantern_sky(shift)
  3:
   for i in 28:
    var p=Vector2(fposmod(99*i+age*(11+i%6)+18*sin(age*1.1+i),1690)-42,fposmod(i*141+age*(19+i%7*3),992)-45)+shift*1.8
    draw_circle(p,2+i%3,Color("ffe8f5e8"))
    draw_circle(p+Vector2(3,-2),2,Color("ffaad3dd"))
 for i in 28:
  var p=Vector2(fposmod(831+i*219+8*sin(age*.7+i),1600),495+fposmod(i*117-age*(4+i%4),376))+shift*2
  var alpha=.43+.37*sin(age*1.65+i)
  aura(p,13,13,Color(1,.65,.13,.53*alpha))
  draw_circle(p,1+i%2,Color(1,.97,.65,alpha))
 aura(Vector2(800,423),653,785,Color(.045,.016,.086,.91))
 fade_rect(Rect2(0,757,1600,143),"0d061100","080611df")

func title_actions():
 return [
  ["New Game",["new_game"],800,425],
  ["Continue",["launch",false] if save_data.begun else ["no_journey"],800,509],
  ["Load Game",["saves"],800,593],
  ["Settings",["settings"],500,678],
  ["Credits",["credits"],700,678],
  ["Save Game",["save_game"],900,678],
  ["Exit",["exit_prompt"],1100,678],
  ["Music",["music_menu"],158,855]
 ]

func title_key(k):
 var opts=title_actions()
 if k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
  var step=-1 if k in [KEY_UP,KEY_LEFT] else 1
  title_index=posmod(title_index+step,opts.size())
  if title_index==1 and not save_data.begun:title_index+=step
 elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:execute(opts[title_index][1])
 elif k==KEY_ESCAPE:execute(["exit_prompt"])

func menu_pointer(p):
 for item in buttons:
  if not item[0].has_point(p):continue
  var act=item[1]
  if screen=="title":
   var options=title_actions()
   for i in options.size():
    if options[i][1]==act and act[0]!="no_journey":title_index=i
  elif screen=="exit_prompt":exit_choice=int(act[0]=="exit_game")
  return

func scene_texture(i):
 return getres("art/themes/"+MUSIC_FILES[i]+".jpg")

func title_landscape():
 if screen in ["title","credits","exit_prompt","starter"]:
  if backdrop==-1:willowbrook()
  else:music_landscape()
 else:draw_texture_rect(scene_texture(music_choice),Rect2(0,0,1600,900),false)

# Preserve the two gold tree emblems at native aspect on either button width.
func tree_button(label,x,y,w,h,action,chosen=false,enabled=true):
 var r=Rect2(x-w*.5,y-h*.5,w,h)
 var texture=tex("ui/kit/button_tree_main" if chosen and label!="Back" else "ui/kit/button_tree")
 var tint=Color(1.24,1.19,1.09) if chosen else Color(1.09,1.06,1.05)
 if not enabled:tint=Color(.63,.6,.65)
 if chosen:
  var alpha=.4+.09*sin(age*3.7)
  aura(Vector2(x,y),w*.74,h*1.06,Color(1,.6,.14,alpha))
  for side in [-1,1]:aura(Vector2(x+side*(w-h)*.5,y),h*.94,h*.94,Color(1,.61,.13,alpha))
 var tw=texture.get_width()
 var th=texture.get_height()
 var edge=round(h*1.04)
 var cuts=[0,137,tw-137,tw]
 var spans=[0,edge,w-edge,w]
 for j in 3:
  var dst=Rect2(r.position.x+spans[j],r.position.y,spans[j+1]-spans[j],h)
  draw_texture_rect_region(texture,dst,Rect2(cuts[j],0,cuts[j+1]-cuts[j],th),tint)
 var fs=29 if w>=350 else 20
 while fs>14 and serif.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w-h*1.56:fs-=1
 outlined(label,x,y-1,fs,Color("fff4d7") if enabled else Color("b6aeb0"))
 mark(r,action)

func title_screen():
 title_landscape()
 var drop=13*pow(1.0-minf(1,at_title/.84),2)
 image_at("brand/logo",800,176+drop+1.6*sin(age*1.38),496,331)
 if backdrop>=0:aura(Vector2(800,355),436,65,Color(.05,.02,.08,.8))
 txt(OATH_LINE,800,355,22,LIGHT)
 var opts=title_actions()
 for j in 7:
  var item=opts[j]
  tree_button(item[0],item[2],item[3],440 if j<3 else 188,76 if j<3 else 53,item[1],j==title_index,item[1][0]!="no_journey")
 if save_data.begun and age>=until:
  var id=save_data.party[0]
  outlined("Journey %d   •   %s   Lv. %d"%[journey,NAMES[id],level(id)],800,750,19)
 var color=GOLD if title_index==7 else LIGHT
 melody_bars(38,855)
 txt("Music   •   "+SCENES[music_choice]+("   (muted)" if muted or music_volume==0 else ""),100,854,18,color,-1)
 mark(Rect2(22,825,435,60),["music_menu"])
 if developer_tools:btn("QA save",1453,837,215,["launch",true],false,50,19)
 else:txt("Arrow keys to choose   •   Enter to confirm",1560,855,17,SUB,1)
 if at_title<.5:shade(.7*(1-at_title*2.0))

func exit_screen():
 if screen=="rest":
  draw_rect(Rect2(0,0,1600,900),Color("18191e"))
  image_at("brand/logo",800,309,488,325)
  txt("Guildfall has stopped. You can close this tab.",800,511,22,SUB)
  tree_button("Reopen Guildfall",800,610,438,72,["title"],true)
  return
 title_landscape()
 shade(.75)
 outlined("Exit Guildfall?",800,362,48,GOLD)
 txt("Your Journeys will stay on this device.",800,433,22)
 tree_button("Cancel",670,535,236,60,["title"],exit_choice==0)
 tree_button("Exit",930,535,236,60,["exit_game"],exit_choice==1)

func melody_bars(x,y):
 for j in 7:
  var amp=5.0
  if music_unlocked and not muted and music_volume>0:
   amp+=absf(sin(age*4.0+j*.68))*18+absf(cos(age*2.7+j*2.0))*6
  draw_rect(Rect2(x+j*7,y-amp*.5,4,amp),GOLD)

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
 menu_header("Music Themes","The title scene and music change together on each visit. Pick a track to switch both.",["music_back"])
 tree_button("Village scene",1396,61,286,60,["village_scene"],backdrop==-1)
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

const ROLL=[
 ["Game design","Sireee-builds"],
 ["Programming","Sireee-builds","with OpenAI Codex"],
 ["World, interface and portraits","Unwritten Crown art library","OpenAI Codex and image generation"],
 ["Heroes and monsters","Original sprites and animation","PixelLab"],
 ["Music and voices","Unwritten Crown soundtrack and cast","VARCO Sound, NC AI"],
 ["Sound effects","VARCO Sound","and original game effects"],
 ["Engine","Godot Engine 4.7.2","MIT License   •   godotengine.org"],
 ["Lettering","Cinzel by Natanael Gama","Inter by Rasmus Andersson","SIL Open Font License 1.1"],
 ["Development guides","awesome-gamedev-agent-skills","Godot skills by alexmeckes","and Randroids-Dojo"]
]

func credit_rule(y):
 for side in [-1,1]:
  var inside=800+side*13
  var outside=800+side*721
  var points=PackedVector2Array([Vector2(inside,y-1),Vector2(inside,y+1),Vector2(outside,y+.5),Vector2(outside,y-.5)])
  draw_polygon(points,PackedColorArray([Color("dab778da"),Color("dab778da"),Color("dab77819"),Color("dab77819")]))
 jewel(800,y,6,Color("e6c17e"))

func credits_screen():
 title_landscape()
 shade(.72)
 outlined("Guildfall",800,144,57,GOLD)
 txt(OATH_LINE,800,209,20,SUB)
 credit_rule(243)
 for i in ROLL.size():
  var x=800+(i%3-1)*477
  var y=280+int(i/3)*134
  txt(ROLL[i][0],x,y,23,Color("edca88"),0,true)
  for j in range(1,ROLL[i].size()):txt(ROLL[i][j],x,y+32+(j-1)*27,20,LIGHT)
 credit_rule(666)
 txt("Thank you for playing.",800,705,27,SUB,0,true)
 tree_button("Back",800,762,231,57,["title"],true)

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

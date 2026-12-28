extends "res://title_menu.gd"

const STARTER_STYLE=[
 "Leap into reach and sweep the enemy line.",
 "Stun a crowd and rally your allies.",
 "Pin targets from afar with volleys of arrows.",
 "Freeze enemies, then set the ground ablaze.",
 "Draw attacks away from your allies.",
 "Chain lightning across groups of enemies.",
 "Slip behind a target and poison your blades.",
 "Restore health and revive fallen allies."
]
var starter_pick: int = 0

var name_input: LineEdit
const NAME_AREA=Rect2(301,780,449,57)

func prepare_player_name():
 if not is_instance_valid(name_input):
  name_input=LineEdit.new()
  name_input.name="PlayerName"
  name_input.max_length=PLAYER_NAME_LIMIT
  name_input.alignment=HORIZONTAL_ALIGNMENT_CENTER
  name_input.clear_button_enabled=true
  name_input.caret_blink=true
  name_input.add_theme_font_override("font",sans)
  name_input.add_theme_font_size_override("font_size",23)
  name_input.add_theme_color_override("font_color",LIGHT)
  name_input.add_theme_color_override("font_placeholder_color",Color("ac9c91"))
  name_input.add_theme_color_override("caret_color",GOLD)
  name_input.add_theme_color_override("selection_color",Color("8c3744"))
  for state in ["normal","focus"]:name_input.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  add_child(name_input)
  name_input.position=NAME_AREA.position
  name_input.size=NAME_AREA.size
 name_input.clear()
 name_input.placeholder_text=NAMES[starter_pick]
 name_input.show()

func close_player_name():
 if is_instance_valid(name_input):
  name_input.release_focus()
  name_input.hide()

func starter_input(e):
 if not is_instance_valid(name_input) or not name_input.visible:return false
 if e is InputEventMouseButton and e.pressed:
  if NAME_AREA.has_point(e.position):return true
  name_input.release_focus()
 if not e is InputEventKey or not e.pressed:return false
 if e.keycode==KEY_TAB or (name_input.has_focus() and e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]):
  if not e.echo:
   if name_input.has_focus():name_input.release_focus()
   else:name_input.grab_focus()
  get_viewport().set_input_as_handled()
  return true
 # Leave navigation, numbers and spaces to the editor while it has focus.
 return name_input.has_focus()

func draw_player_name():
 if not is_instance_valid(name_input):return
 var active=name_input.has_focus()
 var border=GOLD if active or NAME_AREA.has_point(get_local_mouse_position()) else EDGE
 txt("Your name",187,808,23,GOLD,0,true)
 bevel(NAME_AREA.grow(6),10,Color("100c18"),border,2)
 bevel(NAME_AREA.grow(1),7,Color.TRANSPARENT,Color(border,.42),1)
 for x in [NAME_AREA.position.x-6,NAME_AREA.end.x+6]:jewel(x,808,6,border)
 txt("%d / %d"%[name_input.text.length(),PLAYER_NAME_LIMIT],831,808,17,SUB)
 var hint="Enter to finish typing. Leave blank to use "+NAMES[starter_pick]+"." if active else "1–8 to choose a hero     •     Tab to edit your name     •     Enter to begin"
 txt(hint,493,866,18,SUB)

func preview_starter(id: int) -> void:
 if screen!="starter" or id<0 or id>=NAMES.size():return
 starter_pick=id
 if is_instance_valid(name_input):name_input.placeholder_text=NAMES[id]
 say(id,"start_1",true)

func starter_key(key: Key) -> void:
 match key:
  KEY_ESCAPE:execute(["title"])
  KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:execute(["begin_journey"])
  KEY_LEFT,KEY_RIGHT:preview_starter(posmod(starter_pick+(1 if key==KEY_RIGHT else -1),8))
  KEY_UP,KEY_DOWN:preview_starter((starter_pick+4)%8)
  _:
   if key>=KEY_1 and key<=KEY_8:preview_starter(key-KEY_1)

func starter_screen() -> void:
 title_landscape()
 shade(.72)
 fade_rect(Rect2(0,0,1600,248),"0d0814ba","0d081400")
 tree_button("Back",149,70,200,53,["title"])
 outlined("Choose Your Hero",800,65,45,GOLD)
 for side in [-1,1]:gilded_line(800+side*280,64,side,134)
 txt("One guildmate will confront the crown. Recruit the others with gold in Willowbrook.",800,125,21,LIGHT)
 for i in NAMES.size():
  var x:=165+i%4*218
  var y:=287+int(i/4)*303
  var slot:=Rect2(x-99,y-99,198,260)
  var chosen:bool=i==starter_pick
  var lit:bool=chosen or slot.has_point(get_local_mouse_position())
  framed_face(i,x,y,188 if lit else 174,lit)
  if chosen:
   jewel(x,y-99,9,GOLD,Color("74412f"),2)
   for side in [-1,1]:gilded_line(x+side*10,y-99,side,73)
  txt(NAMES[i],x,y+113,25,GOLD if chosen else LIGHT,0,true)
  txt(ROLE[i],x,y+144,17,SUB)
  mark(slot,["preview_starter",i])
 draw_player_name()
 var id:int=starter_pick
 guild_box(Rect2(956,175,587,681),true)
 outlined(NAMES[id],1250,229,37,GOLD)
 txt(ROLE[id],1250,274,21,LIGHT)
 var feet:=Vector2(1250,492)
 oval(feet,97,24,Color("080515a0"))
 ring(feet,90,Color("edb464b0"))
 hero(id,feet,Vector2.DOWN,"stand",-1,1.26)
 txt(STARTER_STYLE[id],1250,550,20,LIGHT)
 for i in 4:
  var x:=1022+(i%2)*259
  var y:=625+int(i/2)*76
  var skill_name:String=KIT[id][i]
  var code:String="spark_node" if skill_name=="chain_spark" else skill_name
  var frame=art.fx[code].at[ICON_FRAME.get(code,0)]
  var size:=Vector2(frame[2],frame[3])*51/maxf(frame[2],frame[3])
  draw_rect(Rect2(x-27,y-27,54,54),Color("0e0a15"))
  draw_texture_rect_region(tex("guild/fx/"+code),Rect2(Vector2(x,y)-size*.5,size),Rect2(frame[0],frame[1],frame[2],frame[3]),Color(1.45,1.45,1.45))
  frame_square(x,y,62,true)
  txt(skill_name.capitalize(),x+43,y,17,LIGHT if i!=3 else GOLD,-1)
 tree_button("Begin as "+NAMES[id],1250,789,405,69,["begin_journey"],true)

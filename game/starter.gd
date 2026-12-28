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

func preview_starter(id: int) -> void:
 if screen!="starter" or id<0 or id>=NAMES.size():return
 starter_pick=id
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
  if chosen:aura(Vector2(x,y),158,160,Color(1,.57,.19,.64))
  framed_face(i,x,y,188 if lit else 174,lit)
  if chosen:
   jewel(x,y-99,9,GOLD,Color("74412f"),2)
   for side in [-1,1]:gilded_line(x+side*10,y-99,side,73)
  txt(NAMES[i],x,y+113,25,GOLD if chosen else LIGHT,0,true)
  txt(ROLE[i],x,y+144,17,SUB)
  mark(slot,["preview_starter",i])
 txt("Choose with 1–8 or the arrow keys. Press Enter to begin.",492,816,18,SUB)
 var id:int=starter_pick
 guild_box(Rect2(956,175,587,681),true)
 outlined(NAMES[id],1250,229,37,GOLD)
 txt(ROLE[id],1250,274,21,LIGHT)
 var feet:=Vector2(1250,492)
 aura(feet-Vector2(0,100),165,151,Color(.69,.34,.18,.39))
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

extends SceneTree
class Trial:
 extends "res://prologue.gd"
 var spoken=[]
 var places=[]
 var portrait=""
 var skips=[]
 var ended=0
 var draws=0
 func _ready():
  muted=true
  add_child(voice_bus)
  screen="title"
 func persist():pass
 func save_path():return "user://unused/starter-intro.json"
 func say(id,line,priority=false):
  spoken.append([id,line])
 func end_intro():
  screen="village"
  save_data.erase("intro_beat")
  ended+=1
 func crest_button(key,label,x,y,w,h,action,selected_state=false,requested_size=0):
  if str(label).to_lower().contains("skip"):skips.append([label,action])
  super.crest_button(key,label,x,y,w,h,action,selected_state,requested_size)
 func tex(k):
  if k.begins_with("guild/faces/"):portrait=k
  return super.tex(k)
 func oath_guildmate(id,p,dir,action,progress,scale_factor,tint=Color.WHITE,battle=false):
  places.append([id,p,action])
  super.oath_guildmate(id,p,dir,action,progress,scale_factor,tint,battle)
 func _draw():
  if screen!="intro":return
  buttons.clear()
  places.clear()
  skips.clear()
  portrait=""
  intro_draw()
  draws+=1

var checks=0
var errors=0
var a
func verify(ok,message):
 checks+=1
 if not ok:
  errors+=1
  print("FAIL ",message)
func _initialize():
 run.call_deferred()
func show():
 var prev=a.draws
 a.queue_redraw()
 await process_frame
 await process_frame
 verify(a.draws>prev,"cue not drawn")
 var battle=a.oath_beat==3
 var controls=a.buttons.filter(func(b):return b[1][0].begins_with("skip"))
 verify(controls.size()==int(battle),"only the duel has a skip control")
 verify(a.skips==([["Skip Battle",["skip_battle"]]] if battle else []),"skip label and route")
 if a.oath_beat in [5,7]:verify(a.buttons.is_empty(),"collapse and rescue play through")
func run():
 a=Trial.new()
 root.add_child(a)
 var cases=[-2,0,1,2,3,4,5,6,7,20]
 var voices=FileAccess.get_file_as_string("res://export_presets.cfg")
 var openers=[]
 for j in cases.size():
  var starter=cases[j]
  var expect=starter if starter>=0 and starter<8 else 0
  a.save_data={"party":[expect],"owned":[expect]}
  if starter!=-2:a.save_data.starter=starter
  var input_data=JSON.stringify(a.save_data)
  a.spoken=[]
  a.begin_intro()
  verify(a.oath_starter==expect,"starter "+str(starter))
  verify(a.oath_lines.size()==10,"ten scenes")
  if starter>=0 and starter<8:
   verify(a.oath_lines[0][2] not in openers,"unique opening")
   openers.append(a.oath_lines[0][2])
  for i in 10:
   var cue=a.oath_lines[i]
   var dur=cue[0]
   verify(a.oath_beat==i,"cue order")
   if cue.size()==5:
    var w1=a.sans.get_string_size(cue[2],HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
    var w2=a.sans.get_string_size(cue[3],HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
    verify(w1<1110 and w2<970,"overflow "+str([cue,w1,w2]))
    verify(.18+(cue[2].length()+cue[3].length())/47.0+1.5<dur,"insufficient reading time")
   if i in [0,2,8]:
    verify(cue[4]==expect and cue[1]==a.NAMES[expect],"speaker")
   if i==6:verify(cue[2].begins_with(a.NAMES[expect]+","),"healer addresses starter")
   var dt=1.63 if i!=3 else 2.43
   a.intro_update(dt)
   await show()
   if i in [0,2,8]:
    verify(a.portrait=="guild/faces/"+a.rules.heroes[expect],"portrait")
   if i==3:
    verify(a.oath_party.map(func(f):return f.id)==[4,6,5,7] and dur==60.0,"duel intact")
    verify(a.rally==maxi(0,a.ORDER.find(expect)),"duel focus")
    a.duel_freeze=true
    a.intro_update(3)
    a.intro_advance()
    verify(a.oath_time==dt and a.oath_beat==3,"duel cannot advance while paused")
    a.duel_freeze=false
   elif i>=8:
    verify(a.places.size()==1 and a.places[0][0]==expect,"village protagonist")
   else:
    var ids=a.places.map(func(row):return row[0])
    ids.sort()
    verify(ids==[0,1,2,3,4,5,6,7],"all eight appear once")
    verify(a.places[a.OATH_ORDER.find(0)][0]==expect,"selected hero in front")
   if i==5:
    var row=[expect,"hurt" if expect==0 else "ouch"]
    verify(row in a.spoken,"starter collapse audio")
    var path="art/audio/guild/"+a.rules.heroes[expect]+"_"+row[1]+".ogg"
    verify(ResourceLoader.exists("res://"+path) and not voices.contains(path),"reaction included in web export")
   a.intro_update(dur-dt+.001)
  verify(a.ended==j+1 and a.screen=="village","reaches Willowbrook")
  verify(input_data==JSON.stringify(a.save_data),"no party/profile mutation")
  a.begin_intro()
  a.intro_update(.4)
  a.intro_advance()
  verify(a.oath_beat==0 and a.oath_reveal,"first Enter reveals text")
  a.intro_advance()
  verify(a.oath_beat==1,"second Enter advances")
  print("starter ",starter," -> ",a.NAMES[expect]," | ",a.oath_lines[0][2])
 print("STARTER INTRO checks=",checks," failures=",errors)
 a.queue_free()
 await process_frame
 quit(1 if errors else 0)

extends SceneTree

# Run this via --headless --path <game> --script <path>/music-bot.gd.
# The dummy mixer still decodes Vorbis and advances actual playback.
# No title saves, game profiles, preferences or system volume are touched.
class Trial:
 extends "res://main.gd"
 var fixture=""
 func persist():pass
 func audio_path():return fixture
 func save_path():return fixture+".never-save.json"
 func _ready():
  add_child(voice_bus)
  voice_bus.volume_db=-4
  music_init()
  profile(false)
  at_title=2.0
  screen="title"

var scene
var fixture=""
var checks=0
var failures=0
var views=0
var mixes=0
var peak_channels=0
func check(test,msg):
 checks+=1
 if not test:
  failures+=1
  print("FAIL ",msg)
func _initialize():
 run.call_deferred()
func load_scene():
 scene=Trial.new()
 scene.fixture=fixture
 root.add_child(scene)
 scene.set_process(false)
 scene.set_process_input(false)
 scene.music_init()
 scene.music_unlock()
 check(scene.music_players.size()==4,"exactly four music channels after repeated music_init")
 check(scene.get_children().filter(func(n):return n is AudioStreamPlayer and str(n.name).begins_with("Music")).size()==4,"no duplicate music children")
func destroy_scene():
 for channel in scene.music_players:channel.stop()
 scene.voice_bus.stop()
 scene.queue_free()
 await process_frame
 await process_frame
func refresh():
 scene.queue_redraw()
 await process_frame
 await process_frame
 views+=1
 var controls=scene.buttons
 check(not controls.is_empty(),scene.screen+" empty menu")
 if scene.screen=="music":check(controls.size()==18,"4 tracks, village, 11 levels, back and mute")
 for j in controls.size():
  var item=controls[j]
  var r=item[0]
  check(Rect2(0,0,1600,900).encloses(r),str(item[1]," outside screen"))
  check(r.size.y>=40 and r.size.x>=32,str(item[1]," hit target too small"))
  for k in j:check(not controls[k][0].intersects(r),str("overlap ",item[1]," with ",controls[k][1]))
func click(action):
 var match_button=scene.buttons.filter(func(i):return i[1]==action)
 check(match_button.size()==1,str("button ",action," in ",scene.screen))
 if match_button.size()!=1:return
 var input=InputEventMouseButton.new()
 input.button_index=MOUSE_BUTTON_LEFT
 input.pressed=true
 input.position=match_button[0][0].get_center()
 scene._input(input)
func press(k):
 var ev=InputEventKey.new()
 ev.keycode=k
 ev.pressed=true
 scene._input(ev)
func live_count():
 return scene.music_players.filter(func(channel):return channel.playing).size()
func mix(frame_count=15):
 for i in frame_count:
  scene.music_update(.05)
  peak_channels=maxi(peak_channels,live_count())
  var total=0.0
  for factor in scene.music_envelope:total+=factor
  check(total<=1.00001,"crossfade gain exceeds unity")
 mixes+=1
func steady(index):
 mix()
 check(live_count()==int(index>=0),"audio stack or missing song, expected "+str(index))
 for i in 4:
  var target=(i==index)
  check(scene.music_players[i].playing==target,"unexpected player state "+str(i))
  check(is_equal_approx(scene.music_envelope[i],float(target)),"fade did not settle "+str(i))
func gain(index,expected,what):
 var actual=scene.music_players[index].volume_db
 check(absf(expected-actual)<.1,str(what," expected ",expected," dB got ",actual))
func loop_test(i):
 var player=scene.music_players[i]
 var song=player.stream
 check(song is AudioStreamOggVorbis and song.loop,"OGG looping enabled "+str(i))
 check(song.resource_path.ends_with(scene.MUSIC_FILES[i]+".ogg"),"track mismatch "+str(i))
 check(absf(song.get_length()-[208.88,196.11,158.22,158.48][i])<.3,"track duration "+str(i))
 # Jump near the last packet and observe the decoder continue at the start.
 player.seek(song.get_length()-.24)
 await create_timer(.67).timeout
 var pos=player.get_playback_position()
 check(player.playing and pos>0 and pos<3,str("loop ",i," at ",pos))
 print(scene.MUSIC_NAMES[i]," loop, position ",snappedf(pos,.001)," seconds, channels ",live_count())
func run():
 var unique="music-test-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
 var dir=OS.get_environment("GUILDFALL_QA_DIR")
 fixture=dir.path_join(unique) if dir!="" else "user://"+unique
 check(not FileAccess.file_exists(fixture),"unused test preference path")
 load_scene()
 check(scene.music_choice==0 and scene.music_volume==7 and not scene.muted,"new settings defaults")
 steady(0)
 gain(0,linear_to_db(.7),"title")
 await refresh()
 scene.developer_tools=true
 await refresh()
 click(["music_menu"])
 await refresh()
 check(scene.screen=="music" and scene.music_origin=="title","open from title")
 for i in 4:
  click(["choose_music",i])
  check(scene.music_choice==i,"click track "+str(i))
  steady(i)
  await loop_test(i)
  await refresh()
 press(KEY_DOWN)
 check(scene.music_choice==0,"wrap last track to first")
 press(KEY_UP)
 check(scene.music_choice==3,"wrap first track to last")
 for i in 4:
  press(KEY_1+i)
  check(scene.music_choice==i,"number key "+str(i+1))
  mix(3)
 steady(3)
 for i in 11:
  click(["music_level",i])
  check(scene.music_volume==i,"volume click "+str(i))
  if i==0:
   steady(-1)
   check(not scene.muted and not AudioServer.is_bus_mute(0),"music off leaves voice and sound on")
  else:
   steady(3)
   gain(3,linear_to_db(i*.1),"level "+str(i))
 press(KEY_RIGHT)
 check(scene.music_volume==10,"volume max clamp")
 for i in 13:press(KEY_LEFT)
 check(scene.music_volume==0,"volume min clamp")
 steady(-1)
 press(KEY_3)
 check(scene.music_volume==7 and scene.music_choice==2,"select from music off")
 press(KEY_RIGHT)
 check(scene.music_volume==8,"volume right")
 steady(2)
 click(["mute"])
 check(scene.muted and AudioServer.is_bus_mute(0),"menu full mute")
 steady(-1)
 await refresh()
 click(["music_back"])
 check(scene.screen=="title","title back button")
 await refresh()
 click(["music_menu"])
 press(KEY_ESCAPE)
 check(scene.screen=="title","title Esc")
 check(FileAccess.file_exists(fixture),"new preferences file written")
 await destroy_scene()
 load_scene()
 check(scene.music_choice==2 and scene.music_volume==8 and scene.muted and AudioServer.is_bus_mute(0),"persisted muted preferences")
 steady(-1)
 await refresh()
 click(["music_menu"])
 press(KEY_M)
 check(not scene.muted and not AudioServer.is_bus_mute(0),"M unmutes all")
 steady(2)
 press(KEY_ESCAPE)
 scene.enter("village")
 steady(2)
 gain(2,-3+linear_to_db(.8),"game")
 scene.say(0,"start_1",true)
 check(scene.voice_bus.playing,"voice starts")
 mix(3)
 check(scene.music_duck>=.999,"speech duck attack")
 gain(2,-7+linear_to_db(.8),"speech duck")
 scene.voice_bus.stop()
 mix(11)
 check(scene.music_duck<=.001,"speech duck release")
 gain(2,-3+linear_to_db(.8),"voice release")
 scene.enter("intro")
 mix(4)
 gain(2,-7+linear_to_db(.8),"intro")
 scene.enter("village")
 press(KEY_H)
 await refresh()
 check(scene.screen=="help","guide hotkey")
 click(["music_menu"])
 await refresh()
 check(scene.screen=="music" and scene.music_origin=="help","open from guide")
 press(KEY_ESCAPE)
 check(scene.screen=="help","guide Esc")
 await refresh()
 click(["music_menu"])
 await refresh()
 click(["music_back"])
 check(scene.screen=="help","guide Back")
 scene.enter("arena")
 scene.combat(4,1)
 steady(2)
 check(scene.screen=="fight","battle music transition")
 scene.finish(true)
 steady(2)
 scene.voice_bus.stop()
 for screen in ["guild","shop","quests","dungeons","map","arena","village"]:
  var old_play=scene.music_players[2].get_stream_playback()
  scene.enter(screen)
  steady(2)
  check(old_play==scene.music_players[2].get_stream_playback(),"avoid restarting music across "+screen)
 press(KEY_ESCAPE)
 check(scene.screen=="title","return to title")
 steady(2)
 gain(2,linear_to_db(.8),"title restore")
 await destroy_scene()
 load_scene()
 check(scene.music_choice==2 and scene.music_volume==8 and not scene.muted,"persisted unmuted settings")
 steady(2)
 await destroy_scene()
 print("Music QA checks=",checks," failures=",failures," views=",views," mix passes=",mixes," transient channels=",peak_channels)
 quit(int(failures>0))

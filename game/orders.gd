extends "res://chronicle.gd"

const ORDERS=["Adaptive","Aggressive","Cautious"]
const FORMATIONS=["Campaign","Tower","Dungeons"]
var orders_tab="tactics"

func profile(test):
 super.profile(test)
 var settings=save_data.get("tactics",[])
 var plans=save_data.get("presets",[])
 save_data.tactics=[]
 save_data.presets=[[],[],[]]
 for i in NAMES.size():
  var rule=int(settings[i]) if settings is Array and i<settings.size() and (settings[i] is int or settings[i] is float) else 0
  save_data.tactics.append(clampi(rule,0,2))
 for j in 3:
  if not plans is Array or j>=plans.size() or not plans[j] is Array:continue
  for raw in plans[j]:
   if (not raw is int and not raw is float) or int(raw)!=raw or raw<0 or raw>=NAMES.size() or int(raw) in save_data.presets[j] or save_data.presets[j].size()>=4:
    save_data.presets[j].clear()
    break
   save_data.presets[j].append(int(raw))

func is_away(id):
 var trip=save_data.get("expedition",{})
 return trip is Dictionary and trip.get("hero",-1)==id

func plan_warning(ids):
 if ids.is_empty():return "No formation saved"
 if ids.size()>save_data.slots:return "Unlock slot %d first"%ids.size()
 var missing=[]
 for id in ids:
  if id not in save_data.owned or is_away(id):missing.append(NAMES[id])
 if missing.size():return "Unavailable  •  "+", ".join(missing)
 return ""

func orders_action(a):
 match a[0]:
  "orders":
   orders_tab=a[1]
   enter("orders")
  "rule":
   if a[1] not in save_data.owned or a[2] not in [0,1,2]:return
   save_data.tactics[a[1]]=a[2]
   persist()
  "save_plan":
   save_data.presets[a[1]]=save_data.party.duplicate()
   persist()
   notify("Saved the current party for "+FORMATIONS[a[1]]+".")
  "use_plan":
   var ids=save_data.presets[a[1]]
   var warning=plan_warning(ids)
   if warning!="":
    notify(warning)
    return
   save_data.party=ids.duplicate()
   say(ids[0],"start_1",true)
   persist()
   notify(NAMES[ids[0]]+" leads the "+FORMATIONS[a[1]]+" team.")

func desk_header(caption,back,label,scene="guild",dim=.72):
 bg(scene)
 shade(dim)
 draw_rect(Rect2(0,0,1600,107),Color("100b18d9"))
 tree_button(label,169,54,270,62,back)
 outlined(caption,800,53,39)
 draw_line(Vector2(40,107),Vector2(1560,107),EDGE,1.6)
 image_at("ui/kit/talk_crown",800,107,148,32)
 wallet()

func orders_screen():
 desk_header("Party Orders",["go","roster"],"Guild Roster")
 image_at("chronicle/tactics",377,172,70)
 image_at("chronicle/plans",1223,172,70)
 tree_button("Auto Tactics",595,172,316,68,["orders","tactics"],orders_tab=="tactics")
 tree_button("Party Presets",1005,172,316,68,["orders","presets"],orders_tab=="presets")
 if orders_tab=="presets":
  presets_screen()
  return
 txt("Adaptive follows each role. Aggressive presses the attack. Cautious keeps more distance and dodges sooner.",800,246,21,LIGHT)
 for i in NAMES.size():
  var x=61+(i%2)*754
  var y=288+floori(i/2.0)*142
  var owned=i in save_data.owned
  guild_box(Rect2(x,y,724,123),i in save_data.party)
  framed_face(i,x+65,y+61,93,owned,not owned)
  txt(NAMES[i],x+131,y+45,24,GOLD if owned else SUB,-1,true)
  txt(ROLE[i],x+131,y+79,16,SUB,-1)
  if not owned:
   txt("Recruit to assign orders",x+480,y+61,19,SUB)
   continue
  for j in 3:
   var r=Rect2(x+264+147*j,y+34,136,55)
   var lit=tactic_for(i)==j
   guild_box(r,lit,lit)
   txt(ORDERS[j],r.get_center().x,y+61,18,GOLD if lit else LIGHT)
   if lit:guild_diamond(Vector2(r.get_center().x,y+88),5,GOLD,GOLD)
   mark(r,["rule",i,j])

func presets_screen():
 txt("Save your current party in deployment order. The first hero leads.   •   %d of %d slots in use"%[save_data.party.size(),save_data.slots],800,249,21,LIGHT)
 for i in 3:
  var ids=save_data.presets[i]
  var y=304+186*i
  var warn=plan_warning(ids)
  var equipped=ids==save_data.party
  guild_box(Rect2(107,y,1386,161),equipped)
  txt(FORMATIONS[i],153,y+61,26,GOLD,-1,true)
  txt("Deployed" if equipped else ("Empty" if ids.is_empty() else ("Solo" if ids.size()==1 else "%d heroes"%ids.size())),153,y+104,19,GREEN if equipped else SUB,-1)
  for j in 4:
   var x=464+116*j
   if j<ids.size():
    framed_face(ids[j],x,y+68,89,true,is_away(ids[j]))
   else:
    panel(Rect2(x-39,y+29,78,78))
    if j>=save_data.slots:image_at("codex/kit/icons/lock",x,y+68,34)
    else:txt("–",x,y+68,26,SUB)
  var names=[]
  for id in ids:names.append(NAMES[id])
  txt(warn if warn!="" else "    •    ".join(names),637,y+131,17,SUB if warn=="" else GOLD)
  tree_button("Save current",1061,y+80,267,62,["save_plan",i])
  tree_button("Deploy",1334,y+80,215,62,["use_plan",i],not equipped and warn=="",warn=="")

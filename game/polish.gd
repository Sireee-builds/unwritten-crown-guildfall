extends "res://base.gd"

var gradients={}
func ramp(a,b):
 var key=a+b
 if not gradients.has(key):
  var t=GradientTexture2D.new()
  var grad=Gradient.new()
  grad.colors=PackedColorArray([Color(a),Color(b)])
  t.gradient=grad
  t.width=8
  t.height=128
  t.fill_from=Vector2.ZERO
  t.fill_to=Vector2.DOWN
  gradients[key]=t
 return gradients[key]
func fade_rect(rect,a,b):
 draw_texture_rect(ramp(a,b),rect,false)
func aura(p,rx,ry,col):
 if not gradients.has("orb"):
  var t=GradientTexture2D.new()
  var grad=Gradient.new()
  grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
  t.gradient=grad
  t.width=128
  t.height=128
  t.fill=GradientTexture2D.FILL_RADIAL
  t.fill_from=Vector2(.5,.5)
  t.fill_to=Vector2(1,.5)
  gradients.orb=t
 draw_texture_rect(gradients.orb,Rect2(p-Vector2(rx,ry),Vector2(rx,ry)*2),false,col)
func jewel(x,y,r,fill,line=Color.TRANSPARENT,weight=1.0):
 var pts=PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)])
 draw_colored_polygon(pts,fill)
 if line.a>0:draw_polyline(pts,line,weight,true)
func bevel(r,d,fill,edge,weight=1.5):
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var h=r.size.y
 var pts=PackedVector2Array([Vector2(x+d,y),Vector2(x+w-d,y),Vector2(x+w,y+d),Vector2(x+w,y+h-d),Vector2(x+w-d,y+h),Vector2(x+d,y+h),Vector2(x,y+h-d),Vector2(x,y+d)])
 if fill.a>0:draw_colored_polygon(pts,fill)
 pts.append(pts[0])
 draw_polyline(pts,edge,weight,true)
func as_number(n):
 var s=str(roundi(n))
 for k in range(s.length()-3,0,-3):s=s.insert(k,",")
 return s
func ink(s,p,fs,color,fancy=false,width=4):
 var face=serif if fancy else sans
 var size=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
 var at=Vector2(round(p.x-size.x/2),round(p.y+(face.get_ascent(fs)-face.get_descent(fs))*.5))
 draw_string_outline(face,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,width,Color("0b0616"))
 draw_string(face,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)
func gilded_line(x,y,dir,length):
 var s=Vector2(x,y)
 var delta=Vector2(0,1.6)
 draw_colored_polygon(PackedVector2Array([s-delta,s+delta,s+Vector2(dir*length,0)]),Color("e7bc6f"))
 jewel(x,y,3.4,GOLD)
func status_meter(x,y,w,h,pct,purple=false):
 bevel(Rect2(x-2,y-2,w+4,h+4),2,Color("090712"),Color("65505a"),1)
 var fill=Rect2(x,y,w*clampf(pct,0,1),h)
 if fill.size.x<.1:return
 fade_rect(fill,"dec6ff" if purple else "83ffc8","5531bc" if purple else "0e9164")
 draw_line(Vector2(x,y),Vector2(x+fill.size.x,y),Color("ffffffb2"),1)
func party_portrait(j,count,id,lv,hp,life,charge,on,action):
 var x=round(800-(count-1)*166.0-157+332*j)
 var y=732 if on else 747
 var r=Rect2(x,y,314,121)
 var hovered=r.has_point(get_local_mouse_position())
 var trim=Color("ffda7a") if on or hovered else Color("a48758")
 if on:aura(r.get_center(),245,147,Color("ffad3954"))
 bevel(r.grow(4),12,Color("0a0713"),Color("fff2ab") if on else Color("120e1a"),1.8)
 bevel(r,9,Color("351e18") if on else Color("24202a"),trim,2)
 fade_rect(r.grow(-6),"503220" if on else "26212c","100d16")
 bevel(r.grow(-4),6,Color.TRANSPARENT,Color("bc874b") if on else Color("524333"),1)
 image_at("guild/faces/"+rules.heroes[id],x+60,y+60,100,100,Color.WHITE if hp>0 else Color(.36,.36,.42))
 draw_rect(Rect2(x+10,y+10,100,100),trim,false,1.8)
 for a in [10,110]:
  for b in [10,110]:jewel(x+a,y+b,3.7,trim)
 bevel(Rect2(x-5,y-4,32,32),6,Color("f3c466") if on else Color("211a21"),trim)
 txt(j+1,x+11,y+12,19,Color("23131b") if on else GOLD)
 txt(NAMES[id],x+124,y+31,23,GOLD if on else LIGHT,-1,true)
 txt("Lv. "+str(lv),x+296,y+31,15,Color("e8d3a8"),1)
 txt(as_number(hp)+" / "+as_number(life) if hp>0 else "Fallen",x+124,y+57,16,LIGHT,-1)
 status_meter(x+124,y+72,171,12,hp/life)
 status_meter(x+124,y+92,171,8,charge if hp>0 else 0.0,true)
 if on:
  bevel(Rect2(x+97,y-25,120,28),7,Color("2c1d15"),trim)
  txt("ACTIVE",x+157,y-11,14,GOLD)
  for dx in [112,202]:jewel(x+dx,y-11,3.5,GOLD)
 if not action.is_empty():mark(r.grow(4),action)
func crown_meter(pct,last):
 image_at("ui/icons/item/the_unwritten_crown",556,45,54)
 ink("The Fallen Sovereign",Vector2(792,48),34,Color("fff0cd"),true)
 txt("Lv.  80",1053,49,20,GOLD)
 gilded_line(505,49,-1,110)
 gilded_line(1114,49,1,110)
 bevel(Rect2(387,79,826,27),13,Color("130e19"),GOLD,1.8)
 bevel(Rect2(394,84,812,17),8,Color("381522"),Color("733949"),1)
 if last>.01:bevel(Rect2(394,84,812*last,17),minf(8,400*last),Color("ffab60"),Color.TRANSPARENT)
 if pct>.01:
  var d=minf(7,400*pct)
  bevel(Rect2(394,84,812*pct,17),d,Color("db2841"),Color.TRANSPARENT)
  fade_rect(Rect2(394+d,84,812*pct-d*2,17),"ff9171","a70e2d")
 for x in [598,800,1002]:
  draw_line(Vector2(x,84),Vector2(x,101),Color("170a149c"),2)
  draw_colored_polygon(PackedVector2Array([Vector2(x-5,79),Vector2(x+5,79),Vector2(x,87)]),GOLD)
 for x in [387,1213]:
  jewel(x,92,14,Color("2a1624"),GOLD,2)
  jewel(x,92,8,Color("d12e42"),GOLD,1.3)
 ink(str(ceili(pct*100))+"%",Vector2(800,126),19,LIGHT)
func crest_arrow(p):
 aura(p,34,27,Color("ffc63877"))
 var points=PackedVector2Array([p+Vector2(-15,-6),p+Vector2(0,-2),p+Vector2(15,-6),p+Vector2(0,10),p+Vector2(-15,-6)])
 draw_colored_polygon(points,Color("ffd15b"))
 draw_polyline(points,Color("562907"),1.7,true)
 jewel(p.x,p.y-12,5,Color("fff4bf"),Color("d38f28"))

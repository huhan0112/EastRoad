extends RefCounted
# Pixel atlas rows have 3–5 px safety insets. Keep each distant sun stationary
# relative to its panorama, and mirror the fast pavement to avoid a seam.
const ROWS=[[0,504],[2,335],[343,333],[687,334],[2,332],[341,334],[684,337],[3,330],[343,333],[687,333],[3,327],[350,323],[695,324],[3,326],[350,321],[695,324]]
const LIGHT=["ffd391","f59ec5","8ed6c1","a1ddff","ff7833","b496ff","ff7660","ffcb77","ffa450","ff9f65","ffbb78","ed89ff","94f1d8","8af7ff","ff8732","cd9cff"]
const PAVEMENT=["e9c9bc","e7a7b0","9aabb3","cadfff","eb9972","ceaeff","d890b6","ffc998","ed977a","e99d83","ffcfac","b384d6","93b4b1","81b0e1","ee9974","bf8dd3"]
var sheets=[]
var asphalt
var atelier
func load_art(name):
 var path="res://assets/"+name+".png"
 var checking="--verify97" in OS.get_cmdline_user_args()
 if not FileAccess.file_exists(path) or (not checking and FileAccess.file_exists(path+".import")):return load(path)
 var img=Image.load_from_file(path)
 if name.begins_with("series/") and img.get_width()<1000:img.generate_mipmaps()
 var tex=ImageTexture.create_from_image(img)
 if checking:tex.set_meta("check_source97",path)
 return tex
func init(sunset):
 sheets=[sunset,load_art("ridge"),load_art("valley"),load_art("series/stops"),load_art("series/land1"),load_art("series/land2")]
 asphalt=load_art("asphalt")
 atelier=load_art("atelier")
func sky(node,area,r,center=0.5,modulate=Color.WHITE):
 var h=ROWS[area][1]
 var ratio=r.size.aspect()
 var w=minf(1536,h*ratio)
 var height=w/ratio
 var clip=Rect2(round((1536-w)*center),ROWS[area][0]+round((h-height)*0.53),w,height)
 node.draw_texture_rect_region(sheets[ceili(area/3.0)],r,clip,modulate)
func plinth(node,r,rare):
 var src=Rect2(772 if rare else 4,6,760,1010)
 node.draw_texture_rect_region(atelier,r,src,Color("efdeda"))
func road(node,area,scroll,ms,quiet,pen,detour=null):
 var band=1 if area in [3,13] else (2 if area in [5,6,11,15] else 0)
 var drift=0.5 if area in [6,7,8,9] else 0.5+0.46*sin(scroll*0.00016)
 if detour!=null:
  node.draw_texture_rect_region(detour,Rect2(-12,37,1224,220),Rect2(roundi(212*drift),310,1324,238))
 else:sky(node,area,Rect2(-12,37,1224,220),drift)
 var tint=Color(LIGHT[area])
 pen.mist(Rect2(-12,150,1224,98),Color("100c2100"),Color("190e255e"))
 if area in [0,1,2,5]:
  var shade=Color("261a2dbf")
  var slide=round(fposmod(scroll*0.38,732.0))
  for j in 3:
   var x=280-slide+j*732
   for wire in [0,7]:
    var curve=PackedVector2Array()
    for a in 15:curve.append(Vector2(round(x-732+a*732.0/14.0),round(189+wire+30*sin(PI*a/14.0))))
    node.draw_polyline(curve,shade,1.2,true)
   if x< -28 or x>1228:continue
   node.draw_rect(Rect2(x-4,177,8,72),shade)
   node.draw_rect(Rect2(x+3,178,1,70),Color(tint,0.62))
   for n in 2:
    node.draw_rect(Rect2(x-22,190+n*10,46,4),shade)
    for k in [-18,18]:node.draw_rect(Rect2(x+k,185+n*10,3,6),shade)
   node.draw_line(Vector2(x,218),Vector2(x-19,201),shade,2)
 if not quiet:
  if area in [5,11,15]:
   for i in 61:
    var drop=Vector2(fposmod(i*193-ms*109-scroll*0.21,1230)-12,46+fposmod(i*79+ms*(306+i%7*19),349))
    node.draw_line(drop,drop+Vector2(-4,10),Color("c3e5ff44"),1)
  for j in (48 if area in [3,13] else 19):
   var x=round(fposmod(199*j-scroll*0.20+16*sin(j+ms),1220)-10)
   var y=round(48+fposmod(59*j+ms*(28+j%19 if area in [3,13] else -12-j%8),265))
   var c=Color(tint,0.45+0.3*sin(j*4+ms))
   if area in [3,13]:node.draw_line(Vector2(x,y),Vector2(x-2,y+3),Color("d6f4ffce"),1.7)
   else:
    node.draw_rect(Rect2(x,y,2,2),c)
    if area in [4,14]:pen.light(x,y,14,14,tint,0.55)
 var width=736
 var x0=-round(fposmod(scroll,width*2))
 var clip=Rect2(7,[5,345,689][band],1522,331)
 for j in 4:
  var x=x0+j*width
  if x>1210 or x+width< -10:continue
  var span=-width if j%2 else width
  var edge=clip.position.y
  node.draw_texture_rect_region(asphalt,Rect2(x,248,span,106),Rect2(7,edge,1522,220),Color(PAVEMENT[area]))
  node.draw_texture_rect_region(asphalt,Rect2(x,354,span,98),Rect2(7,edge+220,1522,111),Color(PAVEMENT[area]))
 pen.mist(Rect2(-10,243,1220,210),Color("180e2515"),Color("150b2245"))
 if area==5 or area==6:
  pen.light(321,283,680,98,tint,0.15)
func lamps(node,area,r,pen):
 var c=Color(LIGHT[area])
 var x=r.end.x-12
 var y=r.end.y-33
 pen.light(r.get_center().x,r.end.y-3,r.size.x*1.32,28,Color("0d0718"),0.85)
 if area in [3,5,6,11,13,15]:
  var pts=PackedVector2Array([Vector2(x,y-4),Vector2(x+188,y-13),Vector2(x+190,388),Vector2(x, y+6)])
  node.draw_polygon(pts,PackedColorArray([Color("fff4bd70"),Color("ffda9000"),Color("ffda9000"),Color("fff4bd48")]))
  pen.light(x+83,380,206,22,Color("fff3c6"),0.26)
  pen.light(x,y,54,37,Color("fff5ac"),0.69)
  pen.light(r.position.x+7,r.end.y-29,32,25,Color("ff4434"),0.75)
 else:pen.light(r.get_center().x,389,r.size.x*1.3,22,c,0.10)

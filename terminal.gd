extends RefCounted
# Drawing primitives for the garage terminal, in its own 960 x 680 viewport.
var ui:CanvasItem
var glyphs={}
var glow:GradientTexture2D
var brushes={}
const MARKS={
 "clock":"M22 12A10 10 0 1 1 2 12A10 10 0 1 1 22 12M12 6V12L16 15",
 "radio":"M6 21L12 7L18 21M8 16H16M4 4Q-1 9 4 14M7 6Q4 9 7 12M17 6Q20 9 17 12M20 4Q25 9 20 14M10 8H14V10H10Z",
 "bag":"M5 10V8Q5 4 9 4H15Q19 4 19 8V10L21 12V20Q21 22 19 22H5Q3 22 3 20V12ZM9 4V2H15V4M5 10H19M8 10V13M16 10V13M7 21V16H17V21",
 "forge":"M3 9L10 2L14 6L13 8L22 17L18 21L9 12L7 13ZM3 18L8 13M13 8L17 4L21 3L20 7L16 11M3 18L6 21L10 17",
 "car":"M2 16V12L5 10L8 5H16L19 10L22 12V17H2ZM5 10H19M5 14H8M16 14H19M4 17V20H7V17M17 17V20H20V17",
 "up":"M3 11L12 3L21 11L18 14L12 9L6 14ZM3 19L12 12L21 19M8 21L12 18L16 21",
 "wheel":"M22 12A10 10 0 1 1 2 12A10 10 0 1 1 22 12M2 11Q12 7 22 11M3 13Q9 13 10 21M21 13Q15 13 14 21M14 13A2 2 0 1 1 10 13A2 2 0 1 1 14 13",
 "vib":"M2 12H5L8 4L12 20L16 6L19 12H22",
 "pause":"M8 5V19M16 5V19M10 5V19M14 5V19",
 "start":"M6 4L20 12L6 20Z",
 "chest":"M2 11V7Q2 4 6 4H18Q22 4 22 7V19H2ZM2 11H10M14 11H22M6 5V19M18 5V19M10 10H14V14H10Z",
 "repair":"M14 3Q19 1 21 6L17 10L14 7L18 3M12 5Q10 7 11 10L3 18Q2 21 6 21L14 13Q21 14 21 9",
 "shield":"M12 2L21 6V11Q20 18 12 22Q4 18 3 11V6ZM12 7V13M12 16V17",
 "parts":"M7 3H17L22 12L17 21H7L2 12ZM16 12A4 4 0 1 1 8 12A4 4 0 1 1 16 12",
 "fuel":"M3 21H15M5 21V3H14V21M5 11H14M14 13H17V17Q21 21 21 16V8L18 5M19 7V10H21",
 "ammo":"M3 20V8L6 3L9 8V20ZM3 16H9M13 20V8L16 3L19 8V20ZM13 16H19M3 10H9M13 10H19",
 "gift":"M4 11V21H20V11M2 7H22V11H2ZM12 7V21M12 7Q2 6 6 2Q10 1 12 7Q14 1 18 2Q22 6 12 7",
 "gate":"M3 21V10L12 3L21 10V21ZM9 21V13Q12 8 15 13V21M2 9L12 1L22 9",
 "scrap":"M6 2L11 7L7 11L2 6ZM10 10L20 20M14 7L19 2L22 5L17 10M7 14L2 19L5 22L10 17M15 15L19 11M11 19L15 15",
 "lock":"M5 10H19V21H5ZM8 10V6A4 4 0 0 1 16 6V10M12 14V17",
 "unlock":"M5 10H19V21H5ZM8 10V6A4 4 0 0 1 16 6M12 14V17",
 "check":"M3 12L9 18L21 5",
 "sort":"M4 6H18M4 12H14M4 18H10M19 11V21L16 18M19 21L22 18",
 "right":"M8 5L15 12L8 19",
 "left":"M16 5L9 12L16 19",
 "swap":"M3 8H21L16 3M21 16H3L8 21",
 "bolt":"M14 2L4 14H11L10 22L20 10H13Z",
 "heart":"M12 21L3 12C-2 4 7 0 12 7C17 0 26 4 21 12Z",
 "map":"M2 6L8 3L16 6L22 3V18L16 21L8 18L2 21ZM8 3V18M16 6V21",
 "target":"M20 12A8 8 0 1 1 4 12A8 8 0 1 1 20 12M12 1V7M12 17V23M1 12H7M17 12H23",
 "box":"M2 7L12 2L22 7V17L12 22L2 17ZM2 7L12 12L22 7M12 12V22M7 5L17 10",
 "speed":"M3 18A10 10 0 1 1 21 18M12 15L17 8M6 12H7M12 6V7M9 18H15",
 "info":"M22 12A10 10 0 1 1 2 12A10 10 0 1 1 22 12M12 11V17M12 6V7"
}
func init(view:CanvasItem):
 ui=view
 for key in MARKS:
  var svg='<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="'+MARKS[key]+'" stroke="white" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.85" fill="none"/></svg>'
  var im=Image.new()
  if im.load_svg_from_string(svg,4.0)==OK:
   im.generate_mipmaps()
   glyphs[key]=ImageTexture.create_from_image(im)
 glow=GradientTexture2D.new()
 glow.width=192
 glow.height=192
 glow.gradient=Gradient.new()
 glow.gradient.offsets=PackedFloat32Array([0,0.26,0.55,0.82,1])
 glow.gradient.colors=PackedColorArray([Color.WHITE,Color(Color.WHITE,0.74),Color(Color.WHITE,0.33),Color(Color.WHITE,0.065),Color(Color.WHITE,0)])
 glow.fill=GradientTexture2D.FILL_RADIAL
 glow.fill_from=Vector2(0.5,0.5)
 glow.fill_to=Vector2(1,0.5)
func icon(id,x,y,size,c):
 if glyphs.has(id):ui.draw_texture_rect(glyphs[id],Rect2(round(x-size/2.0),round(y-size/2.0),size,size),false,c)
func light(x,y,w,h,c,alpha):
 ui.draw_texture_rect(glow,Rect2(x-w/2.0,y-h/2.0,w,h),false,Color(c,alpha))
func pad(r,c,edge=Color.TRANSPARENT,rad=6):
 var key=[c,edge,rad]
 if not brushes.has(key):
  var b=StyleBoxFlat.new()
  b.bg_color=c
  b.border_color=edge
  b.set_border_width_all(1 if edge.a>0 else 0)
  b.set_corner_radius_all(rad)
  b.anti_aliasing=true
  if brushes.size()>256:brushes.clear()
  brushes[key]=b
 ui.draw_style_box(brushes[key],r)
func gem(x,y,r,c):
 var p=Vector2(x,y)
 ui.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),c)
func star(x,y,r,c):
 if r<0.7 or c.a<=0.01:return
 var pts=PackedVector2Array()
 for i in 8:pts.append(Vector2(x,y)+Vector2.RIGHT.rotated(PI*i/4.0)*r*(0.23 if i%2 else 1.0))
 ui.draw_colored_polygon(pts,c)
func mist(r,a,b,horizontal=false):
 var pts=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
 var colors=PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b])
 ui.draw_polygon(pts,colors)
# Fade away from the two occupied edges of the canvas. Keep the centre
# of the playfield completely clear, even over a bright sunset.
func corner(r,c,reverse=false):
 var curve=[1.0,0.89,0.67,0.30,0.0]
 var bottom=[1.0,0.90,0.72,0.39,0.0]
 var width=r.size.x*0.25
 var fall=minf(30,r.size.y*0.34)
 var y=r.end.y-fall
 for j in 4:
  var x=r.position.x+width*j
  var left=c.a*curve[4-j if reverse else j]
  var right=c.a*curve[3-j if reverse else j+1]
  mist(Rect2(x,r.position.y,width,r.size.y-fall),Color(c,left),Color(c,right),true)
  for n in 4:
   var p=Vector2(x,y+fall*n/4.0)
   var d=Vector2(width,fall/4.0)
   var pts=PackedVector2Array([p,p+Vector2(d.x,0),p+d,p+Vector2(0,d.y)])
   var cols=PackedColorArray([Color(c,left*bottom[n]),Color(c,right*bottom[n]),Color(c,right*bottom[n+1]),Color(c,left*bottom[n+1])])
   ui.draw_polygon(pts,cols)
func frame(r):
 pad(Rect2(r.position+Vector2(0,3),r.size),Color("050509ac"),Color.TRANSPARENT,10)
 pad(r,Color("17171ff5"),Color("68523f"),10)
 mist(r.grow(-2),Color("51363842"),Color("201f2b00"))
 light(r.get_center().x,r.position.y,0.85*r.size.x,14,Color("ffbe64"),0.18)
func edge(r,c):
 for j in [-1,1]:
  for k in [-1,1]:
   var p=r.get_center()+r.size*Vector2(j,k)*0.5
   ui.draw_polyline(PackedVector2Array([p-Vector2(j*10,0),p-Vector2(j*3,0),p-Vector2(0,k*3),p-Vector2(0,k*10)]),c,2,true)

# A short mechanical detent for the terminal. It has no dependency on combat audio.
var sound:AudioStreamPlayer
func prepare_sound():
 sound=AudioStreamPlayer.new()
 var pcm=PackedByteArray()
 var hz=22050
 pcm.resize(3528)
 for j in 1764:
  var t=float(j)/hz
  var tap=sin(TAU*(940-3450*t)*t)*exp(-t*84)
  tap+=0.36*sin(TAU*1710*t)*exp(-t*130)
  if t>0.023:tap+=0.37*sin(TAU*690*(t-0.023))*exp(-(t-0.023)*100)
  pcm.encode_s16(j*2,roundi(10000.0*tap))
 var sample=AudioStreamWAV.new()
 sample.format=AudioStreamWAV.FORMAT_16_BITS
 sample.mix_rate=hz
 sample.data=pcm
 sound.stream=sample
 sound.bus=&"UI"
 sound.volume_db=-13.0
 ui.add_child(sound)
func tick(nav):
 if not sound.is_inside_tree():return
 sound.pitch_scale=0.82 if nav else 1.12
 sound.play()

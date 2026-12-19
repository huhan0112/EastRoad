extends Node2D
## Combat overlay. Aiming and firing effects share the weapon model and muzzle.
## Child of the road. Coordinates are in the road's 1200 x 450 local space.

const ATLAS := "res://fx/bursts.png"
const AUDIO := ["gun","bow","blood","metal","claw","dust","loot","upgrade","jump","death"]
const ROW := {"gun":0,"bow":1,"blood":2,"metal":3,"claw":4,"dust":5}
const SPAN := {"gun":0.126,"bow":0.158,"blood":0.180,"metal":0.212,"claw":0.217,"dust":0.327}
const LIMIT := {"gun":0.082,"bow":0.105,"blood":0.09,"metal":0.135,"claw":0.135,"dust":0.29,"jump":0.18}
const LIFE := 0.52
const INK := Color("423445")
const AMBER := Color("ffb144")
const HOT := Color("fff6c2")
const RED := Color("bf3934")
const COOL := Color("a4c9dc")
const DIRT := Color("d39a69")

var muted := false:
 set(value):
  muted = value
  if muted:
   for voice in voices:
    voice.stop()
var paused := false:
 set(value):
  paused = value
  for voice in voices:
   voice.stream_paused = value
var atlas: Texture2D
var samples := {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var played := {}
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
 texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 rng.randomize()
 if FileAccess.file_exists(ATLAS+".import") or not FileAccess.file_exists(ATLAS):
  atlas = load(ATLAS)
 else:
  atlas = ImageTexture.create_from_image(Image.load_from_file(ATLAS))
 for key in AUDIO:
  var path := "res://fx/%s.wav" % key
  if FileAccess.file_exists(path+".import") or not FileAccess.file_exists(path):
   samples[key] = load(path)
  else:
   samples[key] = AudioStreamWAV.load_from_file(path)
 for i in 8:
  var voice := AudioStreamPlayer.new()
  voice.bus = &"SFX"
  voice.volume_db = -6.0
  add_child(voice)
  voices.append(voice)
 set_process(false)

func sound(kind: String) -> void:
 if muted or paused or not samples.has(kind):
  return
 var now := Time.get_ticks_msec() * 0.001
 if now - played.get(kind,-1.0) < LIMIT.get(kind,0.15):
  return
 played[kind] = now
 var player := voices[next_voice]
 next_voice = (next_voice + 1) % voices.size()
 player.stream = samples[kind]
 player.pitch_scale = 1.0 if kind in ["loot","upgrade"] else rng.randf_range(0.925,1.065)
 player.play()

func clear() -> void:
 events.clear()
 played.clear()
 for voice in voices:
  voice.stop()
 set_process(false)
 queue_redraw()

func shoot(origin: Vector2, target: Vector2, gun: bool, model:int=0) -> void:
 var kind := "gun" if gun else "bow"
 var dir := 1.0 if target.x >= origin.x else -1.0
 _add_event(kind,origin,dir,target-origin,model)

func impact(pos: Vector2, dir: float, kind: String) -> void:
 if kind in ["metal","claw","blood","dust"]:
  _add_event(kind,pos,1.0 if dir >= 0.0 else -1.0,Vector2.ZERO)

func _add_event(kind: String, at: Vector2, dir: float, delta_pos: Vector2, model:int=0) -> void:
 # Bound simultaneous particles when several simulated seconds occur in one frame.
 var now := Time.get_ticks_msec()
 for j in range(events.size()-1,-1,-1):
  var old := events[j]
  if now - old.born > 62:
   break
  if old.kind == kind and at.distance_squared_to(old.at) < 1600:
   return
 if events.size() >= 20:
  events.pop_front()
 var count: int = {"gun":7,"bow":3,"blood":13,"metal":20,"claw":10,"dust":6}[kind]
 var shards := []
 for i in count:
  var a := rng.randf_range(-1.54,0.72)
  var speed := rng.randf_range(100,290)
  var col := AMBER if i%2 else HOT
  if kind == "dust":
   speed *= 0.48
   a = rng.randf_range(-1.75,-0.28)
   col = DIRT
  elif kind == "blood":
   speed *= 0.77
   if i%3:col = RED if i%2 else AMBER
  elif kind == "metal" and i%4 == 0:
   col = COOL
  elif kind == "claw":
   speed *= 0.72
   if i%3:col = RED
  elif kind in ["gun","bow"]:
   a = delta_pos.angle() + rng.randf_range(-0.63,0.63)
  if kind not in ["gun","bow"] and i%5 == 0:
   a -= 1.7
  var vel := Vector2.from_angle(a) * speed
  if kind not in ["gun","bow"]:vel.x *= dir
  var duration := rng.randf_range(0.17,0.41)
  if kind in ["gun","bow"]:duration *= 0.51
  shards.append([vel,duration,col])
 events.append({"model":model,"born":now,"age":0.0,"at":at,"dir":dir,"kind":kind,"delta_pos":delta_pos,
  "shards":shards,"first":true})
 set_process(true)
 queue_redraw()
 sound(kind)

func _process(dt: float) -> void:
 if paused:return
 for i in range(events.size()-1,-1,-1):
  var ev := events[i]
  if ev.first:
   ev.first = false
  else:
   ev.age += dt
  if ev.age >= LIFE:
   events.remove_at(i)
 queue_redraw()
 if events.is_empty():set_process(false)

func _tile(row: int, frame: int, anchor: Vector2, angle: float, scale_xy: Vector2, pivot: Vector2) -> void:
 draw_set_transform(anchor.round(),angle,scale_xy)
 draw_texture_rect_region(atlas,Rect2(-pivot,Vector2(64,64)),Rect2(frame*64,row*64,64,64))
 draw_set_transform(Vector2.ZERO)

func _draw() -> void:
 if not atlas:return
 for ev in events:
  var kind: String = ev.kind
  var t: float = ev.age
  var at: Vector2 = ev.at
  var dir: float = ev.dir
  var fr := int(t * 8.0 / float(SPAN[kind]))
  if kind in ["gun","bow"]:
   _draw_shot(at,ev.delta_pos,t,fr,kind,dir)
   if kind=="gun" and ev.model==1 and t<0.10:
    for dy in [-16,16]:
     var vec=ev.delta_pos+Vector2(0,dy)
     draw_line(at+vec*t*10,at+vec,Color(1.0,0.78,0.41,1.0-t*10),2.0)
   if kind=="bow" and ev.model==2 and t<0.34:
    draw_line(at,at+ev.delta_pos,Color(0.52,0.95,1,1-t/0.34),2)
   if kind=="bow" and ev.model==1 and t<0.14:
    draw_line(at+ev.delta_pos*t/0.14,at+ev.delta_pos,Color(1,0.48,0.1,0.4),5)
  elif fr<8:
   var size := 1.65 if kind=="claw" else (1.9 if kind=="dust" else 1.55)
   _tile(ROW[kind],fr,at,0.0,Vector2(size*dir,size),Vector2(32,41 if kind=="dust" else 32))
  for p in ev.shards:
   if t>=p[1]:continue
   var velocity: Vector2 = p[0]
   var life: float = 1.0 - t/p[1]
   var loc := (at + t * velocity + Vector2(0,320.0*t*t)).round()
   var trail := ((velocity+Vector2(0,640.0*t))*life*0.043).round()
   var color: Color = p[2]
   color.a = minf(1.0,life*2.4)
   if trail.length_squared()>2.0:
    draw_line(loc-trail,loc,color,2.0 if kind!="dust" else 1.0)
   if life>0.15:
    draw_rect(Rect2(loc,Vector2(2,2)),color)

func _draw_shot(at: Vector2, delta_pos: Vector2, t: float, fr: int, kind: String, dir: float) -> void:
 var angle := delta_pos.angle()
 if kind=="gun":
  if t<0.078:
   var f := t/0.078
   var tail := at+delta_pos*pow(f,1.5)
   var tip := at+delta_pos*minf(1.0,0.79+f)
   draw_line(tail,tip,Color(1.0,0.50,0.06,0.35*(1.0-f)),6)
   draw_line(tail,tip,Color(1.0,0.91,0.54,1.0-f),2)
   draw_line(tail.lerp(tip,0.76),tip,HOT,2)
  if t<0.395:
   var shell := at+Vector2(-dir*(23+78*t),-6-117*t+495*t*t)
   _tile(6,1,shell,t*29,Vector2.ONE,Vector2(32,32))
 elif t<0.115:
  var f:=t/0.115
  var u:=minf(1.0,0.1+f)
  var rise:=clampf(delta_pos.x*0.118,0.0,42.0)
  var tip:=at+delta_pos*u-Vector2(0,4.0*rise*u*(1.0-u))
  var last:=at
  for i in 6:
   var part:=u*float(i+1)/6.0
   var next:=at+delta_pos*part-Vector2(0,4.0*rise*part*(1.0-part))
   draw_line(last,next,Color(1.0,0.80,0.56,(0.15+0.065*i)*(1.0-f)),1.7)
   last=next
  var tangent:=(delta_pos-Vector2(0,4.0*rise*(1.0-2.0*u))).angle()
  _tile(6,0,tip,tangent,Vector2.ONE,Vector2(53,32))
 if fr<8:
  _tile(ROW[kind],fr,at,angle,Vector2(1.22,1.22),Vector2(4,32))

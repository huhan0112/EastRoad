extends RefCounted

# The score is 16 bars long. The optional percussion bed is 4 bars.
# Start them together and change gain without losing the musical phase.
const LOOPS=["horizon","tension","gravel"]
var g
var players={}
var quiet=false
var was_muted=true
var was_paused=false
var duck=0.0
var levels=[0.0,0.0,0.0]

func init(game):
 g=game
 if g.testing() or DisplayServer.get_name()=="headless":return
 for key in LOOPS+["call","answer","alert","shield","cable","snap","horn","diesel","stamp","radio"]:
  var voice=AudioStreamPlayer.new()
  var path="res://fx/east_"+key+".wav"
  var stream:AudioStreamWAV
  if not FileAccess.file_exists(path) or FileAccess.file_exists(path+".import"):
   stream=load(path)
  else:stream=AudioStreamWAV.load_from_file(path)
  if stream==null:
   voice.free()
   push_warning("Audio unavailable: "+key)
   continue
  if key in LOOPS:
   stream.loop_begin=0
   stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
   stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
   voice.volume_db=-80
  voice.stream=stream
  if key=="gravel":voice.bus=&"Ambience"
  elif key in LOOPS:voice.bus=&"Music"
  else:voice.bus=&"Signals"
  g.add_child(voice)
  players[key]=voice
 update(0.01)
 if g.s.is_empty():cue("call")

func cue(key):
 if players.is_empty() or g.fx.muted or g.paused or not players.has(key):return
 if key in ["answer","call"] and quiet:return
 var voice=players[key]
 if key=="answer":
  duck=5.8
  voice.volume_db=-10
 elif key=="call":
  duck=2.8
  voice.volume_db=-13
 elif key in ["horn","diesel","cable","snap","stamp","radio"]:
  duck=maxf(duck,0.65)
  voice.volume_db={"horn":-17,"diesel":-15,"cable":-12,"snap":-10,"radio":-16,"stamp":-9}[key]
 elif key=="shield":
  duck=maxf(duck,0.55)
  voice.volume_db=-8
 else:
  duck=maxf(duck,0.24)
  voice.volume_db=-7
 voice.play()

func update(dt):
 if players.is_empty():return
 var muted=g.fx.muted
 if muted!=was_muted:
  was_muted=muted
  if muted:
   for voice in players.values():voice.stop()
   levels=[0.0,0.0,0.0]
   duck=0.0
  else:
   for key in LOOPS:
    if players.has(key):
     players[key].volume_db=-80
     players[key].play()
     players[key].stream_paused=g.paused
 if muted:return
 if was_paused!=g.paused:
  was_paused=g.paused
  for voice in players.values():voice.stream_paused=g.paused
 if g.paused:return
 if quiet:
  for key in ["answer","call"]:
   if players.has(key) and players[key].playing:players[key].stop()
 duck=maxf(0.0,duck-dt)
 var start=g.s.is_empty() or g.s.dead
 var fighting=not start and g.combat()
 var at_home=not start and g.desk.visible and g.tab==7 and g.profiles.screen<0
 var speed=clampf(g.speed_fx,0.0,1.75) if not start and g.moving() and not g.book.film.active() else 0.0
 var base=0.37 if start else (0.255 if at_home else (0.105 if fighting else 0.157))
 if g.book.film.active():base=0.30
 var beat=0.0 if not fighting else (0.36 if g.east.boss() else 0.215)
 var engine=0.0 if at_home else 0.047*minf(1.3,speed)
 var gain=0.0 if quiet else (0.31 if duck>0 else 1.0)
 var targets=[base*gain,beat*gain,engine]
 for j in 3:
  var key=LOOPS[j]
  if not players.has(key):continue
  var voice=players[key]
  var rate=13.0 if duck>0 or quiet else (4.0 if j>0 else 2.0)
  levels[j]=lerpf(levels[j],targets[j],1-exp(-rate*dt))
  voice.volume_db=linear_to_db(maxf(levels[j],0.0001))
  if j==2:voice.pitch_scale=lerpf(voice.pitch_scale,0.73+0.26*speed+0.02*sin(g.t*1.38),1-exp(-dt*5))

extends RefCounted

## 0.11 escape soundscape. Attach with setup(game_root), then call update each frame.
## State is intentionally a plain Dictionary so the module can be used by isolated scenes.
const SFX := "res://escape/sfx/"
const LEGACY := "res://fx/"
const LOOP_KEYS := ["bicycle_chain_loop", "breath_loop", "wasteland_wind_loop"]
const ONE_SHOTS := {
	"click": "click", "notice": "notice", "bow": "bow", "reload": "crossbow_reload",
	"hurt": "hurt", "death": "death", "hit": "blood", "pickup": "pickup_chime",
	"repair": "repair", "door": "door_latch_close", "step": "footstep_00",
	"crow": "crow_caw", "growl": "fog_hound_growl", "alert": "alert", "talent": "talent",
	"ward_glass":"ward_glass","ward_core":"ward_core","ward_heavy":"ward_heavy",
	"enter": "enter", "drink": "drink", "snap": "snap", "brake": "brake"
}
const MUSIC := {"horizon": "east_horizon", "tension": "east_tension"}

var _host: Node
var _state: Dictionary = {}
var _players: Dictionary = {}
var _pools: Dictionary = {}
var _pool_cursor: Dictionary = {}
var _levels := {"chain": 0.0, "breath": 0.0, "wind": 0.0, "horizon": 0.0, "tension": 0.0}
var _muted := false
var _paused := false
var _crow_clock := 0.0
var _danger_clock := 0.0
var _step_clock := 0.0
var _step_index := 0
var _rng := RandomNumberGenerator.new()
var _pending_requests: Array[Dictionary] = []
var _requested_paths: Dictionary = {}


func setup(host: Node) -> void:
	_host = host
	_rng.randomize()
	_state = {"mode": "menu", "muted": false, "paused": false, "speed": 0.0, "moving": false,
		"danger": false, "stamina": 100.0, "night": false, "opening": false, "reduced": false}
	_pending_requests.clear()
	_requested_paths.clear()
	for key in LOOP_KEYS:
		_queue_stream(SFX + key + ".wav", &"Ambience", true, "loop", key)
	for key in MUSIC:
		_queue_stream(LEGACY + MUSIC[key] + ".wav", &"Music", true, "music", key)
	for cue_key in ONE_SHOTS:
		var assets: Array = [ONE_SHOTS[cue_key]]
		if cue_key == "step":
			assets = ["footstep_00", "footstep_01", "footstep_02"]
		for asset in assets:
			var path: String = LEGACY + asset + ".wav" if asset in ["bow", "blood", "death"] else SFX + asset + ".wav"
			_queue_stream(path, &"UI" if cue_key in ["click", "notice", "talent"] else &"SFX", false, "cue", cue_key)


func _queue_stream(path: String, bus: StringName, looping: bool, kind: String, key: String) -> void:
	if _requested_paths.has(path): return
	_requested_paths[path] = true
	var direct := path.to_lower().ends_with(".wav") and FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".import")
	if not direct:
		var request_error := ResourceLoader.load_threaded_request(path, "AudioStream", true)
		if request_error != OK and request_error != ERR_ALREADY_IN_USE:
			push_warning("Escape audio request unavailable: " + path)
	_pending_requests.append({"path":path,"bus":bus,"looping":looping,"kind":kind,"key":key,"direct":direct})


func _pump_stream_request() -> void:
	if _pending_requests.is_empty(): return
	var item: Dictionary = _pending_requests[0]
	var stream: AudioStream
	if item.direct:
		stream = _load_audio(item.path)
	else:
		var status := ResourceLoader.load_threaded_get_status(item.path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		if status != ResourceLoader.THREAD_LOAD_LOADED:
			_pending_requests.pop_front()
			return
		stream = ResourceLoader.load_threaded_get(item.path) as AudioStream
	_pending_requests.pop_front()
	if stream == null:
		push_warning("Escape audio asset unavailable: " + item.path)
		return
	var player := _make_player_from_stream(item.path, stream, item.bus, item.looping)
	if player == null: return
	if item.kind in ["loop", "music"]:
		_players[item.key] = player
	else:
		var voices: Array = _pools.get(item.key, [])
		voices.append(player)
		_pools[item.key] = voices


func _make_player(path: String, bus: StringName, looping := false) -> AudioStreamPlayer:
	var stream: AudioStream = _load_audio(path)
	if stream == null:
		push_warning("Escape audio asset unavailable: " + path)
		return null
	return _make_player_from_stream(path, stream, bus, looping)


func _make_player_from_stream(path: String, stream: AudioStream, bus: StringName, looping := false) -> AudioStreamPlayer:
	if looping and stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	var player := AudioStreamPlayer.new()
	player.name = "EscapeAudio_" + path.get_file().get_basename()
	player.stream = stream
	player.bus = bus
	player.volume_db = -80.0 if looping else -10.0
	_host.add_child(player)
	if looping:
		player.play()
	return player


func _load_audio(path: String) -> AudioStream:
	# New generated WAVs may not have an editor .import sidecar yet. Loading the
	# PCM directly keeps headless checks and exported builds usable before import.
	if path.to_lower().ends_with(".wav") and FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".import"):
		return AudioStreamWAV.load_from_file(path)
	return load(path) as AudioStream


func cue(key: String) -> void:
	if not _pools.has(key) or _muted or _paused:
		return
	var voices: Array = _pools[key]
	if voices.is_empty():
		return
	var index := int(_pool_cursor.get(key, 0)) % voices.size()
	_pool_cursor[key] = index + 1
	var player: AudioStreamPlayer = voices[index]
	# Restart only the selected voice; alternating voices preserve short overlapping events.
	player.stop()
	player.pitch_scale = _pitch_for(key)
	player.volume_db = _gain_for(key)
	player.play()


func _pitch_for(key: String) -> float:
	if key == "step":
		return _rng.randf_range(0.92, 1.07)
	if key in ["crow", "growl"]:
		return _rng.randf_range(0.94, 1.04)
	return 1.0


func _gain_for(key: String) -> float:
	var gain := {"click": -13.0, "notice": -10.0, "bow": -6.0, "reload": -9.0,
		"hurt": -8.0, "death": -8.0, "hit": -8.0, "pickup": -11.0, "repair": -10.0,
		"door": -9.0, "step": -12.0, "crow": -13.0, "growl": -9.0, "alert": -9.0,
		"talent": -10.0, "enter": -12.0, "drink": -11.0, "snap": -8.0, "brake": -9.0}
	return float(gain.get(key, -10.0)) + (-3.0 if bool(_state.get("reduced", false)) else 0.0)


func update(dt: float, state: Dictionary) -> void:
	_pump_stream_request()
	_state = state
	var muted_now := bool(state.get("muted", false))
	var paused_now := bool(state.get("paused", false))
	if muted_now != _muted or paused_now != _paused:
		_muted = muted_now
		_paused = paused_now
		for player in _players.values():
			player.stream_paused = paused_now
		for pool in _pools.values():
			for player in pool:
				player.stream_paused = paused_now
	if _muted:
		for player in _players.values():
			player.volume_db = -80.0
		return
	if _paused:
		return
	var mode: String = str(state.get("mode", "menu"))
	var moving := bool(state.get("moving", false)) and mode in ["ride", "foot","inside"]
	var speed := clampf(float(state.get("speed", 0.0)), 0.0, 38.0)
	var danger := bool(state.get("danger", false))
	var opening := bool(state.get("opening", false))
	var reduced := bool(state.get("reduced", false))
	var stamina := clampf(float(state.get("stamina", 100.0)), 0.0, 100.0)
	var active_world := mode in ["ride", "foot", "inside"]
	var targets := {
		"chain": (0.12 + minf(speed / 38.0, 1.0) * 0.13) if mode == "ride" and moving else 0.0,
		"breath": (0.04 + (1.0 - stamina / 100.0) * 0.19) if moving and mode in ["ride", "foot"] else 0.0,
		"wind": 0.16 if active_world and mode != "inside" else (0.035 if mode == "inside" else 0.0),
		"horizon": 0.19 if mode in ["menu", "ride", "foot", "inside"] else 0.0,
		"tension": 0.18 if danger and active_world else (0.0 if mode == "menu" else 0.035 if mode == "dead" else 0.0)
	}
	if opening:
		# Opening fade is a musical and ambience crossfade, never a hard stop.
		targets.horizon = 0.0
		targets.tension = 0.22
		targets.wind *= 0.35
	var fade_rate := 1.8 if opening else (4.2 if reduced else 2.8)
	for key in targets:
		_levels[key] = lerpf(float(_levels[key]), float(targets[key]), 1.0 - exp(-maxf(dt, 0.0) * fade_rate))
		var player: AudioStreamPlayer = _players.get(key if key not in ["chain", "breath", "wind"] else {
			"chain": "bicycle_chain_loop", "breath": "breath_loop", "wind": "wasteland_wind_loop"
		}[key])
		if player != null:
			if key=="chain": player.pitch_scale=clampf(0.65+speed/32.0,0.65,1.45)
			player.volume_db = linear_to_db(maxf(float(_levels[key]), 0.0001))
	if mode in ["inside","foot"] and moving:
		_step_clock += dt * (1.0 + speed / 24.0)
		if _step_clock >= _rng.randf_range(0.52, 0.66):
			_step_clock = 0.0
			cue("step")
	else:
		_step_clock = 0.0
	if danger:
		_danger_clock += dt
		if _danger_clock >= _rng.randf_range(5.5, 9.0):
			_danger_clock = 0.0
			if mode in ["ride", "foot"]:
				cue("growl")
	else:
		_danger_clock = 0.0
	if bool(state.get("night", false)) and mode in ["ride", "foot"]:
		_crow_clock += dt
		if _crow_clock >= _rng.randf_range(14.0, 26.0):
			_crow_clock = 0.0
			cue("crow")
	else:
		_crow_clock = 0.0


func shutdown() -> void:
	# Every successful threaded request owns a token, even before the first
	# audio update. Collect pending tokens when a scene closes during startup.
	for item in _pending_requests:
		if not item.direct and ResourceLoader.load_threaded_get_status(item.path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(item.path)
	_pending_requests.clear()
	_requested_paths.clear()
	var active:=_players.values()
	for pool in _pools.values():
		active.append_array(pool)
	for player in active:
		if is_instance_valid(player) and player.is_inside_tree():
			player.stop()
			player.queue_free()
	_players.clear()
	_pools.clear()
	_pool_cursor.clear()
	_host=null

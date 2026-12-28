extends Node

var sfx_enabled: bool = true
var music_enabled: bool = true
var current_bgm_difficulty: String = "normal"

var _bgm_player: AudioStreamPlayer
var _bgm_playlists: Dictionary = {}
var _bgm_track_index: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _sfx_streams: Dictionary = {}
var _sfx_last_played: Dictionary = {}
var _bgm_started_once: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.autoplay = false
	_bgm_player.volume_db = -10.0
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	# Multi-track playlists per difficulty: new mosquito-themed tracks first, followed by classic tracks
	_load_bgm_playlist("easy", [
		"res://assets/audio/bgm_easy_buzz.mp3",
		"res://assets/audio/bgm_easy_chill.mp3",
	])
	_load_bgm_playlist("normal", [
		"res://assets/audio/bgm_normal_swarm.mp3",
		"res://assets/audio/bgm_mosquito_hunt.mp3",
	])
	_load_bgm_playlist("hard", [
		"res://assets/audio/bgm_hard_frenzy.mp3",
		"res://assets/audio/bgm_hard_intense.mp3",
	])
	_load_bgm_playlist("time_attack", [
		"res://assets/audio/bgm_time_attack_dash.mp3",
		"res://assets/audio/bgm_time_attack.mp3",
	])

	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.autoplay = false
		add_child(p)
		_sfx_players.append(p)

	_load_sfx("shoot", "res://assets/audio/shoot.wav")
	_load_sfx("hit", "res://assets/audio/hit.wav")
	_load_sfx("hit_standard", "res://assets/audio/hit_standard.wav")
	_load_sfx("hit_speedster", "res://assets/audio/hit_speedster.wav")
	_load_sfx("hit_armored", "res://assets/audio/hit_armored.wav")
	_load_sfx("hit_golden", "res://assets/audio/hit_golden.wav")
	_load_sfx("miss", "res://assets/audio/miss.wav")
	_load_sfx("tick", "res://assets/audio/tick.wav")
	_load_sfx("round_over", "res://assets/audio/round_over.wav")
	_load_sfx("armor_hit", "res://assets/audio/armor_hit.wav")
	_load_sfx("gold_hit", "res://assets/audio/gold_hit.wav")
	_load_sfx("evade", "res://assets/audio/evade.wav")
	_load_sfx("buzz_taunt", "res://assets/audio/buzz_taunt.wav")
	_load_sfx("buzz_flee", "res://assets/audio/buzz_flee.wav")
	_load_sfx("buzz_proximity", "res://assets/audio/buzz_proximity.wav")
	_load_sfx("egg_pop", "res://assets/audio/egg_pop.wav")
	_load_sfx("egg_hatch", "res://assets/audio/egg_hatch.wav")
	_load_sfx("egg_lay_start", "res://assets/audio/egg_lay_start.wav")
	_load_sfx("egg_laid", "res://assets/audio/egg_laid.wav")
	_load_sfx("paranoia_warn", "res://assets/audio/paranoia_warn.wav")
	_load_sfx("nesting_bonus", "res://assets/audio/nesting_bonus.wav")
	_load_sfx("new_record", "res://assets/audio/new_record.wav")

	if GameState != null:
		sfx_enabled = GameState.sfx_enabled
		music_enabled = GameState.music_enabled
		current_bgm_difficulty = GameState.difficulty

	_assign_bgm_stream(current_bgm_difficulty)
	_deferred_start_bgm()


func _load_bgm_playlist(diff: String, paths: Array[String]) -> void:
	var list: Array[AudioStream] = []
	for path in paths:
		if ResourceLoader.exists(path):
			var bgm: Resource = load(path)
			if bgm is AudioStream:
				list.append(bgm)
	# Loop single-track playlists natively; multi-track playlists advance on `finished`
	var should_loop := list.size() <= 1
	for stream in list:
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = should_loop
	_bgm_playlists[diff] = list
	_bgm_track_index[diff] = 0


func _get_playlist(diff: String) -> Array:
	var list: Variant = _bgm_playlists.get(diff, null)
	if list is Array and not (list as Array).is_empty():
		return list as Array
	var fallback: Variant = _bgm_playlists.get("normal", [])
	return fallback as Array if fallback is Array else []


func _assign_bgm_stream(diff: String, force_restart: bool = false) -> void:
	if _bgm_player == null:
		return
	var list := _get_playlist(diff)
	if list.is_empty():
		return
	var idx := int(_bgm_track_index.get(diff, 0)) % list.size()
	var target: AudioStream = list[idx]
	if target != null and (_bgm_player.stream != target or force_restart):
		var was_playing := _bgm_player.playing
		_bgm_player.stop()
		_bgm_player.stream = target
		if music_enabled and (was_playing or _bgm_started_once or force_restart):
			_bgm_player.play()
			_bgm_started_once = true


func set_bgm_for_difficulty(diff: String) -> void:
	current_bgm_difficulty = diff
	_assign_bgm_stream(diff, false)
	if music_enabled:
		_try_start_bgm()


func advance_bgm_track(diff: String = "") -> void:
	var d := diff if not diff.is_empty() else current_bgm_difficulty
	current_bgm_difficulty = d
	var list := _get_playlist(d)
	if list.size() > 1:
		var next_idx := (int(_bgm_track_index.get(d, 0)) + 1) % list.size()
		_bgm_track_index[d] = next_idx
		_assign_bgm_stream(d, true)
	else:
		_assign_bgm_stream(d, false)
		if music_enabled:
			_try_start_bgm()


func _on_bgm_finished() -> void:
	if not is_inside_tree() or not music_enabled:
		return
	var list := _get_playlist(current_bgm_difficulty)
	if list.is_empty():
		return
	if list.size() > 1:
		var next_idx := (int(_bgm_track_index.get(current_bgm_difficulty, 0)) + 1) % list.size()
		_bgm_track_index[current_bgm_difficulty] = next_idx
		_bgm_player.stream = list[next_idx]
	_bgm_player.play()


func apply_audio_settings(p_sfx_enabled: bool, p_music_enabled: bool) -> void:
	sfx_enabled = p_sfx_enabled
	music_enabled = p_music_enabled
	if not music_enabled:
		if _bgm_player != null and _bgm_player.playing:
			_bgm_player.stop()
	else:
		_assign_bgm_stream(current_bgm_difficulty, false)
		_try_start_bgm()


func is_all_muted() -> bool:
	return not sfx_enabled and not music_enabled


func toggle_mute() -> bool:
	if is_all_muted():
		GameState.set_sfx_enabled(true)
		GameState.set_music_enabled(true)
	else:
		GameState.set_sfx_enabled(false)
		GameState.set_music_enabled(false)
	return is_all_muted()


func _deferred_start_bgm() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_try_start_bgm()


func _input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		or event is InputEventScreenTouch
		or event is InputEventKey
	) and event.is_pressed():
		_try_start_bgm()


func _try_start_bgm() -> void:
	if not music_enabled or _bgm_player == null or _bgm_player.stream == null:
		return
	if not _bgm_player.playing:
		_bgm_player.play()
		_bgm_started_once = true


func _load_sfx(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var stream: Resource = load(path)
		if stream is AudioStream:
			_sfx_streams[key] = stream


func play_sfx(
	key: String,
	volume_db: float = -2.0,
	pitch_variance: float = 0.08,
	pitch_center: float = 1.0
) -> void:
	if not sfx_enabled or not _sfx_streams.has(key):
		return
	var player := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = _sfx_streams[key]
	player.volume_db = volume_db
	var p := pitch_center * randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	player.pitch_scale = clampf(p, 0.5, 2.0)
	player.play()


func play_sfx_throttled(
	key: String,
	min_interval_sec: float,
	volume_db: float = -2.0,
	pitch_variance: float = 0.08,
	pitch_center: float = 1.0,
	throttle_group: String = ""
) -> bool:
	if not sfx_enabled or not _sfx_streams.has(key):
		return false
	var group_key := throttle_group if not throttle_group.is_empty() else key
	var now := Time.get_ticks_msec() * 0.001
	var last_time := float(_sfx_last_played.get(group_key, -999.0))
	if (now - last_time) < min_interval_sec:
		return false
	_sfx_last_played[group_key] = now
	play_sfx(key, volume_db, pitch_variance, pitch_center)
	return true

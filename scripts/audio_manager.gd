extends Node

var sfx_enabled: bool = true
var music_enabled: bool = true
var current_bgm_difficulty: String = "normal"

var _bgm_player: AudioStreamPlayer
var _bgm_streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _sfx_streams: Dictionary = {}
var _bgm_started_once: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.autoplay = false
	_bgm_player.volume_db = -10.0
	add_child(_bgm_player)

	_load_bgm("easy", "res://assets/audio/bgm_easy_chill.mp3")
	_load_bgm("normal", "res://assets/audio/bgm_mosquito_hunt.mp3")
	_load_bgm("hard", "res://assets/audio/bgm_hard_intense.mp3")
	_load_bgm("time_attack", "res://assets/audio/bgm_time_attack.mp3")

	for i in range(8):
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
	_load_sfx("egg_pop", "res://assets/audio/egg_pop.wav")
	_load_sfx("egg_hatch", "res://assets/audio/egg_hatch.wav")

	if GameState != null:
		sfx_enabled = GameState.sfx_enabled
		music_enabled = GameState.music_enabled
		current_bgm_difficulty = GameState.difficulty

	_assign_bgm_stream(current_bgm_difficulty)
	_deferred_start_bgm()


func _load_bgm(diff: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var bgm: Resource = load(path)
		if bgm is AudioStream:
			if bgm is AudioStreamMP3:
				(bgm as AudioStreamMP3).loop = true
			_bgm_streams[diff] = bgm


func _assign_bgm_stream(diff: String) -> void:
	if _bgm_player == null:
		return
	var target: AudioStream = _bgm_streams.get(diff, _bgm_streams.get("normal", null))
	if target != null and _bgm_player.stream != target:
		var was_playing := _bgm_player.playing
		_bgm_player.stop()
		_bgm_player.stream = target
		if music_enabled and (was_playing or _bgm_started_once):
			_bgm_player.play()


func set_bgm_for_difficulty(diff: String) -> void:
	current_bgm_difficulty = diff
	_assign_bgm_stream(diff)
	if music_enabled:
		_try_start_bgm()


func apply_audio_settings(p_sfx_enabled: bool, p_music_enabled: bool) -> void:
	sfx_enabled = p_sfx_enabled
	music_enabled = p_music_enabled
	if not music_enabled:
		if _bgm_player != null and _bgm_player.playing:
			_bgm_player.stop()
	else:
		_assign_bgm_stream(current_bgm_difficulty)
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


func play_sfx(key: String, volume_db: float = -2.0, pitch_variance: float = 0.08) -> void:
	if not sfx_enabled or not _sfx_streams.has(key):
		return
	var player := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = _sfx_streams[key]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	player.play()

extends Node2D
class_name CannonSprite

@export var display_height_px: float = 168.0
@export var recoil_distance_px: float = 40.0
@export var recoil_duration: float = 0.17

var _base_scale: Vector2 = Vector2.ONE
var _recoil_tween: Tween
var _muzzle_flash_timer: float = 0.0
var _muzzle_flash_duration: float = 0.15
var _muzzle_flash_scale_peak: float = 0.62
var _sway_angle: float = 0.0
var _kick_angle: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var muzzle_puff: Sprite2D = $MuzzlePuff


func _ready() -> void:
	if sprite != null and sprite.texture != null:
		var tex_h := float(sprite.texture.get_height())
		if tex_h > 0.0:
			var s := display_height_px / tex_h
			_base_scale = Vector2(s, s)
			sprite.scale = _base_scale
	if muzzle_puff != null:
		muzzle_puff.visible = false


func _process(delta: float) -> void:
	_sway_angle = lerpf(_sway_angle, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_kick_angle = lerpf(_kick_angle, 0.0, clampf(delta * 18.0, 0.0, 1.0))
	rotation = _sway_angle + _kick_angle
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
		if muzzle_puff != null:
			var t := clampf(_muzzle_flash_timer / maxf(0.01, _muzzle_flash_duration), 0.0, 1.0)
			muzzle_puff.modulate.a = clampf(t * 1.35, 0.0, 1.0)
			var cur_scale := lerpf(_muzzle_flash_scale_peak * 1.15, _muzzle_flash_scale_peak * 0.48, 1.0 - t)
			muzzle_puff.scale = Vector2.ONE * cur_scale
			if _muzzle_flash_timer <= 0.0:
				muzzle_puff.visible = false


func apply_aim_sway(dyaw: float) -> void:
	_sway_angle = clampf(_sway_angle + dyaw * 0.45, -0.14, 0.14)


func fire_recoil(power: float = 1.0, flash_color: Color = Color(1.0, 0.95, 0.62, 1.0)) -> void:
	var p := clampf(power, 0.45, 1.65)
	if _recoil_tween != null and _recoil_tween.is_valid():
		_recoil_tween.kill()

	_kick_angle = randf_range(-0.075, 0.075) * p

	if muzzle_puff != null:
		muzzle_puff.visible = true
		muzzle_puff.rotation = randf() * TAU
		muzzle_puff.modulate = flash_color
		_muzzle_flash_duration = 0.12 + 0.05 * p
		_muzzle_flash_timer = _muzzle_flash_duration
		_muzzle_flash_scale_peak = 0.42 + 0.24 * p
		muzzle_puff.scale = Vector2.ONE * _muzzle_flash_scale_peak

	if sprite == null:
		return
	var kick_y := recoil_distance_px * p
	var squash_x := 1.0 + 0.19 * p
	var squash_y := maxf(0.68, 1.0 - 0.19 * p)
	sprite.position = Vector2(randf_range(-4.5, 4.5) * p, kick_y)
	sprite.scale = Vector2(_base_scale.x * squash_x, _base_scale.y * squash_y)
	sprite.modulate = Color(1.0 + 0.35 * p, 1.0 + 0.28 * p, 1.0 + 0.15 * p, 1.0)

	var dur := recoil_duration * lerpf(0.82, 1.18, clampf((p - 0.5) / 1.0, 0.0, 1.0))
	_recoil_tween = create_tween()
	_recoil_tween.set_parallel(true)
	_recoil_tween.tween_property(sprite, "position", Vector2.ZERO, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_recoil_tween.tween_property(sprite, "scale", _base_scale, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_recoil_tween.tween_property(sprite, "modulate", Color.WHITE, dur * 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

extends Node2D
class_name FloatingTextPopup

@onready var label: Label = $Label


func setup(text_str: String, color: Color, scale_mult: float = 1.0) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", GameState.get_display_font())
	label.text = text_str
	label.add_theme_color_override("font_color", color)

	scale = Vector2(0.65, 0.65) * scale_mult
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.08, 1.08) * scale_mult, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", position.y - 62.0, 0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.36).set_delay(0.32)
	tw.set_parallel(false)
	tw.tween_callback(queue_free)

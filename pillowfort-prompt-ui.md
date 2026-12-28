Please fix these two problems in the user interface. Apply the code exactly as given and change nothing else.

## 1. "Too dark" notice, `scripts/game_arena.gd`

The label wraps its text, but has no minimum width. Therefore, it shrinks to one letter per line and covers the crosshair as a vertical stripe over the whole screen. It also has no sizes for phones, and is hidden behind the box with the instructions in the tutorial.

**A.** Find:
```gdscript
	hint_label.add_theme_font_override("font", body_font)
```
Replace with:
```gdscript
	hint_label.add_theme_font_override("font", body_font)
	_layout_darkness_banner()
```

**B.** Find:
```gdscript
		darkness_label.text = GameState.tr_text("ar_too_dark_notice")
```
Replace with:
```gdscript
		darkness_label.text = GameState.tr_text("ar_too_dark_notice")
		_layout_darkness_banner()
```

Add this function after `_apply_hud_styling`:
```gdscript
## A label that wraps its text needs a minimum width, otherwise it shrinks to one letter per line.
func _layout_darkness_banner() -> void:
	var vp := get_viewport_rect().size
	var mode := GameState.get_ui_layout_mode(vp)
	var font_size := 18
	var text_width := 620.0
	var top := 66
	if mode == GameState.UI_MODE_PORTRAIT:
		font_size = 40
		text_width = clampf(vp.x - 240.0, 480.0, 960.0)
		top = 424 if _paranoia_enabled else 302
		_set_style_metrics(_darkness_style, 28.0, 18.0, 4, 20)
	elif mode == GameState.UI_MODE_TOUCH_LANDSCAPE:
		font_size = 24
		text_width = clampf(vp.x - 320.0, 420.0, 820.0)
		top = 104
		_set_style_metrics(_darkness_style, 20.0, 10.0, 3, 14)
	else:
		_set_style_metrics(_darkness_style, 18.0, 8.0, 3, 12)
	if _is_tutorial:
		# Below the box with the instructions
		top = tutorial_anchor.get_theme_constant("margin_top") + int(tutorial_banner.size.y) + 14
	darkness_label.add_theme_font_override("font", GameState.get_body_font())
	darkness_label.add_theme_font_size_override("font_size", font_size)
	darkness_icon_label.add_theme_font_size_override("font_size", font_size + 4)
	darkness_label.custom_minimum_size = Vector2(text_width, 0.0)
	darkness_anchor.add_theme_constant_override("margin_top", top)
```

## 2. Settings button at the top right of the title screen, `scripts/title_screen.gd`

The button does nothing, because the invisible scroll area lies on top of it and catches every click and tap.

**C.** Find:
```gdscript
	settings_top_btn.pressed.connect(_on_settings_pressed)
```
Replace with:
```gdscript
	settings_top_btn.pressed.connect(_on_settings_pressed)
	top_bar.move_to_front() # Otherwise, the scroll area covers the button and catches all taps
```

## When done

Check that the project loads without script errors. Keep these fixes in later updates.

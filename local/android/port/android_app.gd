extends Node
## What a phone app needs in addition to the browser version: the back button, and a pause when
## the user switches to another app. Google Play also requires a link to the privacy policy in the app.

const TITLE := "res://scenes/title_screen.tscn"
const ARENA := "res://scenes/game_arena.tscn"
const GAME_OVER := "res://scenes/game_over.tscn"
const SETTINGS := "res://scenes/settings_screen.tscn"
const SETTINGS_BUTTON_ROW := ^"UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonRow"
const PRIVACY_URL := "https://andijakl.github.io/mosquito-hunter-ar/privacy.html"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back.call_deferred()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		var arena := _get_scene(ARENA)
		# The permission dialog also pauses the app, but there the round should simply go on
		if arena != null and not arena.camera_controller.is_requesting:
			arena._open_pause_menu()


func _get_scene(path: String) -> Node:
	var scene := get_tree().current_scene if is_inside_tree() else null
	return scene if scene != null and scene.scene_file_path == path else null


func _go_back() -> void:
	if _get_scene(TITLE) != null:
		get_tree().quit()
	elif _get_scene(GAME_OVER) != null:
		get_tree().change_scene_to_file(TITLE)
	elif _get_scene(ARENA) != null and _get_scene(ARENA)._is_paused:
		_get_scene(ARENA)._close_pause_menu()
	else:
		# The game already supports the escape key on all other screens
		for pressed in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_ESCAPE
			event.physical_keycode = KEY_ESCAPE
			event.pressed = pressed
			Input.parse_input_event(event)


func _on_node_added(node: Node) -> void:
	if node.scene_file_path == SETTINGS:
		node.ready.connect(_add_privacy_link.bind(node), CONNECT_ONE_SHOT)


func _add_privacy_link(settings: Node) -> void:
	var link := LinkButton.new()
	link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	link.add_theme_font_override("font", GameState.get_body_font())
	link.pressed.connect(func() -> void: OS.shell_open(PRIVACY_URL))
	var refresh := func() -> void:
		var portrait: bool = GameState.get_ui_layout_mode(link.get_viewport_rect().size) == GameState.UI_MODE_PORTRAIT
		link.text = "Privacy policy" if GameState.language == "en" else "Datenschutzerklärung"
		link.add_theme_font_size_override("font_size", 38 if portrait else 24)
	settings.get_node(SETTINGS_BUTTON_ROW).add_sibling(link)
	refresh.call()
	GameState.settings_changed.connect(refresh)
	get_viewport().size_changed.connect(refresh)
	link.tree_exiting.connect(func() -> void:
		GameState.settings_changed.disconnect(refresh)
		get_viewport().size_changed.disconnect(refresh)
	)

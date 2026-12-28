extends Node
## Replaces pillowfort/storage.gd in the Android app: same functions, but the data is stored in a
## file on the phone. See the original for the description of the functions.

const FILE := "user://storage.json"

var _data: Dictionary = {}
var _auto_save: Dictionary = {} # Id -> [callback, options, seconds since the last save]
var _next_id: int = 1


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for path: String in [FILE, FILE + ".bak"]:
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_data = parsed
				return


func get_value(key: String, default_value: Variant = null) -> Dictionary:
	var value: Variant = _data.get(key, default_value)
	return _ok(value.duplicate(true) if value is Dictionary or value is Array else value)


func set_value(key: String, value: Variant) -> Dictionary:
	_put(key, value)
	return _ok(value) if _write() else _failed()


func delete_key(key: String) -> Dictionary:
	_data.erase(key)
	return _ok(null) if _write() else _failed()


func clear() -> Dictionary:
	_data.clear()
	return _ok(null) if _write() else _failed()


func keys() -> Dictionary:
	return _ok(_data.keys())


func on_auto_save(callback: Callable, options: Dictionary = {}) -> Callable:
	var id := _next_id
	_next_id += 1
	_auto_save[id] = [callback, options, 0.0]
	return func() -> void: _auto_save.erase(id)


func _process(delta: float) -> void:
	for id: int in _auto_save.keys():
		var entry: Array = _auto_save[id]
		var interval := float(entry[1].get("intervalMs", 10000)) * 0.001
		entry[2] += delta
		if interval > 0.0 and entry[2] >= maxf(1.0, interval):
			entry[2] = 0.0
			_run_auto_save(entry, "interval")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		for entry: Array in _auto_save.values():
			_run_auto_save(entry, "hide")


func _run_auto_save(entry: Array, reason: String) -> void:
	var callback: Callable = entry[0]
	if not callback.is_valid():
		return
	var payload: Variant = callback.call(reason)
	if payload == null:
		return
	var before := JSON.stringify(_data)
	if entry[1].has("key"):
		_put(entry[1]["key"], payload)
	elif payload is Dictionary:
		for key: String in payload:
			_put(key, payload[key])
	if JSON.stringify(_data) != before:
		_write()


## Converted to JSON and back, so that the game gets the same data types as in the browser.
func _put(key: String, value: Variant) -> void:
	_data[key] = JSON.parse_string(JSON.stringify(value))


## The previous file is kept until the new one is complete, in case the app is closed while saving.
func _write() -> bool:
	var file := FileAccess.open(FILE + ".tmp", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(_data)):
		return false
	file.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists(FILE.get_file()):
		dir.rename(FILE.get_file(), FILE.get_file() + ".bak")
	return dir.rename(FILE.get_file() + ".tmp", FILE.get_file()) == OK


func _ok(value: Variant) -> Dictionary:
	return {"ok": true, "data": value, "error": ""}


func _failed() -> Dictionary:
	return {"ok": false, "data": null, "error": "Could not write " + FILE}

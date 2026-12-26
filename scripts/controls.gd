class_name Controls
extends RefCounted
## Input map. Actions are registered in code so project.godot stays simple.
## Keybinds come from the Settings autoload when available.

static var capture_mouse := true

const DEFAULT_KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"crouch": [KEY_CTRL, KEY_C],
	"reload": [KEY_R],
	"weapon_1": [KEY_1],
	"weapon_2": [KEY_2],
	"weapon_3": [KEY_3],
	"weapon_next": [KEY_Q],
	"shop": [KEY_B],
	"grenade": [KEY_G],
}

const MOUSE := {
	"shoot": MOUSE_BUTTON_LEFT,
	"aim": MOUSE_BUTTON_RIGHT,
}

static func _settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and tree.root.has_node("Settings"):
		return tree.root.get_node("Settings")
	return null

static func _keys() -> Dictionary:
	var s := _settings()
	if s != null and not s.keybinds.is_empty():
		return s.keybinds
	return DEFAULT_KEYS

static func setup() -> void:
	if InputMap.has_action("move_forward"):
		# Re-apply in case settings changed.
		for action in _keys():
			if InputMap.has_action(action):
				InputMap.action_erase_events(action)
			else:
				InputMap.add_action(action)
			for key in _keys()[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = key
				InputMap.action_add_event(action, ev)
		return
	for action in _keys():
		InputMap.add_action(action)
		for key in _keys()[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	for action in MOUSE:
		InputMap.add_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE[action]
		InputMap.action_add_event(action, mb)

static func apply_keybinds() -> void:
	for action in _keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		else:
			InputMap.action_erase_events(action)
		for key in _keys()[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)

static func rebind(action: String, keys: Array) -> void:
	if Engine.has_singleton("Settings"):
		var s = Engine.get_singleton("Settings")
		s.keybinds[action] = keys
		s.save_settings()
	apply_keybinds()
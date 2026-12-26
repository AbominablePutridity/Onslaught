extends Node
## Persistent game settings: mouse sensitivity, keybinds, map, bot count, rounds.

const SAVE_PATH := "user://settings.cfg"
const DEFAULT_MOUSE_SENS := 0.0022

var mouse_sensitivity: float = DEFAULT_MOUSE_SENS
var keybinds: Dictionary = {}
var map_name: String = "map_dust_outpost"
var bot_count: int = 5
var rounds: int = 3
var mode: String = "deathmatch"
var score_limit: int = 20

const MAPS := ["map_dust_outpost"]
const DEFAULT_KEYBINDS := {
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

func _ready() -> void:
	keybinds = DEFAULT_KEYBINDS.duplicate(true)
	load_settings()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	mouse_sensitivity = float(cfg.get_value("game", "mouse_sensitivity", mouse_sensitivity))
	map_name = str(cfg.get_value("game", "map", map_name))
	bot_count = int(cfg.get_value("game", "bot_count", bot_count))
	rounds = int(cfg.get_value("game", "rounds", rounds))
	mode = str(cfg.get_value("game", "mode", mode))
	score_limit = int(cfg.get_value("game", "score_limit", score_limit))
	var kb = cfg.get_value("controls", "keybinds", null)
	if kb is Dictionary:
		for k in kb:
			keybinds[k] = kb[k]

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("game", "map", map_name)
	cfg.set_value("game", "bot_count", bot_count)
	cfg.set_value("game", "rounds", rounds)
	cfg.set_value("game", "mode", mode)
	cfg.set_value("game", "score_limit", score_limit)
	cfg.set_value("controls", "keybinds", keybinds)
	cfg.save(SAVE_PATH)
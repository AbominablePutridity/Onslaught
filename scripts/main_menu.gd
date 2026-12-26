extends Control
## Main menu: play, settings (mouse sensitivity, keybinds, map, bots, rounds), quit.

var _sens_slider: HSlider
var _bot_spin: SpinBox
var _round_spin: SpinBox
var _score_spin: SpinBox
var _map_opt: OptionButton
var _mode_opt: OptionButton
var _key_buttons: Dictionary = {}
var _capturing: String = ""

func _ready() -> void:
	Controls.setup()
	_build_ui()
	_load_into_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.13, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -360
	center.offset_right = 360
	center.offset_top = -300
	center.offset_bottom = 300
	center.add_theme_constant_override("separation", 10)
	add_child(center)

	var title := Label.new()
	title.text = "ONSLAUGHT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	center.add_child(title)

	var play := Button.new()
	play.text = "Играть"
	play.custom_minimum_size = Vector2(320, 48)
	play.pressed.connect(_on_play)
	center.add_child(play)

	# Settings section
	var settings_title := Label.new()
	settings_title.text = "Настройки"
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_title.add_theme_font_size_override("font_size", 24)
	center.add_child(settings_title)

	# Mouse sensitivity
	var sens_row := HBoxContainer.new()
	var sens_lbl := Label.new()
	sens_lbl.text = "Чувствительность мыши"
	sens_lbl.custom_minimum_size = Vector2(240, 0)
	sens_row.add_child(sens_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0005
	_sens_slider.max_value = 0.006
	_sens_slider.step = 0.0001
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_row.add_child(_sens_slider)
	center.add_child(sens_row)

	# Map selection
	var map_row := HBoxContainer.new()
	var map_lbl := Label.new()
	map_lbl.text = "Локация"
	map_lbl.custom_minimum_size = Vector2(240, 0)
	map_row.add_child(map_lbl)
	_map_opt = OptionButton.new()
	for m in Settings.MAPS:
		_map_opt.add_item(m)
	_map_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_row.add_child(_map_opt)
	center.add_child(map_row)

	# Bot count
	var bot_row := HBoxContainer.new()
	var bot_lbl := Label.new()
	bot_lbl.text = "Количество ботов"
	bot_lbl.custom_minimum_size = Vector2(240, 0)
	bot_row.add_child(bot_lbl)
	_bot_spin = SpinBox.new()
	_bot_spin.min_value = 1
	_bot_spin.max_value = 8
	_bot_spin.step = 1
	_bot_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_row.add_child(_bot_spin)
	center.add_child(bot_row)

	# Mode
	var mode_row := HBoxContainer.new()
	var mode_lbl := Label.new()
	mode_lbl.text = "Режим"
	mode_lbl.custom_minimum_size = Vector2(240, 0)
	mode_row.add_child(mode_lbl)
	_mode_opt = OptionButton.new()
	_mode_opt.add_item("Детматч")
	_mode_opt.add_item("Напарники")
	_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(_mode_opt)
	center.add_child(mode_row)

	# Score limit
	var score_row := HBoxContainer.new()
	var score_lbl := Label.new()
	score_lbl.text = "Лимит очков"
	score_lbl.custom_minimum_size = Vector2(240, 0)
	score_row.add_child(score_lbl)
	_score_spin = SpinBox.new()
	_score_spin.min_value = 5
	_score_spin.max_value = 100
	_score_spin.step = 5
	_score_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_row.add_child(_score_spin)
	center.add_child(score_row)

	# Rounds
	var round_row := HBoxContainer.new()
	var round_lbl := Label.new()
	round_lbl.text = "Количество раундов"
	round_lbl.custom_minimum_size = Vector2(240, 0)
	round_row.add_child(round_lbl)
	_round_spin = SpinBox.new()
	_round_spin.min_value = 1
	_round_spin.max_value = 10
	_round_spin.step = 1
	_round_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	round_row.add_child(_round_spin)
	center.add_child(round_row)

	# Keybinds
	var kb_title := Label.new()
	kb_title.text = "Клавиши"
	kb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kb_title.add_theme_font_size_override("font_size", 20)
	center.add_child(kb_title)

	for action in Controls.DEFAULT_KEYS:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = action
		lbl.custom_minimum_size = Vector2(240, 0)
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 30)
		btn.pressed.connect(_on_keybind_pressed.bind(action, btn))
		row.add_child(btn)
		_key_buttons[action] = btn
		center.add_child(row)

	var save := Button.new()
	save.text = "Сохранить"
	save.custom_minimum_size = Vector2(320, 44)
	save.pressed.connect(_on_save)
	center.add_child(save)

	var quit := Button.new()
	quit.text = "Выход"
	quit.custom_minimum_size = Vector2(320, 44)
	quit.pressed.connect(func(): get_tree().quit())
	center.add_child(quit)

	set_process_unhandled_input(true)

func _load_into_ui() -> void:
	_sens_slider.value = Settings.mouse_sensitivity
	var idx := Settings.MAPS.find(Settings.map_name)
	if idx < 0:
		idx = 0
	_map_opt.selected = idx
	_bot_spin.value = Settings.bot_count
	_round_spin.value = Settings.rounds
	_score_spin.value = Settings.score_limit
	_mode_opt.selected = 0 if Settings.mode == "deathmatch" else 1
	_refresh_key_buttons()

func _refresh_key_buttons() -> void:
	for action in _key_buttons:
		var btn: Button = _key_buttons[action]
		var keys: Array = Settings.keybinds.get(action, [])
		btn.text = _key_name(keys[0]) if not keys.is_empty() else "—"

func _key_name(code: int) -> String:
	return OS.get_keycode_string(code)

func _on_keybind_pressed(action: String, btn: Button) -> void:
	_capturing = action
	btn.text = "Нажмите клавишу..."

func _unhandled_input(event: InputEvent) -> void:
	if _capturing == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var keys := [event.physical_keycode]
		Settings.keybinds[_capturing] = keys
		_capturing = ""
		_refresh_key_buttons()

func _on_save() -> void:
	Settings.mouse_sensitivity = float(_sens_slider.value)
	Settings.map_name = Settings.MAPS[_map_opt.selected]
	Settings.bot_count = int(_bot_spin.value)
	Settings.rounds = int(_round_spin.value)
	Settings.score_limit = int(_score_spin.value)
	Settings.mode = "deathmatch" if _mode_opt.selected == 0 else "team"
	Settings.save_settings()
	Controls.apply_keybinds()

func _on_play() -> void:
	_on_save()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
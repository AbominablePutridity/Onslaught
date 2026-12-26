extends Node3D
## Main scene: player, enemy soldiers, pickups, shop, HUD, scoring.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BLUE_SPAWN_INDEX := 5
const RED_SPAWN_INDICES := [0, 1, 2, 3, 4, 5, 6, 7]
const ROUND_BREAK_TIME := 5.0
const BUY_TIME := 10.0

## Listens for Esc while the tree is paused on the tournament table.
class EscToMenu extends Node:
	var cb: Callable
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			cb.call()

var player: CharacterBody3D
var layout: Dictionary
var pause_menu: PauseMenu
var effects: Node3D
var pickups: Pickups
var shop: Shop
var hud: Hud

var mode := "deathmatch"
var score_limit := 20
var red_score := 0
var blue_score := 0
var match_over := false
var _spectating := false
var _spectate_idx := 0
var _result_label: Label
var _scoreboard_canvas: CanvasLayer = null
var _seen_label: Label = null
var _seen_canvas: CanvasLayer = null
var _blue_bots: Array = []
var _red_bots: Array = []
var _round_over := false
var _round_end_t := 0.0
var _buy_active := false
var _buy_t := 0.0
var _team_rounds_total := 3

func _ready() -> void:
	Controls.setup()
	layout = Level.load_layout()
	effects = Node3D.new()
	effects.name = "Effects"
	add_child(effects)

	var s := _settings()
	if s != null:
		mode = str(s.mode)
		score_limit = int(s.score_limit)
		_team_rounds_total = maxi(1, int(s.rounds))

	var dm_spawns: Array = []
	if mode == "deathmatch":
		var _rng := RandomNumberGenerator.new()
		_rng.randomize()
		dm_spawns = layout.get("blue_spawns", []).duplicate() + layout.get("red_spawns", []).duplicate()
		dm_spawns.shuffle()

	player = PLAYER_SCENE.instantiate()
	add_child(player)
	var used_spawns: Array = []
	var ppos: Vector3
	if mode == "deathmatch":
		ppos = _random_spawn_pos(used_spawns)
		used_spawns.append(ppos)
	else:
		var sp0: Dictionary = layout.get("blue_spawns", [])[BLUE_SPAWN_INDEX]
		ppos = _spawn_pos(sp0)
		player.rotation.y = deg_to_rad(float(sp0.get("rotation_y_deg", 0.0)))
	player.global_position = ppos
	if mode == "deathmatch":
		player.rotation.y = randf() * TAU
	player.set_effects_parent(effects)
	player._spawn_xf = player.global_transform
	player.died.connect(_on_player_died)
	var bot_count := 5
	if s != null:
		bot_count = int(s.bot_count)
	var _bot_idx := 0
	var reds: Array = layout.get("red_spawns", [])
	var blues: Array = layout.get("blue_spawns", [])

	if mode == "team":
		# team size = bot_count; the player takes one slot of the blue team
		var team_size := maxi(1, bot_count)
		var red_n := team_size
		var blue_n := team_size - 1
		# blue teammates
		var bi := 0
		var spawned := 0
		for idx in range(blues.size()):
			if spawned >= blue_n:
				break
			if idx == BLUE_SPAWN_INDEX:
				continue
			spawned += 1
			var bsp: Dictionary = blues[idx]
			var e := Enemy.new()
			e.team = "blue"
			e.bot_name = "Бот %d" % (_bot_idx + 1)
			_bot_idx += 1
			e.ffa = false
			e.respawn_enabled = false
			add_child(e)
			e.global_position = _spawn_pos(bsp)
			e.rotation.y = deg_to_rad(float(bsp.get("rotation_y_deg", 0.0)))
			e._spawn_xf = e.global_transform
			e._has_spawn = true
			_blue_bots.append(e)
		# red enemies
		spawned = 0
		for idx in RED_SPAWN_INDICES:
			if spawned >= red_n:
				break
			if idx >= reds.size():
				continue
			spawned += 1
			var rsp: Dictionary = reds[idx]
			var e := Enemy.new()
			e.team = "red"
			e.bot_name = "Бот %d" % (_bot_idx + 1)
			_bot_idx += 1
			e.ffa = (mode == "deathmatch")
			e.respawn_enabled = false
			add_child(e)
			e.global_position = _spawn_pos(rsp)
			e.rotation.y = deg_to_rad(float(rsp.get("rotation_y_deg", 0.0)))
			e._spawn_xf = e.global_transform
			e._has_spawn = true
			_red_bots.append(e)
	else:
		# deathmatch: all bots red enemies, spread across map
		var spawned := 0
		while spawned < bot_count:
			spawned += 1
			var e := Enemy.new()
			e.team = "red"
			e.bot_name = "Бот %d" % (_bot_idx + 1)
			_bot_idx += 1
			e.ffa = (mode == "deathmatch")
			add_child(e)
			var rpos := _random_spawn_pos(used_spawns)
			used_spawns.append(rpos)
			e.global_position = rpos
			e.rotation.y = randf() * TAU
			e._spawn_xf = e.global_transform
			e._has_spawn = true
			_red_bots.append(e)

	pickups = Pickups.new()
	pickups.name = "Pickups"
	add_child(pickups)
	pickups.spawn_all(layout)
	player.set_pickups(pickups)

	shop = Shop.new()
	shop.name = "Shop"
	add_child(shop)
	shop.bind(player)
	player.set_shop(shop)

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.to_main_menu.connect(_on_to_main_menu)
	player.set_pause_menu(pause_menu)

	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	_update_score_ui()
	# "seen by enemy" indicator
	_seen_canvas = CanvasLayer.new()
	_seen_canvas.layer = 45
	add_child(_seen_canvas)
	_seen_label = Label.new()
	_seen_label.text = ""
	_seen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seen_label.add_theme_font_size_override("font_size", 22)
	_seen_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_seen_label.offset_top = 8
	_seen_canvas.add_child(_seen_label)

	# result label
	_result_label = Label.new()
	_result_label.text = ""
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 36)
	_result_label.visible = false
	var canvas := CanvasLayer.new()
	canvas.layer = 50
	add_child(canvas)
	canvas.add_child(_result_label)
	_result_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	# connect enemy deaths
	for e in _red_bots + _blue_bots:
		e.died.connect(_on_enemy_died.bind(e))
	# team mode: buy time before the first round
	_start_buy_phase()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_TAB:
		if event.pressed and not event.echo:
			_show_scoreboard(true)
		elif not event.pressed:
			_show_scoreboard(false)
		return
	if _spectating and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			_spectate_idx = (_spectate_idx + 1) % max(1, _alive_blue_bots().size())
		elif event.keycode == KEY_E:
			var n := _alive_blue_bots().size()
			_spectate_idx = (_spectate_idx - 1 + n) % max(1, n)
		return
	if match_over and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_to_main_menu()

func _alive_blue_bots() -> Array:
	var out: Array = []
	for e in _blue_bots:
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	return out

func _process(delta: float) -> void:
	if _spectating:
		var alive := _alive_blue_bots()
		if alive.is_empty():
			_spectating = false
			player._respawn_t = 99999.0
			return
		var idx := clampi(_spectate_idx, 0, alive.size() - 1)
		var bot: Enemy = alive[idx]
		# hide the dead player's model and viewmodel: only the follow camera stays
		if player._body != null:
			player._body.visible = false
		if player._vm != null:
			player._vm.visible = false
		# third-person spectate camera with wall collision
		if player._head != null:
			player._head.position = Vector3(0.0, player.STAND_EYE, 0.0)
			player._head.rotation = Vector3.ZERO
		var desired_cam := bot.global_position + Vector3(0.0, 2.8, -4.0)
		var anchor := bot.global_position + Vector3(0.0, 1.6, 0.0)
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(anchor, desired_cam, 1)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			desired_cam = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.35
		player.global_position = desired_cam - Vector3(0.0, player.STAND_EYE, 0.0)
		# aim the camera from its real position at the spectated teammate
		var look_dir := (bot.global_position + Vector3(0.0, 1.2, 0.0) - desired_cam).normalized()
		var yaw := atan2(-look_dir.x, -look_dir.z)
		var pitch := asin(clampf(look_dir.y, -1.0, 1.0))
		player.rotation = Vector3(0.0, yaw, 0.0)
		player._pitch = pitch
		if player._head != null:
			player._head.rotation = Vector3(pitch, 0.0, 0.0)
	if mode == "team" and not match_over and _round_end_t > 0.0:
		_round_end_t -= delta
		if _round_end_t <= 0.0:
			_start_new_team_round()
	if _buy_active:
		_buy_t = maxf(0.0, _buy_t - delta)
		if _result_label != null:
			_result_label.text = "ЗАКУПКА: %d с" % int(ceil(_buy_t))
		if _buy_t <= 0.0 or (shop != null and not shop.is_open()):
			_end_buy_phase()
	if match_over:
		return
	# update "seen by enemy" indicator
	var seen := false
	if player != null and is_instance_valid(player) and not player.dead:
		for e in _red_bots + _blue_bots:
			var enemy := e as Enemy
			if enemy == null or not is_instance_valid(enemy) or enemy.dead:
				continue
			var d: float = enemy.global_position.distance_to(player.global_position)
			if enemy._sees_target(player, d):
				seen = true
				break
	if _seen_label != null:
		if seen:
			_seen_label.text = "Враг видит вас"
			_seen_label.modulate = Color(1.0, 0.2, 0.2)
		else:
			_seen_label.text = "Вас не видят"
			_seen_label.modulate = Color(0.3, 1.0, 0.3)

func _on_enemy_died(killer: Object, hit_group: String, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	# killfeed text
	var killer_name := "Неизвестно"
	if killer == player:
		killer_name = "Игрок"
	elif killer is Enemy and is_instance_valid(killer):
		killer_name = (killer as Enemy).bot_name
	var loc := "в голову" if hit_group == "head" else "в тело"
	if match_over:
		return
	if mode == "team":
		# team mode: kills do not give match points, only round wins do
		if killer == player:
			player.on_enemy_killed()
		elif killer is Enemy and is_instance_valid(killer):
			(killer as Enemy).kills += 1
		if player != null and player.has_method("notice"):
			player.notice.emit("%s убил %s (%s)" % [killer_name, enemy.bot_name, loc])
		if not _round_over:
			_check_team_round()
		return
	if killer == player:
		# player kill
		player.on_enemy_killed()
		blue_score += 1
		_update_score_ui()
		_update_player_score_ui()
		if blue_score >= score_limit:
			_end_match("Игрок победил")
	elif killer is Enemy and is_instance_valid(killer):
		(killer as Enemy).kills += 1
		_update_score_ui()
		if (killer as Enemy).kills >= score_limit:
			_end_match("Победил " + (killer as Enemy).bot_name)
	if player != null and player.has_method("notice"):
		player.notice.emit("%s убил %s (%s)" % [killer_name, enemy.bot_name, loc])

func _on_player_died(killer: Object = null, _hit_group: String = "") -> void:
	if killer is Enemy and is_instance_valid(killer):
		if player != null and player.has_method("notice"):
			player.notice.emit("%s убил Игрока" % (killer as Enemy).bot_name)
	if mode == "team":
		# dead: only the camera stays; respawn only at the next round
		player._respawn_t = 99999.0
		player._death_cam = false
		if player._body != null:
			player._body.visible = false
		if player._vm != null:
			player._vm.visible = false
		if player._head != null:
			player._head.position = Vector3(0.0, player.STAND_EYE, 0.0)
			player._head.rotation = Vector3.ZERO
		if match_over or _round_over:
			return
		if killer is Enemy and is_instance_valid(killer):
			(killer as Enemy).kills += 1
		var alive := _alive_blue_bots()
		_spectating = not alive.is_empty()
		_spectate_idx = 0
		_check_team_round()
		return
	if match_over:
		return
	if killer is Enemy:
		(killer as Enemy).kills += 1
		_update_score_ui()
		if (killer as Enemy).kills >= score_limit:
			_end_match("Победил " + (killer as Enemy).bot_name)
			return
	else:
		red_score += 1
		_update_score_ui()
		if red_score >= score_limit:
			_end_match("Красные победили")
			return

func _check_team_round() -> void:
	if mode != "team" or _round_over or match_over or _round_end_t > 0.0:
		return
	var red_alive := 0
	for e in _red_bots:
		if is_instance_valid(e) and not e.dead:
			red_alive += 1
	var blue_alive := 0
	for e in _blue_bots:
		if is_instance_valid(e) and not e.dead:
			blue_alive += 1
	var player_alive: bool = player != null and is_instance_valid(player) and not player.dead
	if red_alive == 0:
		blue_score += 1
		_update_score_ui()
		if blue_score + red_score >= _team_rounds_total:
			_end_team_match()
		else:
			_start_round_end("Синие победили раунд")
	elif blue_alive == 0 and not player_alive:
		red_score += 1
		_update_score_ui()
		if blue_score + red_score >= _team_rounds_total:
			_end_team_match()
		else:
			_start_round_end("Красные победили раунд")

func _end_team_match() -> void:
	if blue_score > red_score:
		_end_match("Синие победили")
	elif red_score > blue_score:
		_end_match("Красные победили")
	else:
		_end_match("Ничья")

func _start_round_end(text: String) -> void:
	_round_over = true
	_round_end_t = ROUND_BREAK_TIME
	for e in _red_bots + _blue_bots:
		if is_instance_valid(e):
			e.cease_fire = true
	# round result status stays on screen during the break
	var round_won := text.begins_with("Синие")
	_result_label.text = "РАУНД ВЫИГРАН" if round_won else "РАУНД ПРОИГРАН"
	_result_label.add_theme_font_size_override("font_size", 52)
	_result_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.4) if round_won else Color(1.0, 0.3, 0.25))
	_result_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_result_label.add_theme_constant_override("outline_size", 8)
	_result_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_result_label.offset_left = -500.0
	_result_label.offset_right = 500.0
	_result_label.offset_top = 20.0
	_result_label.offset_bottom = 100.0
	_result_label.visible = true
	if player != null and player.has_method("notice"):
		player.notice.emit("%s! Новый раунд через %d с" % [text, int(ROUND_BREAK_TIME)])

func _start_new_team_round() -> void:
	if _result_label != null:
		_result_label.visible = false
	_round_over = false
	_round_end_t = 0.0
	_spectating = false
	for e in _red_bots + _blue_bots:
		if is_instance_valid(e):
			e._respawn()
	if player != null and is_instance_valid(player):
		player._respawn()
	_update_score_ui()
	# buy time: bots wait, the shop opens; the player can close it to start at once
	_start_buy_phase()

func _start_buy_phase() -> void:
	if mode != "team" or match_over:
		return
	_buy_active = true
	_buy_t = BUY_TIME
	for e in _red_bots + _blue_bots:
		if is_instance_valid(e):
			e.frozen = true
			e.cease_fire = true
	if _result_label != null:
		_result_label.text = "ЗАКУПКА: %d с" % int(BUY_TIME)
		_result_label.add_theme_font_size_override("font_size", 52)
		_result_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
		_result_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		_result_label.add_theme_constant_override("outline_size", 8)
		_result_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_result_label.offset_left = -500.0
		_result_label.offset_right = 500.0
		_result_label.offset_top = 20.0
		_result_label.offset_bottom = 100.0
		_result_label.visible = true
	if shop != null and not shop.is_open():
		shop.open()

func _end_buy_phase() -> void:
	if not _buy_active:
		return
	_buy_active = false
	_buy_t = 0.0
	for e in _red_bots + _blue_bots:
		if is_instance_valid(e):
			e.frozen = false
			e.cease_fire = false
	if _result_label != null:
		_result_label.visible = false
	if shop != null and shop.is_open():
		shop.close()
	if player != null and player.has_method("notice"):
		player.notice.emit("Закупка окончена")

func on_enemy_killed_by_player() -> void:
	if match_over:
		return
	blue_score += 1
	_update_score_ui()
	if blue_score >= score_limit:
		_end_match("Синие победили")

func _update_player_score_ui() -> void:
	if hud != null:
		hud.set_match_score(blue_score, score_limit)

func _update_score_ui() -> void:
	if hud != null:
		if mode == "team":
			hud.set_team_score(blue_score, red_score, _team_rounds_total)
		else:
			hud.set_match_score(blue_score, score_limit)
	# show in notice
	if player != null and player.has_method("notice"):
		if mode == "team":
			player.notice.emit("Счёт  Синие %d : %d Красные" % [blue_score, red_score])
		else:
			player.notice.emit("Счёт  Игрок %d : %d (лимит %d)" % [blue_score, red_score, score_limit])

func _end_match(text: String) -> void:
	match_over = true
	# clear victory / defeat message
	var outcome := "НИЧЬЯ"
	var outcome_col := Color(1.0, 0.85, 0.3)
	if text == "Синие победили" or text == "Игрок победил":
		outcome = "ПОБЕДА"
		outcome_col = Color(0.35, 1.0, 0.4)
	elif text == "Красные победили" or text.begins_with("Победил "):
		outcome = "ПОРАЖЕНИЕ"
		outcome_col = Color(1.0, 0.3, 0.25)
	_result_label.text = outcome
	_result_label.add_theme_font_size_override("font_size", 52)
	_result_label.add_theme_color_override("font_color", outcome_col)
	_result_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_result_label.add_theme_constant_override("outline_size", 8)
	_result_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_result_label.offset_left = -500.0
	_result_label.offset_right = 500.0
	_result_label.offset_top = 20.0
	_result_label.offset_bottom = 100.0
	_result_label.visible = true
	# tournament table
	var canvas := CanvasLayer.new()
	canvas.layer = 60
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -220
	panel.offset_bottom = 300
	canvas.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)
	var title := Label.new()
	title.text = "Турнирная таблица"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)
	var sub := Label.new()
	sub.text = text
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)
	# gather
	var rows: Array = []
	if mode == "team":
		rows.append({"name": "Синие", "kills": blue_score})
		rows.append({"name": "Красные", "kills": red_score})
	else:
		rows.append({"name": "Игрок", "kills": blue_score})
		for e in _red_bots + _blue_bots:
			if is_instance_valid(e):
				rows.append({"name": e.bot_name, "kills": e.kills})
	rows.sort_custom(func(a, b): return a["kills"] > b["kills"])
	for r in rows:
		var lbl := Label.new()
		lbl.text = "%s — %d" % [r["name"], r["kills"]]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl)
	var hint := Label.new()
	hint.text = "Esc — в меню"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)
	# paused nodes do not get input: a separate always-processing node handles Esc
	var esc := EscToMenu.new()
	esc.cb = _on_to_main_menu
	esc.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(esc)
	get_tree().paused = true

func _on_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

static func _settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and tree.root.has_node("Settings"):
		return tree.root.get_node("Settings")
	return null

func _show_scoreboard(show: bool) -> void:
	if show:
		if _scoreboard_canvas != null:
			return
		_scoreboard_canvas = CanvasLayer.new()
		_scoreboard_canvas.layer = 55
		add_child(_scoreboard_canvas)
		var panel := PanelContainer.new()
		panel.set_anchors_preset(Control.PRESET_CENTER)
		panel.offset_left = -220
		panel.offset_right = 220
		panel.offset_top = -260
		panel.offset_bottom = 260
		_scoreboard_canvas.add_child(panel)
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		panel.add_child(vbox)
		var title := Label.new()
		title.text = "Табло"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		vbox.add_child(title)
		var rows: Array = []
		if mode == "team":
			rows.append({"name": "Синие", "kills": blue_score})
			rows.append({"name": "Красные", "kills": red_score})
		else:
			rows.append({"name": "Игрок", "kills": blue_score})
			for e in _red_bots + _blue_bots:
				if is_instance_valid(e):
					rows.append({"name": e.bot_name, "kills": e.kills})
		rows.sort_custom(func(a, b): return a["kills"] > b["kills"])
		for r in rows:
			var lbl := Label.new()
			lbl.text = "%s  %d" % [r["name"], r["kills"]]
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(lbl)
	else:
		if _scoreboard_canvas != null:
			_scoreboard_canvas.queue_free()
			_scoreboard_canvas = null

func _random_spawn_pos(used: Array) -> Vector3:
	var space := get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _i in range(60):
		var x := rng.randf_range(-20.0, 20.0)
		var z := rng.randf_range(-15.0, 15.0)
		var from := Vector3(x, 30.0, z)
		var to := Vector3(x, -5.0, z)
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		if hit.normal.y < 0.6:
			continue
		var pos := (hit.position as Vector3) + Vector3(0.0, 0.1, 0.0)
		var ok := true
		for u in used:
			if pos.distance_to(u) < 4.0:
				ok = false
				break
		if ok:
			return pos
	# fallback to spawn pads
	var pads: Array = layout.get("blue_spawns", []) + layout.get("red_spawns", [])
	if pads.size() > 0:
		var p: Dictionary = pads.pick_random()
		return _spawn_pos(p)
	return Vector3.ZERO

static func _spawn_pos(entry: Dictionary) -> Vector3:
	var p: Array = entry.get("position", [0.0, 0.0, 0.0])
	return Vector3(float(p[0]), float(p[1]) + 0.05, float(p[2]))                                                      
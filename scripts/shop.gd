class_name Shop
extends CanvasLayer
## Buy menu: weapons for kill points. B opens / closes it; while it is open the mouse is
## free and the player is frozen. Buying swaps the weapon into its slot (primary or
## secondary) with full ammo and takes it in hand.

const PANEL_SIZE := Vector2(980.0, 610.0)

var _player: Node = null
var _open := false
var _root: Control
var _points_label: Label
var _status: Label
var _rows: Dictionary = {}  # weapon id -> {button, note}


func _ready() -> void:
	layer = 20
	visible = false
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -PANEL_SIZE.x * 0.5
	panel.offset_right = PANEL_SIZE.x * 0.5
	panel.offset_top = -PANEL_SIZE.y * 0.5
	panel.offset_bottom = PANEL_SIZE.y * 0.5
	panel.add_theme_stylebox_override("panel", _box(Color(0.075, 0.085, 0.095, 0.97), Color(0.58, 0.52, 0.38), 2, 8))
	_root.add_child(panel)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 26)
	pad.add_theme_constant_override("margin_right", 26)
	pad.add_theme_constant_override("margin_top", 20)
	pad.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(pad)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	pad.add_child(vb)

	var header := HBoxContainer.new()
	vb.add_child(header)
	var title := Label.new()
	title.text = "МАГАЗИН ОРУЖИЯ"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	header.add_child(title)
	_points_label = Label.new()
	_points_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_points_label.add_theme_font_size_override("font_size", 20)
	_points_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	header.add_child(_points_label)

	var sub := Label.new()
	sub.text = "Покупка заменяет оружие в своей ячейке: основное (1) или пистолет/револьвер (2). За каждое убийство +%d очков." % 100
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.68, 0.7, 0.73))
	vb.add_child(sub)

	for id in Weapons.SHOP_LIST:
		vb.add_child(_make_row(id))

	var footer := HBoxContainer.new()
	vb.add_child(footer)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	footer.add_child(_status)
	var close_btn := Button.new()
	close_btn.text = "Закрыть (B)"
	close_btn.custom_minimum_size = Vector2(170, 40)
	close_btn.pressed.connect(close)
	footer.add_child(close_btn)


func bind(player: Node) -> void:
	_player = player


func is_open() -> bool:
	return _open


func open() -> void:
	if _open or _player == null:
		return
	_open = true
	visible = true
	_status.text = ""
	_refresh()
	_player.set_shop_open(true)


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if _player != null:
		_player.set_shop_open(false)


func _make_row(id: String) -> Control:
	var w: Dictionary = Weapons.DATA[id]
	var row_panel := PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", _box(Color(0.12, 0.13, 0.145, 0.95), Color(0.25, 0.27, 0.3), 1, 5))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	row_panel.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pad.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 1)
	row.add_child(left)
	var name_label := Label.new()
	name_label.text = "%s — %d очков" % [w["name"], int(w["price"])]
	name_label.add_theme_font_size_override("font_size", 21)
	name_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	left.add_child(name_label)
	var stats := Label.new()
	stats.text = _stats_line(w)
	stats.add_theme_font_size_override("font_size", 15)
	stats.add_theme_color_override("font_color", Color(0.78, 0.8, 0.84))
	left.add_child(stats)
	var note := Label.new()
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.62, 0.64, 0.68))
	left.add_child(note)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(190, 46)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(_on_buy.bind(id))
	row.add_child(btn)
	_rows[id] = {"button": btn, "note": note}
	return row_panel


static func _stats_line(w: Dictionary) -> String:
	var pellets := int(w["pellets"])
	var dmg := ("%d×%d" % [int(w["damage"]), pellets]) if pellets > 1 else str(int(w["damage"]))
	return "Урон %s   Темп %d выстр/мин   Магазин %d   Разброс %.1f°   Отдача %.1f" % [
		dmg, Weapons.rpm(w), int(w["magazine"]), float(w["spread_deg"]), float(w["recoil_pitch"])]


func _refresh() -> void:
	if _player == null:
		return
	_points_label.text = "Очки: %d    (+%d за убийство)" % [int(_player.points), int(_player.KILL_POINTS)]
	var slots: Array = _player.get_slots()
	for id in _rows:
		var w: Dictionary = Weapons.DATA[id]
		var price := int(w["price"])
		var sl := 0 if str(w["slot"]) == "primary" else 1
		var btn: Button = _rows[id]["button"]
		var note: Label = _rows[id]["note"]
		var cur_id: String = slots[sl]
		if cur_id == id:
			btn.text = "В наличии"
			btn.disabled = true
			note.text = "Уже у вас — выбрано в ячейке %d" % (sl + 1)
		else:
			btn.text = "Купить · %d" % price
			btn.disabled = int(_player.points) < price
			note.text = "%s · заменит %s" % [("Основное оружие" if sl == 0 else "Пистолет / револьвер"), Weapons.DATA[cur_id]["name"]]


func _on_buy(id: String) -> void:
	if _player == null or not _open:
		return
	var weapon_name: String = Weapons.DATA[id]["name"]
	if _player.buy_weapon(id):
		_status.text = "%s куплен и взят в руки" % weapon_name
	else:
		_status.text = "Не хватает очков на %s" % weapon_name
	_refresh()


static func _box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb

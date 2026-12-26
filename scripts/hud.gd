class_name Hud
extends CanvasLayer
## HUD: crosshair with hit marker, weapon + ammo, health / armor / points, notice line,
## controls hint.


class Crosshair extends Control:
	var flash := 0.0
	var kill := false
	var head := false

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(1.0, 1.0, 1.0, 0.8)
		var g := 5.0
		var l := 9.0
		draw_line(c + Vector2(g, 0), c + Vector2(g + l, 0), col, 2.0)
		draw_line(c - Vector2(g, 0), c - Vector2(g + l, 0), col, 2.0)
		draw_line(c + Vector2(0, g), c + Vector2(0, g + l), col, 2.0)
		draw_line(c - Vector2(0, g), c - Vector2(0, g + l), col, 2.0)
		if flash > 0.0:
			var fc := Color(1.0, 1.0, 1.0, flash)
			if kill:
				fc = Color(1.0, 0.2, 0.15, flash)
			elif head:
				fc = Color(1.0, 0.8, 0.2, flash)
			for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				draw_line(c + d * 7.0, c + d * 16.0, fc, 2.5)


const NOTICE_TIME := 2.0

const SCOPE_SHADER := """
shader_type canvas_item;
uniform float aspect = 1.7778;
uniform float radius = 0.46;
void fragment() {
	vec2 p = UV - vec2(0.5);
	p.x *= aspect;
	float d = length(p);
	if (d > radius + 0.012) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else if (d > radius) {
		COLOR = vec4(0.0, 0.0, 0.0, clamp((d - radius) / 0.012, 0.0, 1.0));
	} else {
		float a = 0.0;
		if (abs(p.y) < 0.0012 || abs(p.x) < 0.0012) a = 0.9;
		if (abs(p.y) < 0.0030 && d > radius * 0.7) a = 1.0;
		if (abs(p.x) < 0.0030 && d > radius * 0.7) a = 1.0;
		COLOR = vec4(0.0, 0.0, 0.0, a);
	}
}
"""

var _cross: Crosshair
var _scope: ColorRect
var _player: Node
var _ammo_label: Label
var _vitals_label: Label
var _notice_label: Label
var _hint_label: Label
var _score_label: Label
var _flash := 0.0
var _notice_t := 0.0


func _ready() -> void:
	layer = 10
	_scope = ColorRect.new()
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope.visible = false
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SCOPE_SHADER
	sm.shader = sh
	_scope.material = sm
	add_child(_scope)
	_scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cross = Crosshair.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cross)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_ammo_label = Label.new()
	_ammo_label.add_theme_font_size_override("font_size", 26)
	_ammo_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.94))
	_ammo_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_ammo_label.add_theme_constant_override("outline_size", 6)
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ammo_label)
	_ammo_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_label.offset_left = -520.0
	_ammo_label.offset_top = -100.0
	_ammo_label.offset_right = -28.0
	_ammo_label.offset_bottom = -20.0

	_vitals_label = Label.new()
	_vitals_label.add_theme_font_size_override("font_size", 21)
	_vitals_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.94))
	_vitals_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_vitals_label.add_theme_constant_override("outline_size", 6)
	_vitals_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vitals_label)
	_vitals_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_vitals_label.offset_left = 22.0
	_vitals_label.offset_top = -108.0
	_vitals_label.offset_right = 700.0
	_vitals_label.offset_bottom = -72.0

	_notice_label = Label.new()
	_notice_label.add_theme_font_size_override("font_size", 24)
	_notice_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6, 1.0))
	_notice_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_notice_label.add_theme_constant_override("outline_size", 6)
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_label.modulate.a = 0.0
	add_child(_notice_label)
	_notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notice_label.offset_left = -360.0
	_notice_label.offset_right = 360.0
	_notice_label.offset_top = 78.0
	_notice_label.offset_bottom = 116.0

	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 15)
	_hint_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.8))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))
	_hint_label.add_theme_constant_override("outline_size", 4)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.text = "WASD — бег   Ctrl — присед   Space — прыжок   ЛКМ — огонь   ПКМ — прицел (снайпер)   R — перезарядка   B — магазин   G — граната\n1 / 2 / 3 или колесо — оружие   Q — следующее   Esc — освободить курсор"
	add_child(_hint_label)
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint_label.offset_left = 22.0
	_hint_label.offset_top = -64.0
	_hint_label.offset_right = 1100.0
	_hint_label.offset_bottom = -14.0

	_score_label = Label.new()
	_score_label.add_theme_font_size_override("font_size", 22)
	_score_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5, 0.95))
	_score_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_score_label.add_theme_constant_override("outline_size", 6)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_score_label)
	_score_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_score_label.offset_left = -260.0
	_score_label.offset_right = -24.0
	_score_label.offset_top = -40.0
	_score_label.offset_bottom = 40.0
	_score_label.text = "Очки: 0 / 0"


func set_match_score(kills: int, limit: int) -> void:
	if _score_label != null:
		_score_label.text = "Очки: %d / %d" % [kills, limit]

func set_team_score(blue: int, red: int, total_rounds: int) -> void:
	if _score_label != null:
		_score_label.text = "Синие %d : %d Красные (раунды до %d)" % [blue, red, total_rounds]

func bind(player: Node) -> void:
	_player = player
	player.stats_changed.connect(_on_stats)
	player.hit_confirmed.connect(_on_hit)
	player.vitals_changed.connect(_on_vitals)
	player.notice.connect(_on_notice)
	var s: Array = player.get_stats()
	_on_stats(s[0], s[1], s[2])
	var v: Array = player.get_vitals()
	_on_vitals(v[0], v[1], v[2], v[3])


func _on_stats(title: String, ammo: String, reloading: bool) -> void:
	if reloading:
		ammo = "ПЕРЕЗАРЯДКА…"
	_ammo_label.text = "%s\n%s" % [title, ammo]


func _on_vitals(health: float, armor: float, points: int, grenades: int) -> void:
	_vitals_label.text = "Здоровье %d    Броня %d    Очки %d    Гранаты %d" % [int(round(health)), int(round(armor)), points, grenades]
	_vitals_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4, 0.95) if health <= 25.0 else Color(1.0, 1.0, 1.0, 0.94))


func _on_notice(text: String) -> void:
	_notice_label.text = text
	_notice_t = NOTICE_TIME


func _on_hit(kill: bool, head: bool) -> void:
	_flash = 1.0
	_cross.kill = kill
	_cross.head = head


func _process(delta: float) -> void:
	# sniper scope overlay follows the player aim state
	if _scope != null and _player != null and is_instance_valid(_player):
		var scoped: bool = _player.is_scoped()
		if scoped != _scope.visible:
			_scope.visible = scoped
			_cross.visible = not scoped
		if scoped:
			var sz := _scope.size
			if sz.y > 0.0:
				(_scope.material as ShaderMaterial).set_shader_parameter("aspect", sz.x / sz.y)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.5)
		_cross.flash = _flash
		_cross.queue_redraw()
	if _notice_t > 0.0:
		_notice_t = maxf(0.0, _notice_t - delta)
		_notice_label.modulate.a = clampf(_notice_t / 0.6, 0.0, 1.0)

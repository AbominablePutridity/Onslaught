class_name Dust
extends MeshInstance3D
## Brownish dust puff at a bullet impact on the map.

const LIFE := 0.45

static var _quad: QuadMesh
static var _mat: StandardMaterial3D
var _t := 0.0

static func spawn(parent: Node, pos: Vector3, normal: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1.0, 1.0)
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mat.albedo_color = Color(0.55, 0.45, 0.32, 0.7)
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := Dust.new()
	m.mesh = _quad
	m.material_override = _mat.duplicate()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = pos + normal * 0.04
	m.scale = Vector3.ONE * 0.25

func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / LIFE, 0.0, 1.0)
	scale = Vector3.ONE * (0.25 + 1.1 * k)
	var mat := material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color.a = (1.0 - k) * 0.7
	if _t >= LIFE:
		queue_free()
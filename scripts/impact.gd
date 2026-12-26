class_name Impact
extends MeshInstance3D
## Small gray billboard puff at a bullet hit point.

const LIFE := 0.12

static var _quad: QuadMesh
static var _mat: StandardMaterial3D
var _t := 0.0


static func spawn(parent: Node, pos: Vector3, normal: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(0.07, 0.07)
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mat.albedo_color = Color(0.8, 0.8, 0.8, 0.6)
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := Impact.new()
	m.mesh = _quad
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = pos + normal * 0.02
	m.scale = Vector3.ONE * 0.6


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / LIFE, 0.0, 1.0)
	scale = Vector3.ONE * (0.6 + 0.8 * k)
	transparency = k
	if _t >= LIFE:
		queue_free()

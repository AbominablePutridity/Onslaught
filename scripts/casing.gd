class_name Casing
extends MeshInstance3D
## Small brass casing ejected from the weapon on fire.

const LIFE := 1.4

static var _mesh: CylinderMesh
static var _mat: StandardMaterial3D
var _t := 0.0
var _vel := Vector3.ZERO
var _spin := Vector3.ZERO

static func spawn(parent: Node, from: Vector3, right: Vector3, back: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 0.004
		_mesh.bottom_radius = 0.004
		_mesh.height = 0.018
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.albedo_color = Color(0.78, 0.62, 0.28, 1.0)
		_mat.metallic = 0.6
		_mat.roughness = 0.35
	var c := Casing.new()
	c.mesh = _mesh
	c.material_override = _mat
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(c)
	c.global_position = from
	c._vel = right * randf_range(1.6, 2.4) + back * randf_range(0.6, 1.2) + Vector3(0, randf_range(1.8, 2.6), 0)
	c._spin = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))

func _process(delta: float) -> void:
	_t += delta
	_vel.y -= 9.8 * delta
	global_position += _vel * delta
	rotation += _spin * delta
	# Simple ground bounce.
	if global_position.y < 0.02:
		global_position.y = 0.02
		_vel.y = absf(_vel.y) * 0.35
		_vel.x *= 0.6
		_vel.z *= 0.6
		_spin *= 0.5
	var mat := material_override as StandardMaterial3D
	if mat != null:
		if _t > LIFE * 0.7:
			mat.albedo_color.a = clampf((LIFE - _t) / (LIFE * 0.3), 0.0, 1.0)
	if _t >= LIFE:
		queue_free()
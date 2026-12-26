class_name Tracer
extends MeshInstance3D
## Thin gray line that shows where a bullet ray went. Fades out quickly.

const LIFE := 0.085

static var _box: BoxMesh
static var _mat: StandardMaterial3D
var _t := 0.0


static func spawn(parent: Node, from: Vector3, to: Vector3, thickness := 0.018) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var d := to - from
	var length := d.length()
	if length < 0.05:
		return
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3(1.0, 1.0, 1.0)
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.albedo_color = Color(0.78, 0.78, 0.78, 0.55)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var z := d / length
	var ref := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT
	var x := ref.cross(z).normalized()
	var y := z.cross(x).normalized()
	var t := Tracer.new()
	t.mesh = _box
	t.material_override = _mat
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(t)
	t.global_transform = Transform3D(Basis(x * thickness, y * thickness, z * length), from + d * 0.5)


func _process(delta: float) -> void:
	_t += delta
	transparency = clampf(_t / LIFE, 0.0, 1.0)
	if _t >= LIFE:
		queue_free()

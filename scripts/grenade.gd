class_name Grenade
extends RigidBody3D

const FUSE_TIME := 1.5
const BLAST_RADIUS := 6.0
const BLAST_DAMAGE := 90.0

var thrower: Object = null
var _fuse := FUSE_TIME
var _exploded := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	gravity_scale = 1.0
	linear_damp = 0.2
	angular_damp = 0.5
	# visual
	var mi := MeshInstance3D.new()
	var mesh := load("res://assets/models/weapons/m67_grenade.obj") as Mesh
	if mesh != null:
		mi.mesh = mesh
	mi.scale = Vector3(0.6, 0.6, 0.6)
	add_child(mi)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.12
	cs.shape = sph
	add_child(cs)

func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_fuse -= delta
	if _fuse <= 0.0:
		_explode()

func _explode() -> void:
	_exploded = true
	# damage
	var center := global_position
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or n.dead:
			continue
		# no friendly fire in team mode
		if thrower != null and is_instance_valid(thrower) and thrower.get("team") == n.get("team") and not n.get("ffa"):
			continue
		var d := center.distance_to(n.global_position)
		if d <= BLAST_RADIUS and n.has_method("take_damage"):
			var dmg := BLAST_DAMAGE * (1.0 - d / BLAST_RADIUS)
			n.take_damage(dmg, center, thrower)
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and is_instance_valid(pl) and pl.has_method("take_damage"):
		var d2 := center.distance_to(pl.global_position)
		if d2 <= BLAST_RADIUS:
			var dmg2 := BLAST_DAMAGE * (1.0 - d2 / BLAST_RADIUS)
			pl.take_damage(dmg2, center, thrower)
	# cheap effect
	_spawn_effect(center)
	queue_free()

func _spawn_effect(center: Vector3) -> void:
	var root := get_tree().current_scene
	# expanding sphere flash
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.6, 0.2, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	root.add_child(mi)
	mi.global_position = center
	var tw := get_tree().create_tween()
	tw.tween_property(mi, "scale", Vector3(6.0, 6.0, 6.0), 0.35)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)
	# particles
	var cp := CPUParticles3D.new()
	cp.amount = 24
	cp.lifetime = 0.6
	cp.one_shot = true
	cp.explosiveness = 1.0
	cp.mesh = sm
	cp.scale_amount_min = 0.05
	cp.scale_amount_max = 0.15
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.9, 0.5, 0.2, 0.9)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cp.material_override = pmat
	root.add_child(cp)
	cp.global_position = center
	cp.emitting = true
	# cleanup particles after lifetime
	var t2 := get_tree().create_tween()
	t2.tween_interval(0.8)
	t2.tween_callback(cp.queue_free)

class_name Fx
extends Node3D
## Pooled one-shot effects: bullet marks on the map, blood splats on walls/floor and
## short blood bursts. Everything is pre-allocated and reused (ring buffers, shared
## mesh + material, 2 triangles per mark), so a long fight adds no node churn.

const MAX_MARKS := 64
const MAX_BLOODS := 72
const MAX_BURSTS := 10
const BURST_PARTICLES := 16
const HOLE_SIZE := 0.16
const BLOOD_SIZE := 0.95

static var _inst: Fx
static var _tex_hole: ImageTexture
static var _tex_blood: ImageTexture
static var _mat_hole: StandardMaterial3D
static var _mat_blood: StandardMaterial3D
static var _mat_drop: StandardMaterial3D
static var _quad: QuadMesh
static var _drop_mesh: QuadMesh

var _marks: Array[MeshInstance3D] = []
var _mark_i := 0
var _bloods: Array[MeshInstance3D] = []
var _blood_i := 0
var _bursts: Array[CPUParticles3D] = []
var _burst_i := 0


static func _mgr(parent: Node) -> Fx:
	if _inst == null or not is_instance_valid(_inst) or not _inst.is_inside_tree():
		_inst = Fx.new()
		_inst.name = "Fx"
		var host: Node = parent.get_tree().current_scene
		if host == null:
			host = parent.get_tree().root
		host.add_child(_inst)
	return _inst


# ------------------------------------------------------------------------ public API

## Dark bullet hole on a map surface.
static func bullet_mark(parent: Node, pos: Vector3, normal: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_build_assets()
	var m := _mgr(parent)
	var mi := m._take_quad(m._marks, true)
	mi.transform = _surface_xf(pos, normal, HOLE_SIZE * randf_range(0.8, 1.2), 0.012)


## Dark red blood splat on a wall / floor.
static func blood_splat(parent: Node, pos: Vector3, normal: Vector3, size: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_build_assets()
	var m := _mgr(parent)
	var mi := m._take_quad(m._bloods, false)
	mi.transform = _surface_xf(pos, normal, size, 0.016)


## Wound on a soldier: blood burst at the hit point + splats on the surroundings.
## power: ~0.7 for limbs, 1.0 for torso, 1.5 for the head.
static func blood_hit(parent: Node, pos: Vector3, normal: Vector3, dir: Vector3, power: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_build_assets()
	_burst(parent, pos, normal, dir, power)
	_spatter(parent, pos, dir, power)


## Blood pool under a fallen soldier.
static func blood_pool(parent: Node, origin: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_build_assets()
	var m := _mgr(parent)
	var space := m.get_world_3d().direct_space_state
	var from := origin + Vector3(0.0, 0.35, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, -2.0, 0.0), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	blood_splat(parent, hit["position"], hit["normal"], BLOOD_SIZE * randf_range(1.7, 2.3))


# ------------------------------------------------------------------------- internals

func _take_quad(pool: Array[MeshInstance3D], hole: bool) -> MeshInstance3D:
	if pool.size() < (MAX_MARKS if hole else MAX_BLOODS):
		var mi := MeshInstance3D.new()
		mi.mesh = _quad
		mi.material_override = _mat_hole if hole else _mat_blood
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mi)
		pool.append(mi)
		return mi
	var idx := _mark_i if hole else _blood_i
	var reuse: MeshInstance3D = pool[idx]
	idx = (idx + 1) % pool.size()
	if hole:
		_mark_i = idx
	else:
		_blood_i = idx
	return reuse


static func _surface_xf(pos: Vector3, normal: Vector3, size: float, lift: float) -> Transform3D:
	var z := normal.normalized()
	var ref := Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT
	var x := ref.cross(z).normalized()
	var y := z.cross(x).normalized()
	var base := Basis(x, y, z) * Basis(z, randf_range(0.0, TAU))
	return Transform3D(base * Basis.from_scale(Vector3(size, size, 1.0)), pos + z * lift)


func _new_burst() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = BURST_PARTICLES
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 0.95
	p.randomness = 0.35
	p.local_coords = false
	p.spread = 32.0
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.damping_min = 0.6
	p.damping_max = 1.6
	p.color = Color(0.62, 0.04, 0.04, 1.0)
	p.mesh = _drop_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


func _take_burst() -> CPUParticles3D:
	if _bursts.size() < MAX_BURSTS:
		var p := _new_burst()
		_bursts.append(p)
		return p
	var reuse := _bursts[_burst_i]
	_burst_i = (_burst_i + 1) % MAX_BURSTS
	return reuse


static func _burst(parent: Node, pos: Vector3, normal: Vector3, dir: Vector3, power: float) -> void:
	var m := _mgr(parent)
	var p := m._take_burst()
	p.global_position = pos + normal * 0.02
	# Spray out of the wound: mostly along the bullet direction plus back-splash along the normal.
	p.direction = (dir.normalized() * 0.55 + normal * 0.75 + Vector3(0.0, 0.12, 0.0)).normalized()
	p.initial_velocity_min = 1.4 * power
	p.initial_velocity_max = 4.2 * power
	p.scale_amount_min = 0.03 + 0.018 * power
	p.scale_amount_max = 0.07 + 0.045 * power
	p.restart()


static func _spatter(parent: Node, origin: Vector3, dir: Vector3, power: float) -> void:
	var m := _mgr(parent)
	var space := m.get_world_3d().direct_space_state
	# The splatter flies on along the bullet: through the soldier onto the wall behind him.
	var back := dir.normalized()
	if back.y > -0.25:
		back = Vector3(back.x, -0.25, back.z).normalized()
	var placed := 0
	# A small fan behind the soldier finds the wall he stands in front of.
	var fan := [0.0, randf_range(0.4, 0.85), -randf_range(0.4, 0.85)]
	for a in fan:
		if placed >= 2:
			break
		var d: Vector3 = back.rotated(Vector3.UP, a)
		var from := origin + d * 0.22
		var q := PhysicsRayQueryParameters3D.create(from, from + d * (2.8 * power), 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var dist := from.distance_to(hit["position"])
		var size := BLOOD_SIZE * randf_range(0.8, 1.15) * (0.6 + 0.4 * power) / clampf(dist, 0.6, 2.2)
		blood_splat(parent, hit["position"], hit["normal"], size)
		placed += 1
	# Floor splat under the soldier (not for every hit).
	if randf() < 0.85:
		var from2 := origin + Vector3(randf_range(-0.25, 0.25), 0.1, randf_range(-0.25, 0.25))
		var q2 := PhysicsRayQueryParameters3D.create(from2, from2 + Vector3(0.0, -2.4, 0.0), 1)
		var hit2 := space.intersect_ray(q2)
		if not hit2.is_empty():
			var fp: Vector3 = hit2["position"]
			var fn: Vector3 = hit2["normal"]
			blood_splat(parent, fp, fn, BLOOD_SIZE * randf_range(0.85, 1.15) * (0.65 + 0.35 * power))
			# Small satellite drops around the main splat (same floor hit, no extra raycasts).
			for _k in 3:
				var ang := randf() * TAU
				var r := randf_range(0.22, 0.6) * power
				blood_splat(parent, fp + Vector3(cos(ang) * r, 0.0, sin(ang) * r), fn, BLOOD_SIZE * randf_range(0.1, 0.26))


# --------------------------------------------------------------------------- assets

static func _flat_mat(tex: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = tex
	if tex != null:
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat


static func _build_assets() -> void:
	if _quad != null:
		return
	_mat_hole = _flat_mat(_make_tex(32, true))
	_mat_blood = _flat_mat(_make_tex(48, false))
	_mat_drop = _flat_mat(_make_tex(16, true))
	_mat_drop.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	_mat_drop.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mat_drop.billboard_keep_scale = true
	_quad = QuadMesh.new()
	_quad.size = Vector2(1.0, 1.0)
	_drop_mesh = QuadMesh.new()
	_drop_mesh.size = Vector2(1.0, 1.0)
	_drop_mesh.material = _mat_drop


## Procedural splat texture: "hole" = bullet mark, otherwise a blood blot with droplets.
static func _make_tex(size: int, hole: bool) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 1234 if hole else 5678
	var drops: Array = []
	if not hole:
		var count := 11 if size >= 32 else 0
		for i in count:
			var a := rnd.randf_range(0.0, TAU)
			var d := rnd.randf_range(0.30, 0.47) * size
			drops.append([c + cos(a) * d, c + sin(a) * d, rnd.randf_range(0.025, 0.06) * size])
	for y in size:
		for x in size:
			var dx := x - c
			var dy := y - c
			var ang := atan2(dy, dx)
			var dist := sqrt(dx * dx + dy * dy)
			var r := dist / c
			var col := Color(0.0, 0.0, 0.0, 0.0)
			if hole:
				# Soft dark dot with a slightly ragged edge (bullet mark and blood drop).
				var edge := 0.6 + 0.035 * sin(ang * 5.0 + 1.3) + 0.02 * sin(ang * 9.0 + 0.4)
				if r < edge:
					col.a = clampf((edge - r) / 0.24, 0.0, 1.0)
					col.r = 0.07 if size >= 32 else 0.5
					col.g = 0.06 if size >= 32 else 0.04
					col.b = 0.05 if size >= 32 else 0.04
					if size >= 32 and r < edge * 0.55:
						col.r = 0.02
						col.g = 0.02
						col.b = 0.02
						col.a = 1.0
			else:
				var blob := 0.56 + 0.07 * sin(ang * 3.0 + 0.5) + 0.04 * sin(ang * 5.0 + 2.0) + 0.025 * sin(ang * 8.0 + 1.1)
				if r < blob:
					var a := 1.0 if r < blob - 0.08 else clampf((blob - r) / 0.08, 0.0, 1.0)
					col = Color(0.34, 0.015, 0.015, 0.92 * a)
				for dr in drops:
					var dd := sqrt((x - dr[0]) * (x - dr[0]) + (y - dr[1]) * (y - dr[1]))
					if dd < dr[2]:
						col = Color(0.34, 0.015, 0.015, 0.9 * clampf((dr[2] - dd) / maxf(dr[2] * 0.4, 0.6), 0.0, 1.0))
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

extends Node3D
## First-person viewmodel: armed forearms of the blue soldier + weapon holder.
## Each arm is its own rig with its own shoulder placement, so the forearms come from
## the lower corners of the screen and leave the weapon visible. Two-bone IK keeps the
## hands on the grips every frame.

const RIG_SCALE := 0.9
const PALM := 0.11
const ARM_LEN_1 := 0.28
const ARM_LEN_2 := 0.25
const SHOULDER_R := Vector3(0.24, 1.45, 0.0)
const SHOULDER_L := Vector3(-0.24, 1.45, 0.0)
## Shoulder position relative to the hand (camera space): below the bottom screen edge.
const SHOULDER_OFF_R := Vector3(0.25, -0.27, 0.33)
const SHOULDER_OFF_L := Vector3(-0.26, -0.26, 0.30)
## Wrist-to-knuckle directions in weapon space (wrapping the grip from behind-right / below-left).
const RIGHT_FINGERS := Vector3(-0.45, -0.35, -0.8)
const LEFT_FINGERS := Vector3(0.55, 0.45, -0.5)
const ARM_MESHES_R := ["upperarm_r", "forearm_r", "hand_r"]
const ARM_MESHES_L := ["upperarm_l", "forearm_l", "hand_l"]
## Gunmetal textures are dark; the viewmodel copy is brightened so the weapon reads in shade.
const WEAPON_ALBEDO := 2.4
const ARM_ALBEDO := 1.6

var _rig_r: Dictionary = {}
var _rig_l: Dictionary = {}
var _mount: Node3D
var _mesh_node: MeshInstance3D
var _weapon: Dictionary = {}
var _t := 0.0
var _recoil_pos := Vector3.ZERO
var _recoil_rot := Vector3.ZERO  # degrees: x pitch, y yaw, z roll
var _sway := Vector2.ZERO
var _sway_target := Vector2.ZERO
var _bob_phase := 0.0
var _move_ratio := 0.0
var _on_floor := true
var _land := 0.0
var _action := ""
var _action_t := 0.0
var _action_dur := 0.0


func _ready() -> void:
	_rig_r = _make_rig(ARM_MESHES_R)
	_rig_l = _make_rig(ARM_MESHES_L)
	_mount = Node3D.new()
	_mount.name = "WeaponMount"
	add_child(_mount)
	_mesh_node = MeshInstance3D.new()
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mount.add_child(_mesh_node)


func _make_rig(meshes: Array) -> Dictionary:
	var rig := SoldierRig.build("blue", meshes)
	var root: Node3D = rig["root"]
	root.transform = Transform3D(Basis.from_scale(Vector3.ONE * RIG_SCALE), Vector3.ZERO)
	add_child(root)
	for m in rig["meshes"]:
		var mi: MeshInstance3D = m["node"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Own material copy: a bit brighter sleeve/glove so the hands read against the dark weapon.
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var mat := mi.mesh.surface_get_material(0)
			if mat is StandardMaterial3D:
				var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = Color(ARM_ALBEDO, ARM_ALBEDO, ARM_ALBEDO)
				mi.set_surface_override_material(0, dup)
	return rig


func equip(id: String) -> void:
	_weapon = Weapons.DATA[id]
	# Own copy of the mesh with brightened materials (dark gunmetal reads as a black blob otherwise).
	var src := load(_weapon["model"]) as Mesh
	var mesh: Mesh = src.duplicate() if src != null else null
	if mesh != null:
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var m2 := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				m2.albedo_color = Color(WEAPON_ALBEDO, WEAPON_ALBEDO, WEAPON_ALBEDO)
				mesh.surface_set_material(i, m2)
	_mesh_node.mesh = mesh
	_recoil_pos = Vector3.ZERO
	_recoil_rot = Vector3.ZERO


func start_switch(dur: float) -> void:
	_action = "switch"
	_action_t = 0.0
	_action_dur = dur


func start_reload(dur: float) -> void:
	_action = "reload"
	_action_t = 0.0
	_action_dur = dur


func start_melee(dur: float) -> void:
	_action = "melee"
	_action_t = 0.0
	_action_dur = dur


func start_pump(dur: float) -> void:
	_action = "pump"
	_action_t = 0.0
	_action_dur = dur

func start_bolt(dur: float) -> void:
	_action = "bolt"
	_action_t = 0.0
	_action_dur = dur


## Viewmodel kick: back + up, plus a sideways jolt (side in -1..1).
func kick(kick_amount: float, side: float, yaw_deg: float) -> void:
	_recoil_pos += Vector3(side * 0.014 * kick_amount, 0.010 * kick_amount, 0.050 * kick_amount)
	_recoil_rot.x += 4.0 * kick_amount
	_recoil_rot.y += side * (1.5 + yaw_deg * 3.0)
	_recoil_rot.z -= side * 4.0 * kick_amount


func on_land(strength: float) -> void:
	_land = maxf(_land, strength)


func add_look(rel: Vector2) -> void:
	_sway_target += Vector2(-rel.x, -rel.y) * 0.0011


func set_motion(ratio: float, on_floor: bool) -> void:
	_move_ratio = clampf(ratio, 0.0, 1.5)
	_on_floor = on_floor


func muzzle_global() -> Vector3:
	return _mount.global_transform * (_weapon["muzzle"] as Vector3)


func _process(delta: float) -> void:
	if _weapon.is_empty():
		return
	_t += delta
	_recoil_pos = _recoil_pos.lerp(Vector3.ZERO, 1.0 - exp(-delta * 14.0))
	_recoil_rot = _recoil_rot.lerp(Vector3.ZERO, 1.0 - exp(-delta * 11.0))
	_sway = _sway.lerp(_sway_target, 1.0 - exp(-delta * 12.0))
	_sway_target = _sway_target.lerp(Vector2.ZERO, 1.0 - exp(-delta * 7.0))
	_land = lerpf(_land, 0.0, 1.0 - exp(-delta * 8.0))
	if _action != "":
		_action_t += delta
		if _action_t >= _action_dur:
			_action = ""
	_update_mount(delta)
	_update_arms()


func _update_mount(_delta: float) -> void:
	var off := Vector3.ZERO
	var rot := Vector3.ZERO  # degrees: x pitch, y yaw, z roll
	var b := _move_ratio
	if _on_floor and b > 0.02:
		_bob_phase += _delta * (6.5 + 4.0 * b)
		off.x += sin(_bob_phase) * 0.010 * b
		off.y -= absf(sin(_bob_phase)) * 0.008 * b
		rot.z += sin(_bob_phase) * 1.6 * b
	off.y += sin(_t * 1.9) * 0.0018
	var sx := clampf(_sway.x, -0.035, 0.035)
	var sy := clampf(_sway.y, -0.035, 0.035)
	off.x += sx
	off.y += sy
	rot.y += sx * 140.0
	rot.x -= sy * 120.0
	rot.z += sx * 90.0
	off += _recoil_pos
	rot += _recoil_rot
	off.y -= _land * 0.035
	if _action != "":
		var p := clampf(_action_t / maxf(_action_dur, 0.001), 0.0, 1.0)
		if _action == "switch":
			var k := absf(p * 2.0 - 1.0)
			off.y -= 0.32 * k
			off.z += 0.04 * k
			rot.x -= 40.0 * k
			rot.z += 12.0 * k
		elif _action == "reload":
			var tilt := smoothstep(0.0, 0.2, p) * (1.0 - smoothstep(0.8, 1.0, p))
			off.y -= 0.016 * tilt
			off.x -= 0.022 * tilt
			rot.z += 20.0 * tilt
			rot.x -= 9.0 * tilt
			rot.y += 7.0 * tilt
		elif _action == "melee":
			var k1 := sin(p * PI)
			var k2 := sin(minf(1.0, p * 1.6) * PI)
			off.z -= 0.20 * k2
			off.x -= 0.07 * k2
			off.y += 0.03 * k1
			rot.x -= 16.0 * k2
			rot.y += 22.0 * k2
			rot.z -= 24.0 * k2
		elif _action == "pump":
			var k := sin(p * PI)
			off.z += 0.05 * k
			rot.x -= 10.0 * k
			rot.z += 4.0 * k
		elif _action == "bolt":
			var k := sin(p * PI)
			off.z += 0.06 * k
			rot.x -= 14.0 * k
			rot.y += 6.0 * k
			rot.z += 5.0 * k
	var base_pos: Vector3 = _weapon["vm_pos"]
	var base_rot: Vector3 = _weapon["vm_rot"]
	_mount.position = base_pos + off
	_mount.basis = Basis.from_euler(Vector3(deg_to_rad(base_rot.x + rot.x), deg_to_rad(base_rot.y + rot.y), deg_to_rad(base_rot.z + rot.z)))


func _update_arms() -> void:
	var xf := _mount.transform  # camera space (ViewModel sits at the camera origin)
	var wb := _mount.basis.orthonormalized()
	var gb := global_transform.basis.orthonormalized()
	var fr := (wb * RIGHT_FINGERS).normalized()
	var up := (wb * Vector3.UP).normalized()
	var grip: Vector3 = xf * (_weapon["grip"] as Vector3)
	var r_root: Node3D = _rig_r["root"]
	r_root.global_position = to_global(grip + SHOULDER_OFF_R - SHOULDER_R * RIG_SCALE)
	_pose_arm(_rig_r, "upperarm_r", "forearm_r", "hand_r", 1.0, to_global(grip - fr * (PALM * RIG_SCALE)), gb * fr, gb * up)
	var fg = _weapon["foregrip"]
	var l_root: Node3D = _rig_l["root"]
	l_root.visible = fg != null
	if fg == null:
		return
	var palm: Vector3 = xf * (fg as Vector3)
	var fl := (wb * LEFT_FINGERS).normalized()
	if _action == "reload":
		var p := clampf(_action_t / maxf(_action_dur, 0.001), 0.0, 1.0)
		var k := smoothstep(0.06, 0.24, p) * (1.0 - smoothstep(0.76, 0.94, p))
		var pull := smoothstep(0.40, 0.58, p) - smoothstep(0.60, 0.78, p)
		var mag_local: Vector3 = (fg as Vector3) + Vector3(0.0, -0.22 - 0.06 * pull, 0.03)
		palm = palm.lerp(xf * mag_local, k)
		fl = fl.lerp((wb * Vector3(0.55, 0.4, -0.55)).normalized(), k).normalized()
	l_root.global_position = to_global(palm + SHOULDER_OFF_L - SHOULDER_L * RIG_SCALE)
	_pose_arm(_rig_l, "upperarm_l", "forearm_l", "hand_l", -1.0, to_global(palm - fl * (PALM * RIG_SCALE)), gb * fl, gb * up)


func _pose_arm(rig: Dictionary, upper_name: String, fore_name: String, hand_name: String, side: float, wrist_global: Vector3, fingers_global: Vector3, thumb_global: Vector3) -> void:
	var rig_inv := (rig["root"] as Node3D).global_transform.affine_inverse()
	var bones: Dictionary = rig["bones"]
	var s_local := SHOULDER_R if side > 0.0 else SHOULDER_L
	var t_local := rig_inv * wrist_global
	var hint := Vector3(side * 0.6, -1.0, 0.5)
	var e := solve_ik(s_local, t_local, ARM_LEN_1, ARM_LEN_2, hint)
	# Bone rotations act on the T-pose geometry directly (see SoldierRig.build).
	var b_up := aim_basis(e - s_local, hint, side)
	var b_fore := aim_basis(t_local - e, hint, side)
	var b_hand := hand_basis(rig_inv.basis * fingers_global, rig_inv.basis * thumb_global, side)
	(bones[upper_name] as Node3D).quaternion = b_up.get_rotation_quaternion()
	(bones[fore_name] as Node3D).quaternion = (b_up.inverse() * b_fore).get_rotation_quaternion()
	(bones[hand_name] as Node3D).quaternion = (b_fore.inverse() * b_hand).get_rotation_quaternion()


static func rz(deg: float) -> Basis:
	return Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(deg))


## Returns the elbow position for a two-bone chain from s to t.
static func solve_ik(s: Vector3, t: Vector3, l1: float, l2: float, hint: Vector3) -> Vector3:
	var d := t - s
	var dist := clampf(d.length(), absf(l1 - l2) + 0.002, l1 + l2 - 0.002)
	var dir := d.normalized()
	var a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var h := hint - dir * hint.dot(dir)
	if h.length_squared() < 1e-6:
		h = Vector3(0.0, -1.0, 0.0) - dir * (-dir.y)
	h = h.normalized()
	return s + dir * (l1 * a) + h * (l1 * sqrt(maxf(0.0, 1.0 - a * a)))


## Basis that maps the mesh +X (x_sign = +1) or -X (x_sign = -1) axis onto dir.
static func aim_basis(dir: Vector3, ref: Vector3, x_sign: float) -> Basis:
	var x := dir.normalized() * x_sign
	var z := x.cross(ref)
	if z.length_squared() < 1e-6:
		z = x.cross(Vector3(0, 0, 1))
	z = z.normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z)


## Hand orientation: fingers along fingers_dir, thumb side (mesh -Z) toward thumb_dir.
static func hand_basis(fingers_dir: Vector3, thumb_dir: Vector3, x_sign: float) -> Basis:
	var x := fingers_dir.normalized() * x_sign
	var z := -thumb_dir
	z = z - x * z.dot(x)
	if z.length_squared() < 1e-6:
		z = x.cross(Vector3(0, 1, 0))
	z = z.normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z)

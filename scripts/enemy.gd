class_name Enemy
extends CharacterBody3D
## Enemy soldier: moves, fights, searches. Random weapon per spawn. Team-based.
signal died(killer: Object, hit_group: String)

const SOLDIER_SCENE := preload("res://scenes/soldier.tscn")
const RESPAWN_TIME := 8.0
const DEATH_ANIMS := ["death_1", "death_2", "death_3", "death_4"]
const HIT_ANIMS := {
	"head": ["hit_1"],
	"torso": ["hit_1", "hit_2"],
	"pelvis": ["hit_1"],
	"arm": ["hit_4"],
	"hand": ["hit_4"],
	"leg": ["hit_3"],
	"foot": ["hit_3"],
}
const LIMB_HP := {
	"head": 24.0, "torso": 100.0, "pelvis": 72.0, "arm": 48.0,
	"hand": 26.0, "leg": 60.0, "foot": 34.0,
}
const BLEED_DPS := 14.0
const RUN_SPEED := 8.5
const JUMP_VELOCITY := 6.3
const ACCEL := 30.0
const FRICTION := 25.0

const WEAPON_POOL := ["mp5_smg", "m1911_pistol", "colt_python", "remington_870", "awm_sniper", "m249_saw", "dual_m1911"]
# Bot accuracy per weapon: [aim error half-angle in degrees, spread multiplier].
# Pistols and shotguns miss more on purpose so bots feel human.
const BOT_AIM := {
	"m1911_pistol": [9.0, 3.2],
	"dual_m1911": [3.6, 2.0],
	"colt_python": [10.0, 3.4],
	"remington_870": [5.5, 1.8],
	"awm_sniper": [7.0, 2.5],
	"mp5_smg": [7.0, 2.6],
	"m249_saw": [4.5, 2.1],
}

@export var team := "red"
@export var max_health := 100.0
@export var force_weapon := ""
@export var ffa := false
var bot_name := "Бот"
var kills := 0
var deaths := 0
var _last_attacker: Object = null

var health := 100.0
var dead := false
var _weapon_node: MeshInstance3D = null
var _muzzle_node: Node3D = null
var _weapon_pivot: Node3D = null
var bleeding := false
var crippled: Dictionary = {}
var limb_hp: Dictionary = {}
var soldier: Soldier
var _respawn_t := 0.0
var _last_hit := ""

# AI
var weapon_id := "mp5_smg"
var w: Dictionary = {}
var _state := "idle"
var _fire_cd := 0.0
var _last_seen := Vector3.ZERO
var _has_seen := false
var _lost_t := 0.0
var _search_t := 0.0
var _strafe_dir := 1.0
var _strafe_t := 0.0
var _wander_target := Vector3.ZERO
var _search_center := Vector3.ZERO
var _combat_t := 0.0
var _reaction := 0.35
var _move_speed := 7.0
var _angle_offset := 0.0
var _spawn_xf := Transform3D()
var _has_spawn := false
var _wound_pos := Vector3.ZERO
var _wound_t := 0.0
var _sink_t := 0.0
var respawn_enabled := true
var frozen := false
var cease_fire := false
var _dead_t := 0.0
var _bind_basis := {}
var gravity := 18.0
# pathfinding
var _path: PackedVector3Array = PackedVector3Array()
var _path_i := 0
var _path_t := 0.0
var _path_goal := Vector3.ZERO
var _wish := Vector3.ZERO
var _stuck_t := 0.0
var _avoid_t := 0.0
var _avoid_dir := Vector3.ZERO
# spread and recoil (same formulas as the player)
const BURST_RESET := 0.20
const BLOOM_DECAY := 2.0
var _bloom := 0.0
var _burst := 0
var _burst_t := 1.0
var _recoil_side := 1.0
var _aim_pitch_off := 0.0
var _aim_yaw_off := 0.0
var _burst_left := 0
# movement dynamics
var _jump_cd := 0.0
var _evade_jump_t := 2.0
var _parkour_t := 3.0
var _want_jump := false
var _prog_pos := Vector3.ZERO
var _prog_t := 0.0
var _step_side := 1.0
# visual recoil and weapon aim
var _weapon_kick := 0.0
var _weapon_kick_yaw := 0.0
var _aim_node: Node3D = null
var _aim_point := Vector3.ZERO
var _has_aim_point := false
# shot counters for accuracy tests
var shots_fired := 0
var shots_hit := 0

func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	_reset_limbs()
	_pick_weapon()
	soldier = SOLDIER_SCENE.instantiate()
	soldier.team = team
	soldier.first_person = false
	soldier.build_hit_areas = true
	soldier.auto_idle = true
	soldier.hit_owner = self
	add_child(soldier)
	# capture bind pose of IK bones to reset before IK each frame (no accumulation)
	if soldier.rig != null:
		var bones0: Dictionary = soldier.rig.get("bones", {})
		for bname in ["upperarm_r", "forearm_r", "hand_r", "upperarm_l", "forearm_l", "hand_l"]:
			var bn := bones0.get(bname) as Node3D
			if bn != null:
				_bind_basis[bname] = bn.transform.basis
	if soldier.anim != null:
		soldier.anim.process_mode = Node.PROCESS_MODE_DISABLED
	_attach_weapon()
	# nameplate above head
	var name_lbl := Label3D.new()
	name_lbl.text = bot_name
	name_lbl.font_size = 32
	name_lbl.modulate = Color(1.0, 0.9, 0.5)
	name_lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	name_lbl.outline_size = 8
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.position = Vector3(0.0, 2.1, 0.0)
	add_child(name_lbl)
	# collision: body on layer 0 so player bullets hit hit-zones, not body
	collision_layer = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_angle_offset = randf() * TAU
	_move_speed = RUN_SPEED
	_burst_left = randi_range(4, 8)
	_evade_jump_t = randf_range(1.2, 2.6)
	_parkour_t = randf_range(2.5, 5.0)
	floor_max_angle = deg_to_rad(60.0)
	floor_snap_length = 0.3
	up_direction = Vector3.UP
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	_spawn_wander()
	_reaction = randf_range(0.8, 1.4)

func _physics_process(delta: float) -> void:
	if dead:
		_respawn_t -= delta
		if soldier != null and soldier.anim != null:
			soldier.anim.advance(get_physics_process_delta_time())
		if respawn_enabled:
			# sink slowly into the ground right before respawn
			if _respawn_t < 3.0:
				global_position.y = move_toward(global_position.y, -2.0, 0.8 * delta)
			if _respawn_t <= 0.0:
				_respawn()
		else:
			# team mode: lie on the ground, then sink slowly and wait for the next round
			_dead_t += delta
			if _dead_t > 5.0:
				global_position.y = move_toward(global_position.y, -2.0, 0.8 * delta)
		return
	if frozen:
		velocity = Vector3.ZERO
		return
	# spread bloom decay and recoil recovery
	_bloom = move_toward(_bloom, 0.0, BLOOM_DECAY * delta)
	_burst_t += delta
	var rec_k := 1.0 - exp(-2.2 * delta)
	_aim_pitch_off -= _aim_pitch_off * rec_k
	_aim_yaw_off -= _aim_yaw_off * rec_k
	var kick_k := 1.0 - exp(-12.0 * delta)
	_weapon_kick -= _weapon_kick * kick_k
	_weapon_kick_yaw -= _weapon_kick_yaw * kick_k
	_jump_cd = maxf(0.0, _jump_cd - delta)
	_evade_jump_t = maxf(0.0, _evade_jump_t - delta)
	_parkour_t = maxf(0.0, _parkour_t - delta)
	if bleeding:
		health -= BLEED_DPS * delta
		if health <= 0.0:
			_die()
			return
	# gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	# AI
	_update_ai(delta)
	if _want_jump:
		_want_jump = false
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
			_jump_cd = 0.5
	# vault over low obstacles instead of bumping into them
	_handle_obstacle()
	move_and_slide()
	# unstick: no real progress for a while -> sidestep, jump and rebuild the path
	var hs_now := Vector2(velocity.x, velocity.z).length()
	if _wish.length() > 0.2 and is_on_floor() and hs_now < 1.0:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	_prog_t += delta
	if _prog_t >= 0.45:
		var moved := Vector2(global_position.x - _prog_pos.x, global_position.z - _prog_pos.z).length()
		if _wish.length() > 0.2 and moved < 0.55:
			_on_stuck()
		_prog_pos = global_position
		_prog_t = 0.0
	if _stuck_t > 0.4:
		_stuck_t = 0.0
		_on_stuck()
	_update_anims()

func _on_stuck() -> void:
	if _avoid_t > 0.0:
		return
	# pick the most open direction around the bot (side or back), not just a random side
	var base := _wish if _wish.length() > 0.2 else -global_transform.basis.z
	base.y = 0.0
	if base.length_squared() < 1e-6:
		base = Vector3.FORWARD
	base = base.normalized()
	var best_dir := -base
	var best_score := -1.0
	for deg in [90.0, -90.0, 60.0, -60.0, 120.0, -120.0, 150.0, -150.0, 180.0]:
		var dir: Vector3 = base.rotated(Vector3.UP, deg_to_rad(deg))
		var fd := _free_distance(dir, 1.6)
		var score := fd - absf(deg) * 0.001
		if score > best_score:
			best_score = score
			best_dir = dir
	_avoid_dir = best_dir
	_avoid_t = 0.65
	_path = PackedVector3Array()
	_path_t = 0.0
	_want_jump = true

func _free_distance(dir: Vector3, max_d: float) -> float:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 0.3, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * max_d, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return max_d
	var d: float = from.distance_to(hit["position"])
	# a low jumpable step is not a blocker
	if (hit["normal"] as Vector3).y < 0.5:
		var top_from: Vector3 = (hit["position"] as Vector3) + dir * 0.35 + Vector3(0.0, 1.0, 0.0)
		var q2 := PhysicsRayQueryParameters3D.create(top_from, top_from + Vector3(0.0, -1.25, 0.0), 1)
		q2.exclude = [get_rid()]
		var top := space.intersect_ray(q2)
		if not top.is_empty() and (top["normal"] as Vector3).y >= 0.6:
			var h: float = (top["position"] as Vector3).y - global_position.y
			if h >= 0.1 and h <= 0.95:
				return max_d
	return d

func _handle_obstacle() -> void:
	if not is_on_floor() or _jump_cd > 0.0:
		return
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if hv.length() < 0.8:
		return
	var dir := hv.normalized()
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 0.22, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 0.75, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	# slopes and floors are not obstacles
	if (hit["normal"] as Vector3).y > 0.5:
		return
	# look for a flat top within jump reach
	var top_from: Vector3 = (hit["position"] as Vector3) + dir * 0.35 + Vector3(0.0, 1.0, 0.0)
	var q2 := PhysicsRayQueryParameters3D.create(top_from, top_from + Vector3(0.0, -1.25, 0.0), 1)
	q2.exclude = [get_rid()]
	var top := space.intersect_ray(q2)
	if top.is_empty() or (top["normal"] as Vector3).y < 0.6:
		return
	var h: float = (top["position"] as Vector3).y - global_position.y
	if h < 0.1 or h > 0.95:
		return
	velocity.y = JUMP_VELOCITY
	_jump_cd = 0.5

func _maybe_parkour_jump(desired: Vector3) -> void:
	if _parkour_t <= 0.0 and desired.length() > 1.0 and is_on_floor() and _jump_cd <= 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_cd = 0.5
		_parkour_t = randf_range(3.0, 6.0)

func _update_ai(delta: float) -> void:
	_wound_t = maxf(0.0, _wound_t - delta)
	var target := _find_target()
	if target == null:
		_aim_node = null
		_has_aim_point = false
		var aim_pos := _wander_target
		var speed_mul := 0.95
		if _wound_t > 0.0:
			aim_pos = _wound_pos
			speed_mul = 0.95
		# no visible enemy: sprint around the map instead of standing still
		_search_t -= delta
		if _search_t <= 0.0 and _wound_t <= 0.0:
			_spawn_wander()
			_search_t = randf_range(1.5, 3.0)
		var move_dir := _nav_dir(aim_pos, delta)
		if move_dir.length() <= 0.1 and _avoid_t <= 0.0:
			# path ended before the goal (goal off the navmesh): pick a new point right away
			_spawn_wander()
			_search_t = randf_range(1.5, 3.0)
			move_dir = _nav_dir(_wander_target, delta)
		var desired := Vector3.ZERO
		if move_dir.length() > 0.1:
			desired = move_dir * (_move_speed * speed_mul)
		if _avoid_t > 0.0:
			_avoid_t -= delta
			desired = _avoid_dir * (_move_speed * 0.95)
		_apply_move(desired, delta)
		var yaw := rotation.y
		if desired.length() > 0.1:
			yaw = atan2(-desired.x, -desired.z)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-delta * 8.0))
		_state = "search"
		_maybe_parkour_jump(desired)
		return
	var to_p := target.global_position - global_position
	var dist := to_p.length()
	var sees := _sees_target(target, dist)
	if sees:
		_last_seen = target.global_position
		_has_seen = true
		_lost_t = 0.0
		_aim_node = target
		_has_aim_point = false
		_state = "combat" if dist < 26.0 else "chase"
		_combat_t += delta
	else:
		_combat_t = 0.0
		_aim_node = null
		_aim_point = _last_seen + Vector3(0.0, 1.2, 0.0)
		_has_aim_point = _has_seen
		if _has_seen:
			_lost_t += delta
			if _lost_t < 3.0:
				_state = "chase"
			else:
				_state = "search"
				_search_center = _last_seen
		else:
			_state = "idle"
	# movement
	var desired := Vector3.ZERO
	match _state:
		"combat":
			var to_t := target.global_position - global_position
			to_t.y = 0.0
			var flat_dir := to_t.normalized() if to_t.length() > 0.01 else Vector3.FORWARD
			var flank := target.global_position + Vector3(cos(_angle_offset + _combat_t * 0.35) * 9.0, 0.0, sin(_angle_offset + _combat_t * 0.35) * 9.0)
			_strafe_t -= delta
			if _strafe_t <= 0.0:
				_strafe_dir = -_strafe_dir if randf() < 0.55 else _strafe_dir
				_strafe_t = randf_range(0.45, 1.1)
			var side := Vector3.UP.cross(flat_dir).normalized() * _strafe_dir
			if dist > 18.0:
				var push := _nav_dir(flank, delta)
				if push.length() <= 0.1:
					push = _nav_dir(target.global_position, delta)
				if push.length() <= 0.1:
					push = side
				desired = push * _move_speed
			elif dist > 7.5:
				# aggressive strafing approach: push forward along the nav path and orbit sideways
				var approach := _nav_dir(target.global_position, delta)
				if approach.length() > 0.1:
					desired = (approach * 0.75 + side * 0.9).normalized() * _move_speed
				else:
					desired = side * _move_speed
			elif dist < 4.5:
				desired = (-flat_dir * 0.8 + side * 0.8).normalized() * _move_speed
			else:
				desired = side * _move_speed
			# evasive jump while fighting
			if sees and _evade_jump_t <= 0.0 and is_on_floor() and _jump_cd <= 0.0:
				velocity.y = JUMP_VELOCITY
				_jump_cd = 0.5
				_evade_jump_t = randf_range(1.5, 3.0)
			# shoot in bursts for automatic weapons, with reaction delay
			_fire_cd -= delta
			if _fire_cd <= 0.0 and sees and _combat_t >= _reaction:
				_shoot_target(target, dist)
				var interval := maxf(float(w.get("fire_interval", 0.5)), 0.06)
				if bool(w.get("auto", false)):
					if _burst_left <= 0:
						_burst_left = randi_range(4, 8)
					_burst_left -= 1
					if _burst_left > 0:
						_fire_cd = interval
					else:
						_fire_cd = interval * randf_range(7.0, 11.0) + randf_range(0.25, 0.55)
				else:
					_fire_cd = maxf(interval, 0.12) * randf_range(1.25, 1.9)
		"chase":
			var chase_dir := _nav_dir(_last_seen, delta)
			if chase_dir.length() <= 0.1 and _avoid_t <= 0.0:
				# reached the last known position: start searching around it
				_lost_t = 3.0
				_search_center = _last_seen
				desired = Vector3.ZERO
			else:
				desired = chase_dir * (_move_speed * 1.12)
			_maybe_parkour_jump(desired)
		"search":
			_search_t -= delta
			if _search_t <= 0.0:
				_spawn_search()
				_search_t = randf_range(1.2, 2.5)
			desired = _nav_dir(_wander_target, delta) * (_move_speed * 0.95)
			_maybe_parkour_jump(desired)
		"idle":
			_search_t -= delta
			if _search_t <= 0.0:
				_spawn_wander()
				_search_t = randf_range(2.0, 4.0)
			desired = _nav_dir(_wander_target, delta) * (_move_speed * 0.9)
			_maybe_parkour_jump(desired)
	# unstick: step aside from a wall for a short time
	if _avoid_t > 0.0:
		_avoid_t -= delta
		desired = _avoid_dir * (_move_speed * 0.95)
	# turn speed
	var target_yaw := rotation.y
	if _state in ["combat", "chase"] and _has_seen:
		var d := _last_seen - global_position
		d.y = 0.0
		if d.length() > 0.05:
			target_yaw = atan2(-d.x, -d.z)
	elif desired.length() > 0.1:
		target_yaw = atan2(-desired.x, -desired.z)
	var turn_rate := 12.0 if _state == "combat" else (8.0 if _state == "chase" else 6.0)
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-delta * turn_rate))
	# apply
	_apply_move(desired, delta)

func _apply_move(desired: Vector3, delta: float) -> void:
	if is_on_floor():
		desired = _steer_around_walls(desired)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if desired.length() > 0.1:
		hv = hv.move_toward(Vector3(desired.x, 0.0, desired.z), ACCEL * delta)
	else:
		hv = hv.move_toward(Vector3.ZERO, FRICTION * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	_wish = Vector3(desired.x, 0.0, desired.z).normalized() if desired.length() > 0.1 else Vector3.ZERO

func _steer_around_walls(desired: Vector3) -> Vector3:
	if desired.length() < 0.5:
		return desired
	var dir := Vector3(desired.x, 0.0, desired.z).normalized()
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 0.25, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 1.1, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return desired
	var n: Vector3 = hit["normal"]
	if n.y > 0.4:
		return desired
	# a low jumpable step is handled by _handle_obstacle: keep going straight
	var top_from: Vector3 = (hit["position"] as Vector3) + dir * 0.35 + Vector3(0.0, 1.0, 0.0)
	var q2 := PhysicsRayQueryParameters3D.create(top_from, top_from + Vector3(0.0, -1.25, 0.0), 1)
	q2.exclude = [get_rid()]
	var top := space.intersect_ray(q2)
	if not top.is_empty() and (top["normal"] as Vector3).y >= 0.6:
		var h: float = (top["position"] as Vector3).y - global_position.y
		if h >= 0.1 and h <= 0.95:
			return desired
	n.y = 0.0
	if n.length_squared() < 1e-6:
		return desired
	n = n.normalized()
	# slide along the wall: keep the speed, drop the part that goes into the wall
	var tangent := dir - n * dir.dot(n)
	if tangent.length() < 0.25:
		# head-on: pick the more open side along the wall
		var side := n.cross(Vector3.UP).normalized()
		if side.dot(dir) < 0.0:
			side = -side
		var a := _free_distance(side, 1.4)
		var b := _free_distance(-side, 1.4)
		tangent = side if a >= b else -side
	else:
		tangent = tangent.normalized()
	return tangent * desired.length()

func _nav_dir(goal: Vector3, delta: float) -> Vector3:
	var flat := goal - global_position
	flat.y = 0.0
	if flat.length() < 0.4:
		return Vector3.ZERO
	var goal_flat := Vector3(goal.x, global_position.y, goal.z)
	_path_t -= delta
	if _path_t <= 0.0 or _path.is_empty() or _path_goal.distance_to(goal_flat) > 1.2:
		var nav_map := get_world_3d().navigation_map
		_path = NavigationServer3D.map_get_path(nav_map, global_position, goal, true)
		_path_goal = goal_flat
		_path_i = 0
		_path_t = 0.3 + randf() * 0.15
		if _path.size() > 1 and _path[0].distance_to(global_position) < 0.5:
			_path_i = 1
	if _path.size() > 0:
		while _path_i < _path.size():
			var wp := _path[_path_i]
			var d := wp - global_position
			d.y = 0.0
			if d.length() < 0.45:
				_path_i += 1
				continue
			return d.normalized()
		# reached the end of the nav path: do not push into a wall if the goal is off the navmesh
		return Vector3.ZERO
	if flat.length() < 0.6:
		return Vector3.ZERO
	return flat.normalized()

func _find_target() -> Node3D:
	var candidates: Array = []
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null and is_instance_valid(player) and not player.dead:
		var hostile := ffa or team == "red"
		if hostile:
			candidates.append(player)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e) or e.dead:
			continue
		var hostile := false
		if ffa:
			hostile = true
		elif e.team != team:
			hostile = true
		if hostile:
			candidates.append(e)
	var best = null
	var best_dist := 1e9
	for c in candidates:
		var d := global_position.distance_to(c.global_position)
		if d < best_dist and _sees_target(c, d):
			best = c
			best_dist = d
	return best

const FOV_HALF_DEG := 60.0

func _sees_target(target: Node3D, dist: float) -> bool:
	if dist > 35.0:
		return false
	# field of view: target must be in front of the bot within its view cone
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 1e-6:
		return true
	var forward := -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 1e-6:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var ang := acos(clampf(forward.dot(to_target.normalized()), -1.0, 1.0))
	if ang > deg_to_rad(FOV_HALF_DEG):
		return false
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 1.5, 0.0)
	var to_p := target.global_position + Vector3(0.0, 1.0, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, to_p, 1 | 4)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	var col = hit.get("collider")
	return col == target or (target is Node3D and target.is_ancestor_of(col))

func _shoot_target(target: Node3D, _dist: float) -> void:
	if target == null:
		return
	var from := global_position + Vector3(0.0, 1.45, 0.0)
	if _muzzle_node != null and is_instance_valid(_muzzle_node):
		from = _muzzle_node.global_position
	var to_p := target.global_position + Vector3(0.0, 1.1, 0.0)
	var base_dir := (to_p - from).normalized()
	# add current recoil offset and a random aim error to the aim
	var right0 := base_dir.cross(Vector3.UP)
	if right0.length_squared() < 1e-6:
		right0 = Vector3.RIGHT
	right0 = right0.normalized()
	var up0 := right0.cross(base_dir).normalized()
	var acc: Array = BOT_AIM.get(weapon_id, [1.0, 1.25])
	var aim_err := deg_to_rad(float(acc[0]))
	var pitch_tot := _aim_pitch_off + randf_range(-aim_err, aim_err)
	var yaw_tot := _aim_yaw_off + randf_range(-aim_err, aim_err)
	var aim_dir := (base_dir + up0 * tan(pitch_tot) + right0 * tan(yaw_tot)).normalized()
	# spread: weapon base cone + bloom, wider on the move or in the air
	var spread := deg_to_rad((float(w.get("spread_deg", 1.0)) * 1.5 + _bloom * 1.4) * float(acc[1]))
	if not is_on_floor():
		spread *= 2.5
	elif Vector2(velocity.x, velocity.z).length() > 1.0:
		spread *= 1.6
	var max_range := float(w.get("range", 100.0))
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1 | 2 | 4)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var excludes: Array[RID] = [get_rid()]
	for child in find_children("*", "CollisionObject3D", true, false):
		excludes.append((child as CollisionObject3D).get_rid())
	q.exclude = excludes
	for i in int(w.get("pellets", 1)):
		shots_fired += 1
		var dir := _spread_dir(aim_dir, spread)
		q.from = from
		q.to = from + dir * max_range
		var hit := space.intersect_ray(q)
		var end := from + dir * max_range
		if not hit.is_empty():
			end = hit["position"]
			var col = hit.get("collider")
			var damage := float(w.get("damage", 20.0))
			if col is Area3D and col.has_meta("hit_group"):
				var hg: String = col.get_meta("hit_group")
				var target_owner = col.get_meta("soldier")
				if target_owner != null and target_owner != self and target_owner.has_method("take_hit"):
					shots_hit += 1
					target_owner.take_hit(damage, hg, end, dir, self)
			elif target.has_method("take_damage") and (col == target or (col != null and target.is_ancestor_of(col))):
				shots_hit += 1
				target.take_damage(damage * 0.4, global_position, self)
		_spawn_tracer(from, end)
	# apply recoil after the shot: every shot in a burst climbs more and jumps to a new side
	_burst = _burst + 1 if _burst_t < BURST_RESET else 0
	_burst_t = 0.0
	var growth := 1.0 + minf(float(_burst), 15.0) * 0.12
	var move_mul := 1.3 if Vector2(velocity.x, velocity.z).length() > 1.0 else 1.0
	var rp: float = float(w.get("recoil_pitch", 0.5)) * 2.5 * growth * move_mul
	if randf() < 0.65:
		_recoil_side = -_recoil_side
	var yaw_growth := 1.0 + minf(float(_burst), 15.0) * 0.08
	var yaw_deg: float = float(w.get("recoil_yaw", 0.2)) * 2.2 * randf_range(0.45, 1.0) * _recoil_side * yaw_growth * move_mul
	_aim_pitch_off = clampf(_aim_pitch_off + deg_to_rad(rp), deg_to_rad(-8.0), deg_to_rad(8.0))
	_aim_yaw_off = clampf(_aim_yaw_off + deg_to_rad(yaw_deg), deg_to_rad(-6.0), deg_to_rad(6.0))
	_bloom = minf(_bloom + float(w.get("spread_growth", 0.0)) * 1.4, float(w.get("spread_max", 0.0)) * 1.4)
	# visual weapon kick (depends on the weapon)
	_weapon_kick = maxf(_weapon_kick, float(w.get("recoil_kick", 1.0)) * 3.5)
	_weapon_kick_yaw = maxf(_weapon_kick_yaw, absf(float(w.get("recoil_yaw", 0.2))) * 4.0) * _recoil_side
	# gunfire alerts hostile bots nearby so they join the fight
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e) or e.dead:
			continue
		if not ffa and e.team == team:
			continue
		if global_position.distance_to(e.global_position) < 26.0 and e.has_method("alert_to"):
			e.alert_to(global_position)

func alert_to(pos: Vector3) -> void:
	if dead or frozen or cease_fire:
		return
	_last_seen = pos
	_has_seen = true
	_search_center = pos
	_lost_t = 0.0
	if _state == "idle" or _state == "search":
		_state = "chase"

func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	if from.distance_squared_to(to) < 1e-5:
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	im.surface_add_vertex(from)
	im.surface_add_vertex(to)
	im.surface_end()
	mi.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.92, 0.72, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	get_tree().current_scene.add_child(mi)
	var tw := get_tree().create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(mi.queue_free)

func _spread_dir(dir: Vector3, spread_rad: float) -> Vector3:
	var r := tan(spread_rad) * sqrt(randf())
	var a := randf() * TAU
	var right := dir.cross(Vector3.UP)
	if right.length_squared() < 1e-6:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := right.cross(dir).normalized()
	return (dir + right * (cos(a) * r) + up * (sin(a) * r)).normalized()

func _spawn_wander() -> void:
	_wander_target = Vector3(randf_range(-21.0, 21.0), 0.0, randf_range(-14.0, 14.0))
	_search_t = randf_range(1.5, 3.0)

func _spawn_search() -> void:
	_wander_target = _search_center + Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 5.0))
	_search_t = randf_range(1.2, 2.5)

func _update_anims() -> void:
	if soldier == null or soldier.anim == null:
		return
	if soldier._dead or soldier._wounded:
		if soldier.anim != null:
			soldier.anim.advance(get_physics_process_delta_time())
		return
	var hs := Vector2(velocity.x, velocity.z).length()
	var clip := "combat_idle"
	if not is_on_floor():
		clip = "jump"
	elif hs > 0.4:
		clip = "combat_run"
	# don't interrupt a hit/death reaction animation
	var cur: String = soldier.anim.current_animation
	if not (cur.begins_with("hit_") or cur.begins_with("death_")):
		if cur != clip:
			soldier.anim.play(clip, 0.12)
	soldier.anim.advance(get_physics_process_delta_time())
	soldier.anim.speed_scale = clampf(hs / maxf(_move_speed, 0.1), 0.7, 1.35) if clip in ["run", "combat_run"] else 1.0
	# aim weapon pivot at the current target (skip during hit/death so the reaction pose shows)
	var _in_reaction := cur.begins_with("hit_") or cur.begins_with("death_")
	if not _in_reaction and _weapon_pivot != null and is_instance_valid(_weapon_pivot):
		var aim_target := global_position + (-global_transform.basis.z) * 10.0 + Vector3(0.0, 1.3, 0.0)
		if _aim_node != null and is_instance_valid(_aim_node):
			aim_target = _aim_node.global_position + Vector3(0.0, 1.1, 0.0)
		elif _has_aim_point:
			aim_target = _aim_point
		if _weapon_pivot.global_position.distance_to(aim_target) > 0.1:
			_weapon_pivot.look_at(aim_target, Vector3.UP)
		_weapon_pivot.rotate_object_local(Vector3.RIGHT, _aim_pitch_off + deg_to_rad(_weapon_kick))
		_weapon_pivot.rotate_object_local(Vector3.UP, -(_aim_yaw_off + deg_to_rad(_weapon_kick_yaw)))
	# both arms IK to grip and foregrip (skip during hit/death reaction)
	if _in_reaction:
		return
	var bones: Dictionary = soldier.rig.get("bones", {})
	var grip_node := _weapon_pivot.get_node_or_null("Grip") as Node3D if _weapon_pivot != null else null
	var fg_node := _weapon_pivot.find_child("Foregrip", true, false) as Node3D if _weapon_pivot != null else null
	# reset IK bones to bind pose before applying IK (prevents cumulative drift)
	for bname in _bind_basis:
		var bn := bones.get(bname) as Node3D
		if bn != null:
			bn.transform.basis = _bind_basis[bname]
	var u_r := bones.get("upperarm_r") as Node3D
	var f_r := bones.get("forearm_r") as Node3D
	var h_r := bones.get("hand_r") as Node3D
	if grip_node != null and u_r != null and f_r != null and h_r != null:
		_solve_left_arm_ik(u_r, f_r, h_r, grip_node.global_position, Vector3.DOWN * 1.4 + global_basis.x * 0.7)
	var u_l := bones.get("upperarm_l") as Node3D
	var f_l := bones.get("forearm_l") as Node3D
	var h_l := bones.get("hand_l") as Node3D
	# pistol-style: if foregrip sits behind the grip, both hands hold the grip
	var left_target := fg_node.global_position if fg_node != null else (grip_node.global_position if grip_node != null else Vector3.ZERO)
	if fg_node != null and grip_node != null and _weapon_node != null:
		var fwd := -_weapon_node.global_basis.z
		if (fg_node.global_position - grip_node.global_position).dot(fwd) < 0.0:
			left_target = grip_node.global_position + grip_node.global_basis * Vector3(0.05, -0.015, -0.03)
	if fg_node != null and u_l != null and f_l != null and h_l != null:
		_solve_left_arm_ik(u_l, f_l, h_l, left_target, Vector3.DOWN * 1.4 - global_basis.x * 0.6)

func _solve_left_arm_ik(upper: Node3D, fore: Node3D, hand: Node3D, target: Vector3, pole_dir: Vector3) -> void:
	var root_pos := upper.global_position
	var l1 := upper.global_position.distance_to(fore.global_position)
	var l2 := fore.global_position.distance_to(hand.global_position)
	if l1 < 1e-4 or l2 < 1e-4:
		return

	var to_t := target - root_pos
	var d := clampf(to_t.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.92)
	var dir := to_t.normalized()

	var bend := (pole_dir - dir * pole_dir.dot(dir)).normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var elbow_pos := root_pos + dir * (l1 * cos_a) + bend * (l1 * sin_a)

	_aim_bone_at(upper, fore.global_position, elbow_pos)
	_aim_bone_at(fore, hand.global_position, target)

func _aim_bone_at(bone: Node3D, child_pos: Vector3, target_pos: Vector3) -> void:
	var cur := (child_pos - bone.global_position).normalized()
	var dst := (target_pos - bone.global_position).normalized()
	if cur.length_squared() < 1e-6 or dst.length_squared() < 1e-6:
		return
	var dot := clampf(cur.dot(dst), -1.0, 1.0)
	if dot > 0.9999:
		return
	var axis := cur.cross(dst)
	if axis.length_squared() < 1e-6:
		return
	var q := Quaternion(axis.normalized(), acos(dot))
	bone.global_basis = Basis(q) * bone.global_basis

func take_damage(amount: float, from_pos: Vector3 = Vector3.ZERO, from_attacker: Object = null) -> void:
	if dead:
		return
	take_hit(amount, "torso", from_pos if from_pos != Vector3.ZERO else global_position, Vector3.ZERO, from_attacker)

func take_hit(damage: float, hit_group: String, point: Vector3, dir: Vector3, attacker: Object = null) -> bool:
	if dead:
		return false
	# no friendly fire in team mode
	if attacker != null and is_instance_valid(attacker) and not ffa:
		var atk_team = attacker.get("team")
		if atk_team != null and str(atk_team) == team:
			return false
	if attacker != null:
		_last_attacker = attacker
		if attacker is Node3D:
			_wound_pos = (attacker as Node3D).global_position
			_wound_t = 2.0
	health -= damage * soldier.hit_multiplier(hit_group)
	_last_hit = hit_group
	if limb_hp.has(hit_group):
		limb_hp[hit_group] = float(limb_hp[hit_group]) - damage
	if health <= 0.0:
		_die()
		return true
	if limb_hp.has(hit_group) and float(limb_hp[hit_group]) <= 0.0 and not crippled.get(hit_group, false):
		crippled[hit_group] = true
		if hit_group == "head":
			bleeding = true
	# hit reaction anim on every hit
	var anims: Array = HIT_ANIMS.get(hit_group, ["hit_1"])
	soldier.play_oneshot(anims.pick_random(), "idle")
	return false

func _die() -> void:
	dead = true
	bleeding = false
	_dead_t = 0.0
	deaths += 1
	_respawn_t = RESPAWN_TIME
	# drop weapon? no
	# play death anim
	var anims := DEATH_ANIMS
	soldier.play_death(anims.pick_random())
	# blood? no
	died.emit(_last_attacker, _last_hit)

func _respawn() -> void:
	dead = false
	frozen = false
	cease_fire = false
	_dead_t = 0.0
	_wound_t = 0.0
	_last_attacker = null
	health = max_health
	_reset_limbs()
	_pick_weapon()
	# move to spawn
	if _has_spawn:
		global_transform = _spawn_xf
	else:
		var spawns := get_tree().get_nodes_in_group("red_spawns")
		if spawns.size() > 0:
			var sp = spawns.pick_random()
			global_position = sp.global_position
	velocity = Vector3.ZERO
	_state = "idle"
	_has_seen = false
	_last_seen = Vector3.ZERO
	_lost_t = 0.0
	_search_t = 0.0
	_path = PackedVector3Array()
	_path_i = 0
	_path_t = 0.0
	_path_goal = Vector3.ZERO
	_wish = Vector3.ZERO
	_stuck_t = 0.0
	_avoid_t = 0.0
	_avoid_dir = Vector3.ZERO
	_bloom = 0.0
	_burst = 0
	_burst_t = 1.0
	_recoil_side = 1.0
	_aim_pitch_off = 0.0
	_aim_yaw_off = 0.0
	_burst_left = randi_range(4, 8)
	_jump_cd = 0.0
	_evade_jump_t = randf_range(1.2, 2.6)
	_parkour_t = randf_range(2.5, 5.0)
	_want_jump = false
	_prog_pos = global_position
	_prog_t = 0.0
	_weapon_kick = 0.0
	_weapon_kick_yaw = 0.0
	_aim_node = null
	_has_aim_point = false
	_soft_reset_state()
	_spawn_wander()
	soldier.reset_state()
	# re-enable hit areas
	soldier.set_areas_active(true)

func _soft_reset_state() -> void:
	_strafe_t = 0.0
	_stuck_t = 0.0
	_avoid_t = 0.0
	_state = "idle"
	_combat_t = 0.0

func _attach_weapon() -> void:
	if w.is_empty():
		return
	var model_path: String = w.get("model", "")
	if model_path == "":
		return
	var mesh := load(model_path) as Mesh
	if mesh == null:
		return
	var chest := soldier.rig.get("bones", {}).get("chest") as Node3D
	if chest == null or not is_instance_valid(chest):
		return

	var pivot := Node3D.new()
	pivot.name = "WeaponPivot"
	chest.add_child(pivot)
	pivot.position = Vector3(0.16, 0.14, -0.24)
	_weapon_pivot = pivot

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = "Weapon"
	pivot.add_child(mi)

	var aabb := mesh.get_aabb()
	var center := aabb.get_center()
	var grip_z := lerpf(aabb.end.z, aabb.position.z, 0.35)
	mi.transform = Transform3D(
		Basis.IDENTITY,
		Vector3(-center.x, -aabb.position.y - 0.04, -grip_z)
	)
	_weapon_node = mi

	var grip := Node3D.new()
	grip.name = "Grip"
	pivot.add_child(grip)
	grip.position = Vector3.ZERO

	var fg = w.get("foregrip", null)
	if fg != null:
		var fgm := Node3D.new()
		fgm.name = "Foregrip"
		mi.add_child(fgm)
		fgm.position = fg

	var mz := Node3D.new()
	mz.name = "Muzzle"
	mi.add_child(mz)
	mz.position = w.get("muzzle", Vector3.ZERO)
	_muzzle_node = mz

func _reset_limbs() -> void:
	limb_hp.clear()
	for k in LIMB_HP:
		limb_hp[k] = LIMB_HP[k]
	crippled.clear()
	for k in LIMB_HP:
		crippled[k] = false
	bleeding = false

func _pick_weapon() -> void:
	if force_weapon != "" and Weapons.DATA.has(force_weapon):
		weapon_id = force_weapon
	else:
		weapon_id = WEAPON_POOL.pick_random()
	w = Weapons.DATA.get(weapon_id, {})

extends CharacterBody3D

const GOD_MODE := false

## First-person player: run / crouch / jump, mouse look, weapon slots, raycast shooting
## with per-weapon recoil and spread, limb damage, pickups, kill points, buy menu.

signal stats_changed(title: String, ammo: String, reloading: bool)
signal hit_confirmed(kill: bool, head: bool)
signal vitals_changed(health: float, armor: float, points: int, grenades: int)
signal notice(text: String)
signal died(killer: Object, hit_group: String)
signal respawned

const SOLDIER_SCENE := preload("res://scenes/soldier.tscn")
const START_SLOTS := ["mp5_smg", "m1911_pistol", "ka_bar_knife"]
const GRENADE_SCRIPT := preload("res://scripts/grenade.gd")
const KILL_POINTS := 100
const START_POINTS := 100
const MAX_HEALTH := 100.0
const MAX_ARMOR := 100.0
const RUN_SPEED := 8.5
const CROUCH_SPEED := 3.5
const JUMP_VELOCITY := 6.3
const GRAVITY := 18.0
const ACCEL_GROUND := 30.0
const FRICTION_GROUND := 25.0
const ACCEL_AIR := 8.0
const FRICTION_AIR := 1.0
const MOUSE_SENS := 0.0022
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15
const STAND_EYE := 1.64
const CROUCH_EYE := 1.02
const SWITCH_TIME := 0.36
const MELEE_TIME := 0.45
const MELEE_HIT_TIME := 0.12
const RAY_MASK := 3  # world (1) + hit-zone areas (2)
const RECOVER_PITCH := 0.45
const RECOVER_YAW := 0.35
const BURST_RESET := 0.20
const BLOOM_DECAY := 2.0
const AIM_SENS := 0.32  # mouse sensitivity multiplier while aiming through the scope

var health := MAX_HEALTH
var _last_attacker: Object = null
var armor := 0.0
var points := START_POINTS
var grenades := 0
var team := "blue"
var dead := false
var _respawn_t := 0.0
var _spawn_xf := Transform3D.IDENTITY

var _cam: Camera3D
var _head: Node3D
var _hit_flash_t := 0.0
var _hit_flash_side := 0
var _hit_left: ColorRect
var _hit_right: ColorRect
var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _stand_shape: CapsuleShape3D
var _vm: Node3D
var _body: Soldier
var _effects: Node
var _shop: Shop
var _pickups: Node
var _pause_menu: PauseMenu
var _shop_open := false
var _pitch := 0.0
var _eye_h := STAND_EYE
var _crouching := false
var _slot := 0
var _slots: Array[String] = ["mp5_smg", "m1911_pistol", "ka_bar_knife"]
var _mag := {}
var _reserve := {}
var _cooldown := 0.0
var _reloading := false
var _reload_t := 0.0
var _switch_target := -1
var _switch_t := 0.0
var _switch_swapped := false
var _melee_t := -1.0
var _melee_done := false
var _rec_pitch := 0.0  # camera recoil still to return (radians)
var _rec_yaw := 0.0
var _burst := 0
var _burst_t := 1.0
var _recoil_side := 1.0
var _bloom := 0.0  # extra spread from sustained fire (degrees)
var _was_on_floor := true
var _land_vel := 0.0
var _body_clip := ""
var _fire_blocked := false  # the click that recaptures the mouse must not fire
var _death_cam := false
var _death_cam_t := 0.0
var _aiming := false
var _aim_t := 0.0  # 0 = hip, 1 = full scope
var _base_fov := 75.0


func _ready() -> void:
	Controls.setup()
	add_to_group("player")
	_cam = $Head/Camera
	_base_fov = _cam.fov
	_head = $Head
	_collider = $Collider
	_capsule = _collider.shape
	_vm = $Head/Camera/ViewModel
	_cam.current = true
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(46.0)
	_stand_shape = CapsuleShape3D.new()
	_stand_shape.radius = 0.36
	_stand_shape.height = 1.76
	for id in _slots:
		var d: Dictionary = Weapons.DATA[id]
		_mag[id] = int(d["magazine"])
		_reserve[id] = int(d["reserve"])
	_body = SOLDIER_SCENE.instantiate()
	_body.team = "blue"
	_body.first_person = true
	_body.build_hit_areas = false
	_body.auto_idle = false
	add_child(_body)
	_vm.equip(_slots[_slot])
	# hit flash overlay
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	_hit_left = ColorRect.new()
	_hit_left.color = Color(1.0, 0.15, 0.15, 0.0)
	_hit_left.anchor_left = 0.0
	_hit_left.anchor_right = 0.35
	_hit_left.anchor_top = 0.0
	_hit_left.anchor_bottom = 1.0
	_hit_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_hit_left)
	_hit_right = ColorRect.new()
	_hit_right.color = Color(1.0, 0.15, 0.15, 0.0)
	_hit_right.anchor_left = 0.65
	_hit_right.anchor_right = 1.0
	_hit_right.anchor_top = 0.0
	_hit_right.anchor_bottom = 1.0
	_hit_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_hit_right)
	if Controls.capture_mouse:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


static func _settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and tree.root.has_node("Settings"):
		return tree.root.get_node("Settings")
	return null


func set_effects_parent(node: Node) -> void:
	_effects = node


func set_shop(shop: Shop) -> void:
	_shop = shop


## True while the sniper scope is on: the HUD draws the scope overlay.
func is_scoped() -> bool:
	return _aim_t > 0.55 and not _shop_open and not dead


func set_pickups(node: Node) -> void:
	_pickups = node


func set_pause_menu(menu: PauseMenu) -> void:
	_pause_menu = menu


func _fx() -> Node:
	if _effects != null and is_instance_valid(_effects):
		return _effects
	return get_parent()


# ------------------------------------------------------------------------- stats
func get_stats() -> Array:
	var id: String = _slots[_slot]
	var w: Dictionary = Weapons.DATA[id]
	var ammo := "—"
	if w["kind"] == "gun":
		ammo = "%d / %d" % [int(_mag[id]), int(_reserve[id])]
	return [w["name"], ammo, _reloading]


func _emit_stats() -> void:
	var s := get_stats()
	stats_changed.emit(s[0], s[1], s[2])


func get_vitals() -> Array:
	return [health, armor, points, grenades]


func _emit_vitals() -> void:
	vitals_changed.emit(health, armor, points, grenades)


func get_slots() -> Array:
	return _slots


## Enemy killed by this player: award kill points.
func on_enemy_killed() -> void:
	points += KILL_POINTS
	_emit_vitals()
	notice.emit("Убит: +%d очков" % KILL_POINTS)


## Shop purchase: replaces the primary or secondary weapon and takes it in hand.
func buy_weapon(id: String) -> bool:
	var w: Dictionary = Weapons.DATA.get(id, {})
	if w.is_empty():
		return false
	var price := int(w.get("price", 0))
	var slot := 0 if str(w.get("slot", "primary")) == "primary" else 1
	if _slots[slot] == id or points < price:
		return false
	points -= price
	_slots[slot] = id
	_mag[id] = int(w["magazine"])
	_reserve[id] = int(w["reserve"])
	_slot = slot
	_switch_target = -1
	_reloading = false
	_melee_t = -1.0
	_cooldown = 0.0
	_bloom = 0.0
	_burst = 0
	_rec_pitch = 0.0
	_rec_yaw = 0.0
	_vm.equip(id)
	_emit_stats()
	_emit_vitals()
	return true


# ------------------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if dead:
		# after death only the camera remains; allow only pause
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _pause_menu != null:
			_pause_menu.toggle()
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and not _shop_open and not dead:
		var mm := event as InputEventMouseMotion
		var sens := MOUSE_SENS
		var s := _settings()
		if s != null:
			sens = float(s.mouse_sensitivity)
		sens *= lerpf(1.0, AIM_SENS, _aim_t)
		rotate_y(-mm.relative.x * sens)
		_pitch = clampf(_pitch - mm.relative.y * sens, deg_to_rad(-88.0), deg_to_rad(88.0))
		_head.rotation.x = _pitch
		_vm.add_look(mm.relative)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _shop_open and _shop != null:
			_shop.close()
		elif _pause_menu != null:
			_pause_menu.toggle()
		elif Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("shop"):
		_toggle_shop()
	elif event is InputEventMouseButton and event.pressed:
		if _shop_open:
			return
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			if event.button_index == MOUSE_BUTTON_LEFT and Controls.capture_mouse:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				_fire_blocked = true
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_request_slot((_slot + 1) % _slots.size())
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_request_slot((_slot - 1 + _slots.size()) % _slots.size())


func _toggle_shop() -> void:
	if _shop == null:
		return
	if _shop.is_open():
		_shop.close()
	else:
		_shop.open()


## Called by the shop: freeze the player and free the mouse while the menu is open.
func set_shop_open(on: bool) -> void:
	_shop_open = on
	if on:
		_aiming = false
		velocity.x = 0.0
		velocity.z = 0.0
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		if Controls.capture_mouse:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_fire_blocked = true


func _physics_process(delta: float) -> void:
	if dead:
		_respawn_t -= delta
		velocity = Vector3.ZERO
		if _death_cam:
			_death_cam_t = minf(_death_cam_t + delta, 1.6)
			var t := _death_cam_t / 1.6
			var local_pos := Vector3(0.0, lerpf(1.64, 2.0, t), lerpf(0.0, 4.0, t))
			# keep the third-person death camera out of walls
			var from_g := global_transform * Vector3(0.0, 1.6, 0.0)
			var desired_g := global_transform * local_pos
			var q := PhysicsRayQueryParameters3D.create(from_g, desired_g, 1)
			q.exclude = [get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				var safe_g: Vector3 = hit["position"] + (hit["normal"] as Vector3) * 0.3
				local_pos = global_transform.affine_inverse() * safe_g
			_head.position = local_pos
			_head.rotation = Vector3(lerpf(_pitch, deg_to_rad(20.0), t), 0.0, 0.0)
		if _respawn_t <= 0.0:
			_respawn()
		return
	if _shop_open:
		return
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED and Controls.capture_mouse:
		return
	_handle_weapon_input()
	_move(delta)
	_update_timers(delta)
	_update_hit_flash(delta)
	_update_body()
	_update_camera()


# ------------------------------------------------------------------- movement
func _move(delta: float) -> void:
	var on_floor := is_on_floor()
	if not on_floor:
		_land_vel = velocity.y
	var want_crouch := Input.is_action_pressed("crouch")
	if want_crouch and not _crouching:
		_set_crouch(true)
	elif not want_crouch and _crouching and _can_stand():
		_set_crouch(false)
	var dir2 := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_local := Vector3(dir2.x, 0.0, dir2.y)
	var wish := transform.basis * wish_local
	wish.y = 0.0
	var wish_len := minf(1.0, wish.length())
	if wish_len > 0.001:
		wish = wish.normalized() * wish_len
	var top_speed := CROUCH_SPEED if _crouching else RUN_SPEED
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if wish_len > 0.05:
		hv = hv.move_toward(wish * top_speed, (ACCEL_GROUND if on_floor else ACCEL_AIR) * delta)
	else:
		hv = hv.move_toward(Vector3.ZERO, (FRICTION_GROUND if on_floor else FRICTION_AIR) * delta)
	if on_floor and Input.is_action_just_pressed("jump"):
		if not _crouching:
			velocity.y = JUMP_VELOCITY
		elif _can_stand():
			_set_crouch(false)
			velocity.y = JUMP_VELOCITY
	if not on_floor:
		velocity.y -= GRAVITY * delta
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		_vm.on_land(clampf(absf(_land_vel) / 10.0, 0.2, 1.0))
	_was_on_floor = is_on_floor()


func _set_crouch(on: bool) -> void:
	_crouching = on
	var h := CROUCH_HEIGHT if on else STAND_HEIGHT
	_capsule.height = h
	_collider.position.y = h * 0.5


func _can_stand() -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _stand_shape
	params.transform = Transform3D(Basis(), global_position + Vector3(0.0, STAND_HEIGHT * 0.5 + 0.03, 0.0))
	params.collision_mask = 1
	params.exclude = [get_rid()]
	var hits := get_world_3d().direct_space_state.intersect_shape(params, 1)
	return hits.is_empty()


func _update_camera() -> void:
	var dt := get_physics_process_delta_time()
	var target := CROUCH_EYE if _crouching else STAND_EYE
	_eye_h = lerpf(_eye_h, target, 1.0 - exp(-18.0 * dt))
	_head.position.y = _eye_h
	# scope zoom: smooth FOV change, the viewmodel hides while scoped
	var cur_w: Dictionary = Weapons.DATA[_slots[_slot]]
	_aim_t = move_toward(_aim_t, 1.0 if _aiming else 0.0, dt * 7.0)
	var aim_fov := float(cur_w.get("aim_fov", _base_fov))
	_cam.fov = lerpf(_base_fov, aim_fov, smoothstep(0.0, 1.0, _aim_t))
	if _vm != null:
		_vm.visible = _aim_t < 0.5
	# Return most of the recoil to the view (pitch down and yaw back).
	if absf(_rec_pitch) > 0.0 or absf(_rec_yaw) > 0.0:
		var k := 1.0 - exp(-9.0 * dt)
		if absf(_rec_pitch) > 0.0:
			var sp := _rec_pitch * k + signf(_rec_pitch) * 0.00002
			sp = sp if absf(sp) < absf(_rec_pitch) else _rec_pitch
			_pitch = clampf(_pitch - sp, deg_to_rad(-88.0), deg_to_rad(88.0))
			_rec_pitch -= sp
			_head.rotation.x = _pitch
		if absf(_rec_yaw) > 0.0:
			var sy := _rec_yaw * k + signf(_rec_yaw) * 0.00002
			sy = sy if absf(sy) < absf(_rec_yaw) else _rec_yaw
			rotate_y(-sy)
			_rec_yaw -= sy


func _update_body() -> void:
	var hs := Vector2(velocity.x, velocity.z).length()
	_vm.set_motion(hs / RUN_SPEED, is_on_floor())
	var clip := "idle"
	var speed := 1.0
	if not is_on_floor():
		clip = "jump"
	elif _crouching:
		if hs > 0.6:
			clip = "crouch_run"
			speed = clampf(hs / CROUCH_SPEED, 0.55, 1.5)
		else:
			clip = "crouch_idle"
	elif hs > 0.6:
		clip = "run"
		speed = clampf(hs / RUN_SPEED, 0.55, 1.5)
	if _body == null or _body.anim == null:
		return
	if clip != _body_clip:
		_body_clip = clip
		_body.anim.play(clip, 0.12, 1.0)
	_body.anim.speed_scale = speed


# --------------------------------------------------------------------- weapons
func _handle_weapon_input() -> void:
	if Input.is_action_just_pressed("weapon_1"):
		_request_slot(0)
	if Input.is_action_just_pressed("weapon_2"):
		_request_slot(1)
	if Input.is_action_just_pressed("weapon_3"):
		_request_slot(2)
	if Input.is_action_just_pressed("weapon_next"):
		_request_slot((_slot + 1) % _slots.size())
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	if Input.is_action_just_pressed("grenade"):
		_throw_grenade()
	# aim mode (scope) only for weapons with aim_fov
	var cur_w: Dictionary = Weapons.DATA[_slots[_slot]]
	_aiming = Input.is_action_pressed("aim") and float(cur_w.get("aim_fov", 0.0)) > 0.0 and _switch_target < 0 and _melee_t < 0.0 and not _reloading
	if _switch_target >= 0 or _melee_t >= 0.0 or _reloading:
		return
	if _fire_blocked:
		if not Input.is_action_pressed("shoot"):
			_fire_blocked = false
		return
	var id: String = _slots[_slot]
	var w: Dictionary = Weapons.DATA[id]
	if Input.is_action_just_pressed("shoot"):
		fire(id, w)
	elif w["auto"] and Input.is_action_pressed("shoot"):
		fire(id, w)


func fire(id: String, w: Dictionary) -> void:
	if dead or _cooldown > 0.0 or _switch_target >= 0:
		return
	if w["kind"] == "melee":
		_cooldown = w["fire_interval"]
		_melee_t = 0.0
		_melee_done = false
		_vm.start_melee(MELEE_TIME)
		return
	var mag: int = int(_mag[id])
	if mag <= 0:
		_start_reload()
		return
	_mag[id] = mag - 1
	_cooldown = w["fire_interval"]
	# Spread: base cone of the weapon + bloom from sustained fire, wider on the move or in the air.
	var spread := deg_to_rad(float(w["spread_deg"]) * 1.5 + _bloom * 1.4)
	if not is_on_floor():
		spread *= 2.5
	elif _crouching:
		spread *= 0.65
	elif Vector2(velocity.x, velocity.z).length() > 1.0:
		spread *= 1.6
	# Recoil: every shot in a burst climbs a little more and jumps to a new side.
	_burst = _burst + 1 if _burst_t < BURST_RESET else 0
	_burst_t = 0.0
	var growth := 1.0 + minf(float(_burst), 15.0) * 0.12
	var move_mul := 1.3 if Vector2(velocity.x, velocity.z).length() > 1.0 else 1.0
	var rp: float = float(w["recoil_pitch"]) * 2.5 * growth * move_mul * (0.8 if _crouching else 1.0)
	if randf() < 0.65:
		_recoil_side = -_recoil_side
	var yaw_growth := 1.0 + minf(float(_burst), 15.0) * 0.08
	var yaw_deg: float = float(w["recoil_yaw"]) * 2.2 * randf_range(0.45, 1.0) * _recoil_side * yaw_growth * move_mul * (0.85 if _crouching else 1.0)
	# capture aim BEFORE recoil so the shot goes where the player aimed
	var origin := _cam.global_position
	var dir := -_cam.global_transform.basis.z
	var muzzle: Vector3 = _vm.muzzle_global()
	for i in int(w["pellets"]):
		var d := _spread_dir(dir, spread)
		var res := _ray(origin, d, float(w["range"]))
		var end: Vector3 = origin + d * float(w["range"])
		if res.has("position"):
			end = res["position"]
			_on_bullet_hit(res, float(w["damage"]), d, true, self)
		Tracer.spawn(_fx(), muzzle, end)
		if w["kind"] == "gun":
			var right := _cam.global_transform.basis.x
			var back := _cam.global_transform.basis.z
			Casing.spawn(_fx(), muzzle + right * 0.04, right, back)
	# apply recoil AFTER the shot
	_pitch = clampf(_pitch + deg_to_rad(rp), deg_to_rad(-88.0), deg_to_rad(88.0))
	_rec_pitch += deg_to_rad(rp) * RECOVER_PITCH
	rotate_y(deg_to_rad(yaw_deg))
	_rec_yaw += deg_to_rad(yaw_deg) * RECOVER_YAW
	_rec_pitch = clampf(_rec_pitch, deg_to_rad(-12.0), deg_to_rad(12.0))
	_rec_yaw = clampf(_rec_yaw, deg_to_rad(-8.0), deg_to_rad(8.0))
	_head.rotation.x = _pitch
	_vm.kick(float(w["recoil_kick"]) * 2.2, _recoil_side, float(w["recoil_yaw"]) * 2.2)
	if id == "remington_870":
		_vm.start_pump(0.5)
	elif id == "awm_sniper":
		_vm.start_bolt(0.7)
	_bloom = minf(_bloom + float(w["spread_growth"]) * 1.4, float(w["spread_max"]) * 1.4)
	_emit_stats()


func _spread_dir(dir: Vector3, spread_rad: float) -> Vector3:
	var r := tan(spread_rad) * sqrt(randf())
	var a := randf() * TAU
	var right := dir.cross(Vector3.UP)
	if right.length_squared() < 1e-6:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := right.cross(dir).normalized()
	return (dir + right * (cos(a) * r) + up * (sin(a) * r)).normalized()


func _ray(origin: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * reach, RAY_MASK)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _on_bullet_hit(res: Dictionary, damage: float, dir: Vector3, mark_world := true, attacker: Object = null) -> void:
	var col = res["collider"]
	if col is Area3D and col.has_meta("hit_group"):
		var target = col.get_meta("soldier")
		if target != null and is_instance_valid(target) and target.has_method("take_hit"):
			# no friendly fire in team mode
			if target is Enemy and not target.ffa and target.team == team:
				return
			var group: String = col.get_meta("hit_group")
			var killed: bool = target.take_hit(damage, group, res["position"], dir, attacker)
			hit_confirmed.emit(killed, group == "head")
			var power: float = 1.5 if group == "head" else (1.0 if group == "torso" or group == "pelvis" else 0.7)
			Fx.blood_hit(_fx(), res["position"], res["normal"], dir, power)
		return
	# Scene object: gray puff + dust + a pooled bullet mark on the surface.
	Impact.spawn(_fx(), res["position"], res["normal"])
	Dust.spawn(_fx(), res["position"], res["normal"])
	if mark_world:
		Fx.bullet_mark(_fx(), res["position"], res["normal"])


func _throw_grenade() -> void:
	if dead or grenades <= 0:
		return
	grenades -= 1
	_emit_vitals()
	var g := GRENADE_SCRIPT.new()
	var scene := get_tree().current_scene
	scene.add_child(g)
	g.global_position = _cam.global_position + (-_cam.global_transform.basis.z) * 0.6 + Vector3(0.0, -0.1, 0.0)
	var fwd := -_cam.global_transform.basis.z
	g.linear_velocity = (fwd + Vector3(0.0, 0.35, 0.0)).normalized() * 14.0
	notice.emit("Граната брошена")

func _start_reload() -> void:
	if _reloading or _switch_target >= 0 or _melee_t >= 0.0:
		return
	var id: String = _slots[_slot]
	var w: Dictionary = Weapons.DATA[id]
	if w["kind"] != "gun":
		return
	if int(_mag[id]) >= int(w["magazine"]) or int(_reserve[id]) <= 0:
		return
	_aiming = false
	_reloading = true
	_reload_t = w["reload_time"]
	_vm.start_reload(w["reload_time"])
	_emit_stats()


func _request_slot(slot: int) -> void:
	if slot == _slot or _switch_target >= 0 or _melee_t >= 0.0:
		return
	if slot < 0 or slot >= _slots.size():
		return
	if _reloading:
		_reloading = false
		_emit_stats()
	_switch_target = slot
	_switch_t = 0.0
	_switch_swapped = false
	_vm.start_switch(SWITCH_TIME)


func _update_timers(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_burst_t += delta
	_bloom = move_toward(_bloom, 0.0, BLOOM_DECAY * delta)
	if _switch_target >= 0:
		_switch_t += delta
		if not _switch_swapped and _switch_t >= SWITCH_TIME * 0.5:
			_switch_swapped = true
			_slot = _switch_target
			_vm.equip(_slots[_slot])
			_emit_stats()
		if _switch_t >= SWITCH_TIME:
			_switch_target = -1
	if _reloading:
		_reload_t -= delta
		if _reload_t <= 0.0:
			_reloading = false
			var id: String = _slots[_slot]
			var w: Dictionary = Weapons.DATA[id]
			var need: int = int(w["magazine"]) - int(_mag[id])
			var take: int = mini(need, int(_reserve[id]))
			_mag[id] = int(_mag[id]) + take
			_reserve[id] = int(_reserve[id]) - take
			_emit_stats()
	if _melee_t >= 0.0:
		_melee_t += delta
		if not _melee_done and _melee_t >= MELEE_HIT_TIME:
			_melee_done = true
			var origin := _cam.global_position
			var dir := -_cam.global_transform.basis.z
			var w: Dictionary = Weapons.DATA[_slots[_slot]]
			var res := _ray(origin, dir, w["range"])
			var end: Vector3 = origin + dir * float(w["range"])
			if res.has("position"):
				end = res["position"]
				_on_bullet_hit(res, float(w["damage"]), dir, false, self)
			Tracer.spawn(_fx(), _vm.muzzle_global(), end, 0.012)
		if _melee_t >= MELEE_TIME:
			_melee_t = -1.0

func _update_hit_flash(delta: float) -> void:
	if _hit_flash_t <= 0.0:
		_hit_left.color.a = 0.0
		_hit_right.color.a = 0.0
		return
	_hit_flash_t = maxf(0.0, _hit_flash_t - delta)
	var a := _hit_flash_t / 0.45 * 0.55
	if _hit_flash_side > 0:
		_hit_right.color.a = a
		_hit_left.color.a = 0.0
	elif _hit_flash_side < 0:
		_hit_left.color.a = a
		_hit_right.color.a = 0.0
	else:
		_hit_left.color.a = a * 0.6
		_hit_right.color.a = a * 0.6


# --------------------------------------------------------------------- pickups
## Applies a map pickup to the player. Returns false when it would have no effect
## (full health, full ammo, full armor) so the pickup stays on the map.
func apply_pickup(type: String) -> bool:
	match type:
		"medkit":
			if health >= MAX_HEALTH:
				return false
			var before := health
			health = minf(MAX_HEALTH, health + 50.0)
			_vitals_notice("Аптечка: +%d здоровья" % int(round(health - before)))
			return true
		"ammo":
			var added := 0
			for id in _slots:
				var w: Dictionary = Weapons.DATA[id]
				if w["kind"] != "gun":
					continue
				var cap := int(w["reserve"])
				var cur := int(_reserve[id])
				var new_value := mini(cap, cur + int(w["magazine"]) * 2)
				_reserve[id] = new_value
				added += new_value - cur
			if added <= 0:
				return false
			_emit_stats()
			_vitals_notice("Патроны: +%d" % added)
			return true
		"armor":
			if armor >= MAX_ARMOR:
				return false
			armor = MAX_ARMOR
			_vitals_notice("Бронежилет: броня %d" % int(armor))
			return true
		"helmet":
			if armor >= MAX_ARMOR:
				return false
			armor = minf(MAX_ARMOR, armor + 35.0)
			_vitals_notice("Шлем: +35 брони")
			return true
		"grenade":
			grenades += 1
			_vitals_notice("Гранаты: %d" % grenades)
			return true
	return false


func _die() -> void:
	dead = true
	velocity = Vector3.ZERO
	health = 0.0
	_emit_vitals()
	_respawn_t = 3.0
	_death_cam = true
	_death_cam_t = 0.0
	_aiming = false
	_aim_t = 0.0
	_cam.fov = _base_fov
	if _body != null:
		var anims := ["death_1", "death_2", "death_3", "death_4"]
		_body.play_death(anims.pick_random())
		# show the body in third person so the death animation is visible
		for m in _body.rig.get("meshes", []):
			m["node"].visible = true
	if _vm != null:
		_vm.visible = false
	# emit last: the match rules may override the respawn timer and camera
	died.emit(_last_attacker, "")

func _respawn() -> void:
	dead = false
	health = MAX_HEALTH
	armor = 0.0
	_last_attacker = null
	global_transform = _spawn_xf
	_respawn_t = 0.0
	_death_cam = false
	_death_cam_t = 0.0
	_aiming = false
	_aim_t = 0.0
	_cam.fov = _base_fov
	_pitch = 0.0
	_head.position = Vector3(0.0, STAND_EYE, 0.0)
	_head.rotation = Vector3.ZERO
	if _body != null:
		_body.visible = true
		_body.reset_state()
		if _body.first_person:
			for m in _body.rig.get("meshes", []):
				if SoldierRig.FP_HIDDEN.has(m["bone"]):
					m["node"].visible = false
	_body_clip = ""
	if _vm != null:
		_vm.visible = true
	_emit_vitals()
	respawned.emit()

func _vitals_notice(text: String) -> void:
	_emit_vitals()
	notice.emit(text)


## Player damage: body armor takes half. Death triggers respawn.
func take_damage(amount: float, from_pos: Vector3 = Vector3.ZERO, from_attacker: Object = null) -> void:
	if GOD_MODE:
		return
	if dead or amount <= 0.0:
		return
	if from_attacker != null:
		_last_attacker = from_attacker
	if armor > 0.0:
		var absorbed := minf(armor, amount * 0.5)
		armor -= absorbed
		amount -= absorbed
	health = maxf(0.0, health - amount)
	_emit_vitals()
	# hit flash from the side
	if from_pos != Vector3.ZERO:
		var rel := from_pos - global_position
		var side_dot := global_transform.basis.x.dot(rel)
		_hit_flash_side = 1 if side_dot > 0.0 else -1
	else:
		_hit_flash_side = 0
	_hit_flash_t = 0.45
	if health <= 0.0:
		_die()

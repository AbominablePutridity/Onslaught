class_name Soldier
extends Node3D
## Character model: rigid-part rig + hit-zone colliders (Area3D per bone) + animations.
## Used for enemies and for the player's body model.

@export var team := "red"
@export var first_person := false
@export var build_hit_areas := true
@export var auto_idle := true

var rig: Dictionary = {}
var skel: Dictionary = {}
var anim: AnimationPlayer
var hit_owner: Object = null

var _areas: Array[Area3D] = []
var _dead := false
var _wounded := false


func _ready() -> void:
	skel = SoldierRig.load_skeleton(team)
	rig = SoldierRig.build(team)
	add_child(rig["root"])
	anim = SoldierRig.build_animation_player(rig)
	if first_person:
		for m in rig["meshes"]:
			if SoldierRig.FP_HIDDEN.has(m["bone"]):
				m["node"].visible = false
	if build_hit_areas:
		_make_hit_areas()
	if auto_idle:
		anim.play("idle")


func _make_hit_areas() -> void:
	var accum: Dictionary = rig["accum"]
	var bones: Dictionary = rig["bones"]
	for b in skel["bones"]:
		var radius: float = float(b.get("collider_radius", 0.0))
		var group = b.get("hit_group")
		if group == null or radius <= 0.0:
			continue
		var bname: String = b["name"]
		var p0 := Vector3(b["position"][0], b["position"][1], b["position"][2])
		var p1 := Vector3(b["tail"][0], b["tail"][1], b["tail"][2])
		var seg := p1 - p0
		var seg_len := maxf(seg.length(), 0.04)
		var y := seg.normalized()
		var ref := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK
		var x := ref.cross(y).normalized()
		var z := x.cross(y).normalized()
		var shape := CapsuleShape3D.new()
		shape.radius = radius
		shape.height = seg_len + radius * 2.0
		var cap_xf := Transform3D(Basis(x, y, z), (p0 + p1) * 0.5)
		var area := Area3D.new()
		area.name = "Hit_" + bname
		area.collision_layer = 2
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = (accum[bname] as Transform3D).affine_inverse() * cap_xf
		area.add_child(cs)
		area.set_meta("hit_group", group)
		area.set_meta("soldier", hit_owner if hit_owner != null else self)
		(bones[bname] as Node3D).add_child(area)
		_areas.append(area)


func hit_multiplier(group: String) -> float:
	var hg: Dictionary = skel.get("hit_groups", {})
	if hg.has(group):
		return float(hg[group].get("damage_multiplier", 1.0))
	return 1.0


func set_areas_active(on: bool) -> void:
	for a in _areas:
		a.collision_layer = 2 if on else 0


## Play a one-shot clip (hit reaction) and return to the given loop afterwards.
func play_oneshot(anim_name: String, return_to := "idle") -> void:
	if anim == null or not anim.has_animation(anim_name) or _dead or _wounded:
		return
	anim.speed_scale = 1.0
	anim.play(anim_name, 0.06)
	if return_to != "":
		anim.queue(return_to)


## Play a death clip and hold its last frame; hit areas are switched off.
func play_death(anim_name: String) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	_dead = true
	_wounded = false
	set_areas_active(false)
	anim.speed_scale = 2.0
	anim.play(anim_name, 0.07)


## Wounded: stays down on one knee and keeps the clip until death or respawn.
func play_wounded() -> void:
	if anim == null or _dead:
		return
	_wounded = true
	anim.speed_scale = 1.0
	anim.play("crouch_idle", 0.15)


func reset_state() -> void:
	_dead = false
	_wounded = false
	set_areas_active(true)
	anim.speed_scale = 1.0
	anim.play("idle", 0.1)

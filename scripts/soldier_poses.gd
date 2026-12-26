class_name SoldierPoses
extends RefCounted
## Procedural character poses. Every pose is a {bone: Basis} map, relative to the rest pose.
## Convention: rx(+) leans back / leg back, rx(-) leans forward; legs rx(+) swings forward;
## knee = shin rx(-); arms use SoldierRig.arm(side, forward_pitch, out).

const PELVIS := SoldierRig.PELVIS_REST
const CROUCH_Y := 0.59


static func _res(pose: Dictionary, pelvis: Vector3 = PELVIS) -> Dictionary:
	return {"pose": pose, "pelvis": pelvis}


static func _crouch_pelvis(dy: float = 0.0) -> Vector3:
	return Vector3(0.0, CROUCH_Y + dy, 0.0)


static func pose_combat_idle(t: float) -> Dictionary:
	var b := sin(t * TAU)
	# CS-style stance: half-turned body, weight forward, weapon fixed at upper chest.
	var pose := {
		"pelvis": SoldierRig.ry(-22.0),
		"spine": SoldierRig.rx(-12.0) * SoldierRig.ry(-12.0),
		"chest": SoldierRig.rx(-14.0 - 1.0 * b) * SoldierRig.ry(-16.0),
		"head": SoldierRig.rx(0.0) * SoldierRig.ry(50.0),
		"thigh_l": SoldierRig.rx(26.0) * SoldierRig.ry(-4.0),
		"thigh_r": SoldierRig.rx(-8.0) * SoldierRig.ry(32.0),
		"shin_l": SoldierRig.rx(-46.0),
		"shin_r": SoldierRig.rx(-40.0),
		"foot_l": SoldierRig.rx(20.0),
		"foot_r": SoldierRig.rx(18.0) * SoldierRig.ry(32.0),
		"upperarm_r": SoldierRig.arm(1.0, 62.0 + 1.0 * b, -8.0),
		"forearm_r": SoldierRig.rx(-42.0) * SoldierRig.ry(-14.0 + 1.0 * b),
		"upperarm_l": SoldierRig.arm(-1.0, 68.0 + 1.0 * b, -18.0),
		"forearm_l": SoldierRig.rx(-32.0) * SoldierRig.ry(24.0 + 1.0 * b),
	}
	return _res(pose, PELVIS + Vector3(0.0, -0.006 * b, 0.0))


static func pose_combat_run(t: float) -> Dictionary:
	var p := t * TAU
	var sl := sin(p)
	var sr := sin(p + PI)
	var pose := {
		"pelvis": SoldierRig.ry(-22.0 - 3.0 * sl),
		"spine": SoldierRig.rx(-12.0) * SoldierRig.ry(-12.0 + 4.0 * sl),
		"chest": SoldierRig.rx(-14.0) * SoldierRig.ry(-16.0 + 4.0 * sl),
		"head": SoldierRig.rx(0.0) * SoldierRig.ry(50.0 - 5.0 * sl),
		"thigh_l": SoldierRig.rx(30.0 + 20.0 * sl) * SoldierRig.ry(-4.0),
		"thigh_r": SoldierRig.rx(30.0 + 20.0 * sr) * SoldierRig.ry(32.0),
		"shin_l": SoldierRig.rx(-55.0 - 6.0 * sl),
		"shin_r": SoldierRig.rx(-55.0 - 6.0 * sr),
		"foot_l": SoldierRig.rx(24.0 + 6.0 * sl),
		"foot_r": SoldierRig.rx(24.0 + 6.0 * sr) * SoldierRig.ry(32.0),
		"upperarm_r": SoldierRig.arm(1.0, 62.0 + 3.0 * sl, -8.0),
		"upperarm_l": SoldierRig.arm(-1.0, 68.0 - 3.0 * sl, -18.0),
		"forearm_r": SoldierRig.rx(-42.0) * SoldierRig.ry(-14.0 + 3.0 * sl),
		"forearm_l": SoldierRig.rx(-32.0) * SoldierRig.ry(24.0 - 3.0 * sl),
	}
	var bob := -0.02 - 0.015 * cos(p * 2.0)
	return _res(pose, PELVIS + Vector3(0.0, bob, 0.0))


## Relaxed standing pose with breathing (breath in -1..1).
static func _stand(breath: float = 0.0) -> Dictionary:
	var p := {
		"chest": SoldierRig.rx(-1.5 - 1.0 * breath),
		"head": SoldierRig.rx(1.0 + 0.8 * breath),
		"upperarm_r": SoldierRig.arm(1.0, 7.0 + 1.5 * breath, 9.0),
		"upperarm_l": SoldierRig.arm(-1.0, 7.0 + 1.5 * breath, 9.0),
		"forearm_r": SoldierRig.ry(16.0 + 1.5 * breath),
		"forearm_l": SoldierRig.ry(-(16.0 + 1.5 * breath)),
	}
	return _res(p)


static func pose_idle(t: float) -> Dictionary:
	return _stand(sin(t * TAU))


static func pose_run(t: float) -> Dictionary:
	var p := t * TAU
	var sl := sin(p)
	var sr := sin(p + PI)
	var kl := 16.0 + 12.0 * sin(p + 0.5) + 50.0 * maxf(0.0, sin(p + 3.4))
	var kr := 16.0 + 12.0 * sin(p + PI + 0.5) + 50.0 * maxf(0.0, sin(p + PI + 3.4))
	var pose := {
		"pelvis": SoldierRig.ry(-7.0 * sl),
		"spine": SoldierRig.rx(-5.0) * SoldierRig.ry(4.0 * sl),
		"chest": SoldierRig.rx(-8.0) * SoldierRig.ry(10.0 * sl),
		"head": SoldierRig.rx(9.0) * SoldierRig.ry(-5.0 * sl),
		"thigh_l": SoldierRig.rx(40.0 * sl),
		"thigh_r": SoldierRig.rx(40.0 * sr),
		"shin_l": SoldierRig.rx(-kl),
		"shin_r": SoldierRig.rx(-kr),
		"foot_l": SoldierRig.rx(-5.0 + 12.0 * sin(p + 0.9)),
		"foot_r": SoldierRig.rx(-5.0 + 12.0 * sin(p + PI + 0.9)),
		"upperarm_r": SoldierRig.arm(1.0, 8.0 + 32.0 * sl, 11.0),
		"upperarm_l": SoldierRig.arm(-1.0, 8.0 - 32.0 * sl, 11.0),
		"forearm_r": SoldierRig.ry(58.0 + 14.0 * sl),
		"forearm_l": SoldierRig.ry(-(58.0 - 14.0 * sl)),
	}
	var bob := -0.03 - 0.028 * cos(p * 2.0)
	return _res(pose, PELVIS + Vector3(0.0, bob, 0.0))


static func pose_crouch_idle(t: float) -> Dictionary:
	var b := sin(t * TAU)
	var pose := {
		"spine": SoldierRig.rx(-12.0 - 1.0 * b),
		"chest": SoldierRig.rx(-10.0 - 1.0 * b),
		"head": SoldierRig.rx(16.0),
		"thigh_l": SoldierRig.rx(74.0),
		"thigh_r": SoldierRig.rx(74.0),
		"shin_l": SoldierRig.rx(-107.0),
		"shin_r": SoldierRig.rx(-107.0),
		"foot_l": SoldierRig.rx(33.0),
		"foot_r": SoldierRig.rx(33.0),
		"upperarm_r": SoldierRig.arm(1.0, 34.0 + 1.5 * b, 16.0),
		"upperarm_l": SoldierRig.arm(-1.0, 34.0 + 1.5 * b, 16.0),
		"forearm_r": SoldierRig.ry(72.0),
		"forearm_l": SoldierRig.ry(-72.0),
	}
	return _res(pose, _crouch_pelvis(-0.003 * b))


static func pose_crouch_run(t: float) -> Dictionary:
	var p := t * TAU
	var sl := sin(p)
	var sr := sin(p + PI)
	var pose := {
		"spine": SoldierRig.rx(-15.0),
		"chest": SoldierRig.rx(-11.0) * SoldierRig.ry(7.0 * sl),
		"head": SoldierRig.rx(17.0),
		"thigh_l": SoldierRig.rx(74.0 + 24.0 * sl),
		"thigh_r": SoldierRig.rx(74.0 + 24.0 * sr),
		"shin_l": SoldierRig.rx(-107.0 - 3.0 * sl),
		"shin_r": SoldierRig.rx(-107.0 - 3.0 * sr),
		"foot_l": SoldierRig.rx(33.0 + 6.0 * sl),
		"foot_r": SoldierRig.rx(33.0 + 6.0 * sr),
		"upperarm_r": SoldierRig.arm(1.0, 34.0 + 18.0 * sl, 16.0),
		"upperarm_l": SoldierRig.arm(-1.0, 34.0 - 18.0 * sl, 16.0),
		"forearm_r": SoldierRig.ry(72.0 + 8.0 * sl),
		"forearm_l": SoldierRig.ry(-(72.0 - 8.0 * sl)),
	}
	return _res(pose, _crouch_pelvis(0.012 * cos(p * 2.0)))


static func pose_jump(t: float) -> Dictionary:
	var b := sin(t * TAU)
	var pose := {
		"spine": SoldierRig.rx(-5.0),
		"chest": SoldierRig.rx(-5.0 + 1.5 * b),
		"head": SoldierRig.rx(7.0),
		"thigh_l": SoldierRig.rx(40.0 + 4.0 * b),
		"shin_l": SoldierRig.rx(-62.0 - 4.0 * b),
		"foot_l": SoldierRig.rx(-10.0),
		"thigh_r": SoldierRig.rx(10.0 - 4.0 * b),
		"shin_r": SoldierRig.rx(-44.0 + 4.0 * b),
		"foot_r": SoldierRig.rx(-18.0),
		"upperarm_r": SoldierRig.arm(1.0, 26.0 + 3.0 * b, 34.0),
		"upperarm_l": SoldierRig.arm(-1.0, 26.0 + 3.0 * b, 34.0),
		"forearm_r": SoldierRig.ry(50.0),
		"forearm_l": SoldierRig.ry(-50.0),
	}
	return _res(pose, PELVIS + Vector3(0.0, 0.02 + 0.01 * b, 0.0))


static func clip_defs() -> Array:
	var defs: Array = [
		{"name": "idle", "length": 2.4, "loop": true, "samples": 24, "fn": SoldierPoses.pose_idle},
		{"name": "run", "length": 0.56, "loop": true, "samples": 16, "fn": SoldierPoses.pose_run},
		{"name": "crouch_idle", "length": 2.4, "loop": true, "samples": 24, "fn": SoldierPoses.pose_crouch_idle},
		{"name": "crouch_run", "length": 0.64, "loop": true, "samples": 16, "fn": SoldierPoses.pose_crouch_run},
		{"name": "jump", "length": 0.72, "loop": true, "samples": 12, "fn": SoldierPoses.pose_jump},
		{"name": "combat_idle", "length": 2.4, "loop": true, "samples": 24, "fn": SoldierPoses.pose_combat_idle},
		{"name": "combat_run", "length": 0.6, "loop": true, "samples": 16, "fn": SoldierPoses.pose_combat_run},
	]
	defs.append_array(SoldierClips.all())
	return defs

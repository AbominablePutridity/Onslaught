class_name SoldierClips
extends RefCounted
## Keyframe character clips: reload, wound reactions (hit_*) and deaths (death_*).
## Frames: character faces -Z, falls backward toward +Z.

const PELVIS := SoldierRig.PELVIS_REST


static func _rx(d: float) -> Basis:
	return SoldierRig.rx(d)


static func _ry(d: float) -> Basis:
	return SoldierRig.ry(d)


static func _rz(d: float) -> Basis:
	return SoldierRig.rz(d)


static func _arm(side: float, pitch: float, out: float) -> Basis:
	return SoldierRig.arm(side, pitch, out)


static func _clip(clip_name: String, length: float, keys: Array) -> Dictionary:
	return {"name": clip_name, "length": length, "loop": false, "keys": keys}


static func all() -> Array:
	var defs: Array = []
	defs.append(_clip("reload", 1.8, reload_keys()))
	defs.append(_clip("hit_1", 0.5, hit_1_keys()))
	defs.append(_clip("hit_2", 0.55, hit_2_keys()))
	defs.append(_clip("hit_3", 0.6, hit_3_keys()))
	defs.append(_clip("hit_4", 0.5, hit_4_keys()))
	defs.append(_clip("death_1", 1.5, death_1_keys()))
	defs.append(_clip("death_2", 1.45, death_2_keys()))
	defs.append(_clip("death_3", 1.6, death_3_keys()))
	defs.append(_clip("death_4", 2.1, death_4_keys()))
	return defs


# ------------------------------------------------------------------------ reload
static func reload_keys() -> Array:
	var stand: Dictionary = SoldierPoses._stand()["pose"]
	var p1 := stand.duplicate()
	p1["chest"] = _rx(-6.0)
	p1["head"] = _rx(10.0)
	p1["upperarm_r"] = _arm(1.0, 30.0, 12.0)
	p1["forearm_r"] = _ry(70.0)
	p1["upperarm_l"] = _arm(-1.0, 28.0, 6.0)
	p1["forearm_l"] = _ry(-88.0)
	var p2 := p1.duplicate()
	p2["chest"] = _rx(-9.0) * _ry(10.0)
	p2["upperarm_l"] = _arm(-1.0, 12.0, -6.0)
	p2["forearm_l"] = _ry(-42.0)
	var p3 := p1.duplicate()
	p3["chest"] = _rx(-5.0) * _ry(6.0)
	p3["upperarm_l"] = _arm(-1.0, 46.0, 4.0)
	p3["forearm_l"] = _ry(-104.0)
	var p4 := p1.duplicate()
	p4["chest"] = _rx(-8.0) * _ry(8.0)
	p4["upperarm_l"] = _arm(-1.0, 22.0, 0.0)
	p4["forearm_l"] = _ry(-66.0)
	return [
		[0.0, stand, PELVIS],
		[0.25, p2, PELVIS + Vector3(0, -0.03, 0)],
		[0.65, p3, PELVIS + Vector3(0, -0.02, 0)],
		[0.95, p4, PELVIS + Vector3(0, -0.04, 0)],
		[1.25, p3, PELVIS + Vector3(0, -0.02, 0)],
		[1.45, p3, PELVIS + Vector3(0, -0.01, 0)],
		[1.8, stand, PELVIS],
	]


# --------------------------------------------------------------- wound reactions
static func hit_1_keys() -> Array:
	# torso hit from the front: jerk backward
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var a := {
		"spine": _rx(6.0), "chest": _rx(16.0), "head": _rx(16.0), "pelvis": _rx(4.0),
		"upperarm_r": _arm(1.0, -14.0, 32.0), "upperarm_l": _arm(-1.0, -10.0, 30.0),
		"forearm_r": _ry(34.0), "forearm_l": _ry(-28.0),
		"thigh_l": _rx(-6.0), "thigh_r": _rx(8.0), "shin_r": _rx(-12.0),
	}
	var b := {
		"chest": _rx(-7.0), "head": _rx(-4.0), "spine": _rx(-3.0),
		"upperarm_r": _arm(1.0, 14.0, 14.0), "upperarm_l": _arm(-1.0, 12.0, 13.0),
		"forearm_r": _ry(30.0), "forearm_l": _ry(-26.0),
	}
	return [
		[0.0, s, PELVIS],
		[0.08, a, PELVIS + Vector3(0, -0.02, 0.07)],
		[0.28, b, PELVIS + Vector3(0, -0.03, 0.035)],
		[0.5, s, PELVIS],
	]


static func hit_2_keys() -> Array:
	# hit from the right: torso twists and hunches
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var a := {
		"spine": _rx(-8.0) * _ry(-12.0), "chest": _rx(-14.0) * _ry(-22.0),
		"head": _ry(-18.0) * _rx(-6.0),
		"upperarm_r": _arm(1.0, -22.0, 26.0), "forearm_r": _ry(44.0),
		"upperarm_l": _arm(-1.0, 36.0, 10.0), "forearm_l": _ry(-70.0),
		"thigh_l": _rx(6.0), "shin_l": _rx(-14.0), "thigh_r": _rx(-6.0),
	}
	var b := {
		"spine": _rx(-4.0) * _ry(-6.0), "chest": _rx(-7.0) * _ry(-10.0), "head": _ry(-8.0),
		"upperarm_r": _arm(1.0, 4.0, 16.0), "forearm_r": _ry(30.0),
		"upperarm_l": _arm(-1.0, 20.0, 12.0), "forearm_l": _ry(-42.0),
		"thigh_l": _rx(3.0), "shin_l": _rx(-7.0),
	}
	return [
		[0.0, s, PELVIS],
		[0.09, a, PELVIS + Vector3(0.05, -0.02, 0.05)],
		[0.3, b, PELVIS + Vector3(0.02, -0.03, 0.03)],
		[0.55, s, PELVIS],
	]


static func hit_3_keys() -> Array:
	# leg hit: buckles on the right leg
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var a := {
		"chest": _rx(-16.0), "head": _rx(12.0), "spine": _rx(-6.0),
		"thigh_r": _rx(32.0) * _rz(-8.0), "shin_r": _rx(-52.0), "foot_r": _rx(-12.0),
		"thigh_l": _rx(10.0), "shin_l": _rx(-26.0),
		"upperarm_r": _arm(1.0, 20.0, 30.0), "upperarm_l": _arm(-1.0, 20.0, 28.0),
		"forearm_r": _ry(50.0), "forearm_l": _ry(-50.0),
	}
	var b := {
		"chest": _rx(-7.0), "head": _rx(6.0),
		"thigh_r": _rx(12.0), "shin_r": _rx(-22.0),
		"thigh_l": _rx(4.0), "shin_l": _rx(-10.0),
		"upperarm_r": _arm(1.0, 12.0, 16.0), "upperarm_l": _arm(-1.0, 12.0, 15.0),
		"forearm_r": _ry(34.0), "forearm_l": _ry(-34.0),
	}
	return [
		[0.0, s, PELVIS],
		[0.09, a, PELVIS + Vector3(0, -0.14, 0.06)],
		[0.32, b, PELVIS + Vector3(0, -0.05, 0.03)],
		[0.6, s, PELVIS],
	]


static func hit_4_keys() -> Array:
	# left arm hit: flinch and turn away
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var a := {
		"spine": _ry(8.0), "chest": _ry(24.0) * _rx(-6.0), "head": _ry(22.0),
		"upperarm_l": _arm(-1.0, -24.0, 46.0), "forearm_l": _ry(-76.0),
		"upperarm_r": _arm(1.0, 18.0, 16.0), "forearm_r": _ry(40.0),
		"thigh_l": _rx(6.0), "thigh_r": _rx(-4.0),
	}
	return [
		[0.0, s, PELVIS],
		[0.08, a, PELVIS + Vector3(-0.03, -0.01, 0.03)],
		[0.26, s, PELVIS],
		[0.5, s, PELVIS],
	]


# -------------------------------------------------------------------------- deaths
static func death_1_keys() -> Array:
	# falls on the back
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var arch := {
		"spine": _rx(8.0), "chest": _rx(18.0), "head": _rx(22.0),
		"upperarm_r": _arm(1.0, -10.0, 40.0), "upperarm_l": _arm(-1.0, -8.0, 38.0),
		"forearm_r": _ry(30.0), "forearm_l": _ry(-30.0),
	}
	var fall1 := {
		"pelvis": _rx(38.0), "spine": _rx(6.0), "chest": _rx(10.0), "head": _rx(10.0),
		"thigh_l": _rx(26.0), "shin_l": _rx(-34.0), "thigh_r": _rx(18.0), "shin_r": _rx(-24.0),
		"upperarm_r": _arm(1.0, 20.0, 56.0), "upperarm_l": _arm(-1.0, 20.0, 54.0),
		"forearm_r": _ry(40.0), "forearm_l": _ry(-40.0),
	}
	var flat := {
		"pelvis": _rx(90.0), "chest": _rx(-2.0), "head": _rx(-8.0),
		"thigh_l": _rx(10.0) * _rz(8.0), "shin_l": _rx(-18.0), "foot_l": _rx(-12.0),
		"thigh_r": _rx(14.0) * _rz(-8.0), "shin_r": _rx(-26.0), "foot_r": _rx(-14.0),
		"upperarm_r": _arm(1.0, 8.0, 58.0), "upperarm_l": _arm(-1.0, 6.0, 52.0),
		"forearm_r": _ry(28.0), "forearm_l": _ry(-22.0),
	}
	var bounce := flat.duplicate()
	bounce["thigh_l"] = _rx(34.0) * _rz(8.0)
	bounce["shin_l"] = _rx(-52.0)
	bounce["thigh_r"] = _rx(26.0) * _rz(-8.0)
	bounce["shin_r"] = _rx(-44.0)
	bounce["head"] = _rx(8.0)
	bounce["upperarm_r"] = _arm(1.0, 18.0, 66.0)
	bounce["upperarm_l"] = _arm(-1.0, 16.0, 62.0)
	return [
		[0.0, s, PELVIS],
		[0.14, arch, PELVIS + Vector3(0, -0.01, 0.06)],
		[0.5, fall1, Vector3(0, 0.60, 0.30)],
		[0.85, flat, Vector3(0, 0.17, 0.80)],
		[0.98, bounce, Vector3(0, 0.25, 0.86)],
		[1.2, flat, Vector3(0, 0.15, 0.83)],
		[1.5, flat, Vector3(0, 0.15, 0.83)],
	]


static func death_2_keys() -> Array:
	# falls face down forward
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var hunch := {
		"pelvis": _rx(-14.0), "spine": _rx(-16.0), "chest": _rx(-20.0), "head": _rx(-10.0),
		"thigh_l": _rx(44.0), "shin_l": _rx(-52.0), "thigh_r": _rx(38.0), "shin_r": _rx(-46.0),
		"upperarm_r": _arm(1.0, 46.0, 12.0), "upperarm_l": _arm(-1.0, 46.0, 12.0),
		"forearm_r": _ry(30.0), "forearm_l": _ry(-30.0),
	}
	var fall1 := {
		"pelvis": _rx(-52.0), "spine": _rx(-8.0), "chest": _rx(-8.0), "head": _rx(8.0),
		"thigh_l": _rx(30.0), "shin_l": _rx(-40.0), "thigh_r": _rx(20.0), "shin_r": _rx(-30.0),
		"upperarm_r": _arm(1.0, 86.0, 22.0), "upperarm_l": _arm(-1.0, 80.0, 20.0),
		"forearm_r": _ry(28.0), "forearm_l": _ry(-24.0),
	}
	var flat := {
		"pelvis": _rx(-90.0), "chest": _rx(3.0), "head": _rx(6.0) * _ry(28.0),
		"thigh_l": _rx(4.0) * _rz(8.0), "shin_l": _rx(-10.0), "foot_l": _rx(-30.0),
		"thigh_r": _rx(9.0) * _rz(-9.0), "shin_r": _rx(-22.0), "foot_r": _rx(-34.0),
		"upperarm_r": _arm(1.0, 104.0, 40.0), "forearm_r": _ry(58.0),
		"upperarm_l": _arm(-1.0, 92.0, 34.0), "forearm_l": _ry(-46.0),
	}
	var bounce := flat.duplicate()
	bounce["chest"] = _rx(10.0)
	bounce["head"] = _rx(16.0) * _ry(28.0)
	return [
		[0.0, s, PELVIS],
		[0.14, hunch, Vector3(0, 0.85, -0.10)],
		[0.52, fall1, Vector3(0, 0.48, -0.42)],
		[0.88, flat, Vector3(0, 0.155, -0.84)],
		[1.0, bounce, Vector3(0, 0.22, -0.87)],
		[1.2, flat, Vector3(0, 0.14, -0.84)],
		[1.45, flat, Vector3(0, 0.14, -0.84)],
	]


static func death_3_keys() -> Array:
	# staggers and falls on the right side
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var stagger := {
		"pelvis": _rz(-10.0) * _ry(-14.0), "spine": _rz(-8.0),
		"chest": _rz(-6.0) * _ry(-18.0), "head": _ry(24.0),
		"thigh_l": _rx(20.0), "shin_l": _rx(-30.0), "thigh_r": _rx(-8.0),
		"upperarm_r": _arm(1.0, 10.0, 44.0), "upperarm_l": _arm(-1.0, 30.0, 40.0),
		"forearm_r": _ry(40.0), "forearm_l": _ry(-52.0),
	}
	var fall1 := {
		"pelvis": _rz(-40.0), "spine": _rz(-6.0), "chest": _rz(-4.0), "head": _rz(8.0),
		"thigh_l": _rx(30.0), "shin_l": _rx(-46.0), "thigh_r": _rx(18.0), "shin_r": _rx(-36.0),
		"upperarm_r": _arm(1.0, 30.0, 20.0), "forearm_r": _ry(52.0),
		"upperarm_l": _arm(-1.0, 46.0, 44.0), "forearm_l": _ry(-62.0),
	}
	var side := {
		"pelvis": _rz(-88.0), "spine": _rz(-4.0) * _rx(-6.0),
		"chest": _rx(-8.0) * _ry(6.0), "head": _rx(-10.0) * _ry(10.0),
		"thigh_l": _rx(48.0) * _rz(4.0), "shin_l": _rx(-64.0), "foot_l": _rx(-16.0),
		"thigh_r": _rx(26.0), "shin_r": _rx(-42.0), "foot_r": _rx(-18.0),
		"upperarm_r": _arm(1.0, 54.0, 18.0), "forearm_r": _ry(66.0),
		"upperarm_l": _arm(-1.0, 62.0, 28.0), "forearm_l": _ry(-74.0),
	}
	var bounce := side.duplicate()
	bounce["pelvis"] = _rz(-92.0)
	bounce["thigh_l"] = _rx(58.0)
	bounce["shin_l"] = _rx(-76.0)
	return [
		[0.0, s, PELVIS],
		[0.16, stagger, PELVIS + Vector3(0, -0.02, 0.03)],
		[0.55, fall1, Vector3(0.36, 0.72, 0.05)],
		[0.9, side, Vector3(0.80, 0.23, 0.05)],
		[1.05, bounce, Vector3(0.84, 0.29, 0.05)],
		[1.28, side, Vector3(0.82, 0.21, 0.05)],
		[1.6, side, Vector3(0.82, 0.21, 0.05)],
	]


static func death_4_keys() -> Array:
	# knees buckle, drops on the back, then rolls over to the left
	var s: Dictionary = SoldierPoses._stand()["pose"]
	var buckle := {
		"pelvis": _rx(-6.0), "spine": _rx(-14.0), "chest": _rx(-20.0), "head": _rx(-6.0),
		"thigh_l": _rx(56.0), "shin_l": _rx(-96.0), "thigh_r": _rx(48.0), "shin_r": _rx(-88.0),
		"upperarm_r": _arm(1.0, 26.0, 20.0), "upperarm_l": _arm(-1.0, 26.0, 20.0),
		"forearm_r": _ry(40.0), "forearm_l": _ry(-40.0),
	}
	var kneel := {
		"spine": _rx(-10.0), "chest": _rx(-14.0), "head": _rx(-12.0),
		"thigh_l": _rx(92.0), "shin_l": _rx(-124.0), "foot_l": _rx(34.0),
		"thigh_r": _rx(86.0), "shin_r": _rx(-118.0), "foot_r": _rx(34.0),
		"upperarm_r": _arm(1.0, 40.0, 24.0), "forearm_r": _ry(46.0),
		"upperarm_l": _arm(-1.0, 40.0, 24.0), "forearm_l": _ry(-46.0),
	}
	var seat := {
		"pelvis": _rx(48.0), "spine": _rx(6.0), "chest": _rx(10.0), "head": _rx(14.0),
		"thigh_l": _rx(52.0), "shin_l": _rx(-40.0), "foot_l": _rx(-10.0),
		"thigh_r": _rx(44.0), "shin_r": _rx(-32.0), "foot_r": _rx(-10.0),
		"upperarm_r": _arm(1.0, -26.0, 34.0), "forearm_r": _ry(20.0),
		"upperarm_l": _arm(-1.0, -22.0, 32.0), "forearm_l": _ry(-18.0),
	}
	var topple := {
		"pelvis": _rx(74.0) * _rz(62.0), "spine": _rz(4.0), "chest": _rx(4.0),
		"head": _rx(-6.0) * _ry(-12.0),
		"thigh_l": _rx(36.0), "shin_l": _rx(-54.0), "thigh_r": _rx(26.0), "shin_r": _rx(-40.0),
		"upperarm_r": _arm(1.0, 14.0, 36.0), "forearm_r": _ry(44.0),
		"upperarm_l": _arm(-1.0, -4.0, 48.0), "forearm_l": _ry(-30.0),
	}
	return [
		[0.0, s, PELVIS],
		[0.22, buckle, Vector3(0, 0.74, -0.04)],
		[0.52, kneel, Vector3(0, 0.42, -0.02)],
		[0.92, seat, Vector3(0, 0.30, 0.30)],
		[1.35, topple, Vector3(-0.30, 0.26, 0.52)],
		[1.7, topple, Vector3(-0.42, 0.20, 0.60)],
		[2.1, topple, Vector3(-0.42, 0.18, 0.60)],
	]

class_name SoldierRig
extends RefCounted
## Builds a rigid-part character rig from skeleton.json and parts/*.obj.
## Character frame: feet on y = 0, facing -Z, T-pose in the source meshes.

const MODEL_DIR := "res://assets/models/characters/soldier_%s/"
const ARM_REST_DEG := 82.0
const PELVIS_REST := Vector3(0.0, 0.96, 0.0)
const CROUCH_PELVIS := Vector3(0.0, 0.59, 0.0)
const FP_HIDDEN := ["head", "chest", "pelvis", "upperarm_l", "upperarm_r", "forearm_l", "forearm_r", "hand_l", "hand_r"]

static var _skeleton_cache := {}
static var _part_cache := {}


static func rz(deg: float) -> Basis:
	return Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(deg))


static func rx(deg: float) -> Basis:
	return Basis(Vector3(1.0, 0.0, 0.0), deg_to_rad(deg))


static func ry(deg: float) -> Basis:
	return Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(deg))


## Rest rotation of a bone relative to its parent (only upper arms are lifted from T-pose).
static func rest_local_basis(bone_name: String) -> Basis:
	if bone_name == "upperarm_r":
		return rz(-ARM_REST_DEG)
	if bone_name == "upperarm_l":
		return rz(ARM_REST_DEG)
	return Basis()


## Arm pose: side +1 = right, -1 = left; out > 0 lifts the arm away from the body,
## pitch > 0 swings it forward. out = 8 is the neutral hanging arm.
static func arm(side: float, pitch: float, out: float) -> Basis:
	return rx(pitch) * rz(side * (out - 90.0))


## Pose used for a bone that a keyframe does not mention.
static func default_pose(bone_name: String) -> Basis:
	if bone_name == "upperarm_r":
		return arm(1.0, 0.0, 8.0)
	if bone_name == "upperarm_l":
		return arm(-1.0, 0.0, 8.0)
	if bone_name == "forearm_r":
		return ry(14.0)
	if bone_name == "forearm_l":
		return ry(-14.0)
	return Basis()


static func load_skeleton(team: String) -> Dictionary:
	if not _skeleton_cache.has(team):
		var txt := FileAccess.get_file_as_string((MODEL_DIR % team) + "skeleton.json")
		var data = JSON.parse_string(txt)
		_skeleton_cache[team] = data if data is Dictionary else {}
	return _skeleton_cache[team]


static func load_part(team: String, obj: String) -> Mesh:
	var key := team + "/" + obj
	if not _part_cache.has(key):
		_part_cache[key] = load((MODEL_DIR % team) + obj) as Mesh
	return _part_cache[key]


static func _parent_of(skel: Dictionary, bone_name: String) -> Variant:
	for b in skel["bones"]:
		if b["name"] == bone_name:
			return b["parent"]
	return null


## Returns {root, bones{bone: Node3D}, accum{bone: Transform3D}, meshes[{bone, node}], skel, team}.
static func build(team: String, bone_filter: Array = []) -> Dictionary:
	var skel := load_skeleton(team)
	var root := Node3D.new()
	root.name = "Rig"
	var bones := {}
	var accum := {}
	var joint := {}
	var meshes: Array = []
	for b in skel["bones"]:
		var bname: String = b["name"]
		var node := Node3D.new()
		node.name = bname
		var pos := Vector3(b["position"][0], b["position"][1], b["position"][2])
		var rl := rest_local_basis(bname)
		var parent_name = b["parent"]
		var parent_xf := Transform3D.IDENTITY
		var ppos := Vector3.ZERO
		if parent_name == null:
			node.transform = Transform3D(rl, pos)
			root.add_child(node)
		else:
			var pname: String = parent_name
			parent_xf = accum[pname]
			ppos = joint[pname]
			node.transform = Transform3D(rl, pos - ppos)
			(bones[pname] as Node3D).add_child(node)
		var local_xf := Transform3D(rl, pos - ppos)
		accum[bname] = parent_xf * local_xf
		joint[bname] = pos
		bones[bname] = node
	for part in skel["parts"]:
		var pb: String = part["bone"]
		if not bone_filter.is_empty() and not bone_filter.has(pb):
			continue
		var mesh := load_part(team, part["obj"])
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Part_" + pb
		mi.mesh = mesh
		# The source part is in T-pose character space; the bone node rotates it around the joint.
		mi.transform = Transform3D(Basis(), -(joint[pb] as Vector3))
		(bones[pb] as Node3D).add_child(mi)
		meshes.append({"bone": pb, "node": mi})
	return {"root": root, "bones": bones, "accum": accum, "meshes": meshes, "skel": skel, "team": team}


## Creates an AnimationPlayer (child of rig root) with all clips from SoldierPoses.
static func build_animation_player(rig: Dictionary) -> AnimationPlayer:
	var skel: Dictionary = rig.skel
	var root: Node3D = rig.root
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.root_node = NodePath("..")
	var paths := {}
	for b in skel["bones"]:
		var chain: Array[String] = []
		var cur = b["name"]
		while cur != null:
			chain.push_front(str(cur))
			cur = _parent_of(skel, str(cur))
		paths[b["name"]] = "/".join(chain)
	var lib := AnimationLibrary.new()
	for def in SoldierPoses.clip_defs():
		var keys: Array = []
		var length: float = def["length"]
		if def.has("fn"):
			var samples: int = def["samples"]
			var fn: Callable = def["fn"]
			for i in samples + 1:
				var t := float(i) / float(samples)
				var res: Dictionary = fn.call(t)
				keys.append([t * length, res["pose"], res.get("pelvis", PELVIS_REST)])
		else:
			keys = def["keys"]
		lib.add_animation(def["name"], _bake(skel, paths, def["name"], length, def.get("loop", false), keys))
	ap.add_animation_library("", lib)
	return ap


static func _bake(skel: Dictionary, paths: Dictionary, clip_name: String, length: float, loop: bool, keys: Array) -> Animation:
	var anim := Animation.new()
	anim.resource_name = clip_name
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	# Every clip gets a track for every bone, so a clip switch never keeps a leftover
	# pose from the previous clip (legs after a fall, or after running).
	var bone_set := {}
	for b in skel["bones"]:
		if b["name"] != "root":
			bone_set[b["name"]] = true
	var use_pelvis_pos := false
	for k in keys:
		if k.size() > 2 and k[2] != null:
			use_pelvis_pos = true
	var sorted: Array = bone_set.keys()
	sorted.sort()
	for bn in sorted:
		var idx := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(idx, NodePath(paths[bn] + ":rotation"))
		var prev := Quaternion.IDENTITY
		var have_prev := false
		for k in keys:
			var pose: Dictionary = k[1]
			var pb: Basis = pose.get(bn, default_pose(bn))
			var q := pb.get_rotation_quaternion()
			if have_prev and q.dot(prev) < 0.0:
				q = Quaternion(-q.x, -q.y, -q.z, -q.w)
			prev = q
			have_prev = true
			anim.rotation_track_insert_key(idx, k[0], q)
	if use_pelvis_pos:
		var pidx := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(pidx, NodePath(paths["pelvis"] + ":position"))
		for k in keys:
			var p: Vector3 = PELVIS_REST
			if k.size() > 2 and k[2] != null:
				p = k[2]
			anim.position_track_insert_key(pidx, k[0], p)
	return anim

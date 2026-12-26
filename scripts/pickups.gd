class_name Pickups
extends Node3D
## Map pickups: medkits, ammo boxes, armor vests, helmets and grenades from
## map_layout.json (\"pickup_spawns\"). The player collects one by walking close to it;
## it comes back after RESPAWN_TIME seconds. Items float, spin and glow (GTA3 style).

const RESPAWN_TIME := 20.0
const TOUCH_RADIUS := 1.05
const TOUCH_HEIGHT := 1.6
const MODEL_PATH := "res://assets/models/items/%s.obj"
const TEXTURE_PATH := "res://assets/textures/%s"
const SCALE := 1.6
const TYPE_COLOR := {
	"medkit": Color(0.9, 0.15, 0.15),
	"ammo": Color(0.9, 0.8, 0.2),
	"armor": Color(0.2, 0.4, 0.9),
	"helmet": Color(0.2, 0.8, 0.3),
	"grenade": Color(0.9, 0.5, 0.1),
}

var _items: Array = []  # {type, node, timer, active, base_y, phase}

func spawn_all(layout: Dictionary) -> void:
	for entry in layout.get("pickup_spawns", []):
		var type := str(entry.get("type", ""))
		var model := str(entry.get("model", ""))
		if type == "" or model == "":
			continue
		var mesh := load(MODEL_PATH % model) as Mesh
		if mesh == null:
			continue
		var p: Array = entry.get("position", [0.0, 0.0, 0.0])
		var root := Node3D.new()
		root.name = "Pickup_%s_%d" % [type, _items.size()]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.scale = Vector3.ONE * SCALE
		# Material from texture + emissive glow.
		var tex_path := str(entry.get("texture", ""))
		var mat := StandardMaterial3D.new()
		if tex_path != "":
			var tex := load(TEXTURE_PATH % tex_path) as Texture2D
			if tex != null:
				mat.albedo_texture = tex
		var col: Color = TYPE_COLOR.get(type, Color(1, 1, 1))
		# Show the texture itself: white albedo so the texture is not tinted away,
		# unshaded so the item does not get washed out by scene lights.
		mat.albedo_color = Color.WHITE
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = col * 0.35
		mat.emission_energy_multiplier = 1.0
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		# Highlight light.
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = 0.7
		light.omni_range = 2.0
		root.add_child(light)
		root.position = Vector3(float(p[0]), float(p[1]) + 0.6, float(p[2]))
		root.rotation.y = deg_to_rad(float(entry.get("rotation_y_deg", 0.0)))
		add_child(root)
		_snap_to_ground(root)
		_items.append({"type": type, "node": root, "timer": 0.0, "active": true, "base_y": root.position.y, "spawn_y": root.position.y, "phase": randf() * TAU})

func item_count() -> int:
	return _items.size()

func active_count() -> int:
	var n := 0
	for it in _items:
		if it["active"]:
			n += 1
	return n

func _snap_to_ground(root: Node3D) -> void:
	var space := get_world_3d().direct_space_state
	var from := root.position + Vector3(0.0, 12.0, 0.0)
	var to := root.position + Vector3(0.0, -20.0, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		root.position.y = float(hit["position"].y) + 0.7

func _process(delta: float) -> void:
	if _items.is_empty():
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var pp := player.global_position
	for it in _items:
		var node: Node3D = it["node"]
		if not it["active"]:
			it["timer"] = float(it["timer"]) - delta
			if float(it["timer"]) <= 0.0:
				it["active"] = true
				node.visible = true
				node.position.y = float(it["spawn_y"])
				it["base_y"] = float(it["spawn_y"])
				it["phase"] = randf() * TAU
			continue
		# Spin + float.
		it["phase"] = float(it["phase"]) + delta * 2.2
		node.rotation.y += delta * 2.6
		node.position.y = float(it["base_y"]) + sin(float(it["phase"])) * 0.18
		if player.get("dead") == true:
			continue
		var np := node.global_position
		var dx := pp.x - np.x
		var dz := pp.z - np.z
		if dx * dx + dz * dz > TOUCH_RADIUS * TOUCH_RADIUS:
			continue
		if absf((pp.y + 0.9) - np.y) > TOUCH_HEIGHT:
			continue
		if player.apply_pickup(it["type"]):
			it["active"] = false
			it["timer"] = RESPAWN_TIME
			node.visible = false
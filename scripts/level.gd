class_name Level
extends Node3D
## Map scene: shows the OBJ arena, builds a trimesh collider and loads map_layout.json.

const MAP_OBJ := "res://assets/models/maps/map_dust_outpost.obj"
const LAYOUT_JSON := "res://assets/models/maps/map_layout.json"

@onready var map: MeshInstance3D = $Map
@onready var map_body: StaticBody3D = $MapBody


func _ready() -> void:
	$Sun.look_at_from_position(Vector3(24.0, 34.0, 14.0), Vector3.ZERO, Vector3.UP)
	var mesh := load(MAP_OBJ) as Mesh
	map.mesh = mesh
	if mesh != null:
		var cs := CollisionShape3D.new()
		cs.name = "MapCollision"
		cs.shape = mesh.create_trimesh_shape()
		map_body.add_child(cs)
	map_body.collision_layer = 1
	map_body.collision_mask = 0
	_build_navigation()

func _build_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.agent_height = 1.75
	nm.agent_radius = 0.5
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 45.0
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var region := NavigationRegion3D.new()
	region.name = "Navigation"
	region.navigation_mesh = nm
	add_child(region)


static func load_layout() -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_JSON))
	if data is Dictionary:
		return data
	push_error("Level: cannot read " + LAYOUT_JSON)
	return {}

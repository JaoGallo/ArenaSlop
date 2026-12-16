extends Node3D

const GRID_CENTER := 7.5
const TILE_SIZE := 4.0
const TILE_THICKNESS := 0.25
const MAP_ROWS: Array[String] = [
	".................",
	"......####.......",
	"......####.......",
	"......####.......",
	"......####.......",
	".......##........",
	".####..##..####..",
	".##############..",
	".##############..",
	".####..##..####..",
	".......##........",
	"......####.......",
	"......####.......",
	"......####.......",
	"......####.......",
	".................",
	".................",
]

func _enter_tree() -> void:
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(TILE_SIZE, TILE_THICKNESS, TILE_SIZE)
	var tile_shape := BoxShape3D.new()
	tile_shape.size = Vector3(TILE_SIZE, TILE_THICKNESS, TILE_SIZE)
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.28, 0.44, 0.69, 1)
	dark_material.roughness = 0.95
	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = Color(0.48, 0.78, 0.85, 1)
	light_material.roughness = 0.95
	var parkour_material := StandardMaterial3D.new()
	parkour_material.albedo_color = Color(0.86, 0.39, 0.16, 1)
	parkour_material.roughness = 0.85

	var floor_visual := Node3D.new()
	floor_visual.name = "WalkableTiles"
	add_child(floor_visual)
	var floor_body := StaticBody3D.new()
	floor_body.name = "WalkableCollision"
	add_child(floor_body)

	for row in range(MAP_ROWS.size()):
		for column in range(MAP_ROWS[row].length()):
			if MAP_ROWS[row].substr(column, 1) != "#":
				continue
			var tile_position := Vector3(
				float(column - GRID_CENTER) * TILE_SIZE,
				-TILE_THICKNESS * 0.5,
				float(row - GRID_CENTER) * TILE_SIZE
			)
			var tile_visual := MeshInstance3D.new()
			tile_visual.mesh = tile_mesh
			tile_visual.material_override = dark_material if (row + column) % 2 == 0 else light_material
			tile_visual.position = tile_position
			floor_visual.add_child(tile_visual)

			var tile_collision := CollisionShape3D.new()
			tile_collision.shape = tile_shape
			tile_collision.position = tile_position
			floor_body.add_child(tile_collision)

	_add_parkour_elements(parkour_material)

func _add_parkour_elements(material: StandardMaterial3D) -> void:
	const STEP_SIZE := Vector3(2.6, 0.32, 2.6)
	const STEP_THICKNESS := 0.32
	var step_tops: Array[float] = [0.35, 0.7, 1.05]
	var step_mesh := BoxMesh.new()
	step_mesh.size = STEP_SIZE
	var step_shape := BoxShape3D.new()
	step_shape.size = STEP_SIZE
	var step_visuals := Node3D.new()
	step_visuals.name = "ParkourPlatforms"
	add_child(step_visuals)

	var course_starts: Array[Vector3] = [
		Vector3(0, 0, -14),
		Vector3(14, 0, 0),
		Vector3(0, 0, 14),
		Vector3(-14, 0, 0),
	]
	var outward_directions: Array[Vector3] = [
		Vector3(0, 0, -1),
		Vector3(1, 0, 0),
		Vector3(0, 0, 1),
		Vector3(-1, 0, 0),
	]
	var course_names: Array[String] = ["North", "East", "South", "West"]

	for course_index in range(course_starts.size()):
		for step_index in range(step_tops.size()):
			var position: Vector3 = course_starts[course_index] + outward_directions[course_index] * float(step_index * 4)
			var step_name := "%sStep%d" % [course_names[course_index], step_index + 1]
			var step_visual := MeshInstance3D.new()
			step_visual.name = step_name
			step_visual.mesh = step_mesh
			step_visual.material_override = material
			step_visual.position = Vector3(position.x, step_tops[step_index] - STEP_THICKNESS * 0.5, position.z)
			step_visuals.add_child(step_visual)

			var step_body := StaticBody3D.new()
			step_body.name = step_name
			step_body.position = step_visual.position
			if step_index == 0:
				step_body.add_to_group("auto_jump")
			add_child(step_body)
			var step_collision := CollisionShape3D.new()
			step_collision.name = step_name + "Collision"
			step_collision.shape = step_shape
			step_body.add_child(step_collision)

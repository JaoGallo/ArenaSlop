extends Node3D

const FLOOR_TOP := 0.0
const MID_LEVEL := 3.0
const SNIPER_LEVEL := 6.0

func _enter_tree() -> void:
	var floor_material := _material(Color(0.12, 0.18, 0.23, 1))
	var structure_material := _material(Color(0.22, 0.31, 0.37, 1))
	var trim_material := _material(Color(0.16, 0.24, 0.30, 1))
	var cover_material := _material(Color(0.78, 0.36, 0.13, 1))
	var perch_material := _material(Color(0.24, 0.40, 0.48, 1))

	# Ground level: one open, square courtyard and a symmetric outer boundary.
	_add_solid("GroundCourt", Vector3(56, 0.5, 56), Vector3(0, -0.25, 0), floor_material)
	_add_solid("NorthBoundary", Vector3(56, 5, 0.5), Vector3(0, 2.5, -28), trim_material)
	_add_solid("SouthBoundary", Vector3(56, 5, 0.5), Vector3(0, 2.5, 28), trim_material)
	_add_solid("EastBoundary", Vector3(0.5, 5, 56), Vector3(28, 2.5, 0), trim_material)
	_add_solid("WestBoundary", Vector3(0.5, 5, 56), Vector3(-28, 2.5, 0), trim_material)

	# Low cover sits off the centerline to preserve long sightlines through the courtyard.
	_add_solid("CoverNorth", Vector3(3, 2.4, 3), Vector3(0, 1.2, -8), cover_material)
	_add_solid("CoverSouth", Vector3(3, 2.4, 3), Vector3(0, 1.2, 8), cover_material)
	_add_solid("CoverEast", Vector3(3, 2.4, 3), Vector3(8, 1.2, 0), cover_material)
	_add_solid("CoverWest", Vector3(3, 2.4, 3), Vector3(-8, 1.2, 0), cover_material)

	# Level two: paired narrow side corridors, reached by mirrored stair blocks.
	for side in [-1.0, 1.0]:
		_add_solid("SideCorridor%d" % int(side), Vector3(4, 0.5, 36), Vector3(side * 22, MID_LEVEL - 0.25, 0), structure_material)
		_add_stair_run_x(side, structure_material)
		_add_solid("CorridorCoverA%d" % int(side), Vector3(2, 1.2, 2), Vector3(side * 22, MID_LEVEL + 0.6, -7), cover_material)
		_add_solid("CorridorCoverB%d" % int(side), Vector3(2, 1.2, 2), Vector3(side * 22, MID_LEVEL + 0.6, 7), cover_material)

	# Level three: four elevated sniper perches at the ends of the side corridors.
	for side_x in [-1.0, 1.0]:
		for side_z in [-1.0, 1.0]:
			_add_solid("SniperPerch%d_%d" % [int(side_x), int(side_z)], Vector3(8, 0.5, 8),
				Vector3(side_x * 22, SNIPER_LEVEL - 0.25, side_z * 22), perch_material)
			_add_solid("PerchOuterRailX%d_%d" % [int(side_x), int(side_z)], Vector3(0.35, 1.2, 8),
				Vector3(side_x * 25.8, SNIPER_LEVEL + 0.6, side_z * 22), trim_material)
			_add_solid("PerchOuterRailZ%d_%d" % [int(side_x), int(side_z)], Vector3(8, 1.2, 0.35),
				Vector3(side_x * 22, SNIPER_LEVEL + 0.6, side_z * 25.8), trim_material)
			_add_upper_stairs(side_x, side_z, structure_material)
			_add_solid("PerchPillar%d_%d" % [int(side_x), int(side_z)], Vector3(0.8, SNIPER_LEVEL, 0.8),
				Vector3(side_x * 25.4, SNIPER_LEVEL * 0.5, side_z * 25.4), trim_material)

func _add_stair_run_x(side: float, material: StandardMaterial3D) -> void:
	for step in range(4):
		var top := float(step + 1) * (MID_LEVEL / 4.0)
		var distance := 12.0 + float(step) * 2.0
		_add_solid("MidStair%d_%d" % [int(side), step], Vector3(4, top, 4),
			Vector3(side * distance, top * 0.5, 0), material)

func _add_upper_stairs(side_x: float, side_z: float, material: StandardMaterial3D) -> void:
	for step in range(4):
		var top := MID_LEVEL + float(step + 1) * ((SNIPER_LEVEL - MID_LEVEL) / 4.0)
		var distance := 10.0 + float(step) * 2.0
		var height := top - MID_LEVEL
		_add_solid("UpperStair%d_%d_%d" % [int(side_x), int(side_z), step], Vector3(4, height, 4),
			Vector3(side_x * 22, MID_LEVEL + height * 0.5, side_z * distance), material)

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.88
	return result

func _add_solid(node_name: String, size: Vector3, position: Vector3, material: StandardMaterial3D) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.name = "Mesh"
	visual.mesh = mesh
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = shape
	body.add_child(collision)

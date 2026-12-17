class_name ImportedWeaponAdapter
extends Node3D
## Fits an imported GLB to a common first-person coordinate system.

@export var source_model: PackedScene
@export_range(0.2, 2.0, 0.01) var physical_length_m: float = 0.8
@export_range(-1.0, 1.0, 2.0) var muzzle_on_positive_x: float = 1.0
@export_range(0.0, 1.0, 0.01) var grip_fraction: float = 0.3
@export_range(0.0, 1.0, 0.01) var grip_height_fraction: float = 0.25
@export_range(0.0, 1.0, 0.01) var support_fraction: float = 0.58
@export_range(0.0, 1.0, 0.01) var aim_fraction: float = 0.78

var model_scale: float = 1.0
var fitted_bounds: AABB
var muzzle_marker: Marker3D

func _ready() -> void:
	if source_model == null:
		push_error("ImportedWeaponAdapter has no source_model.")
		return
	var source := source_model.instantiate() as Node3D
	if source == null:
		push_error("Imported weapon scene must have a Node3D root.")
		return
	var bounds_result := _collect_bounds(source, Transform3D.IDENTITY)
	if not bounds_result["found"]:
		push_error("Imported weapon scene contains no mesh geometry.")
		source.free()
		return
	fitted_bounds = bounds_result["bounds"]
	if fitted_bounds.size.x <= 0.001:
		push_error("Imported weapon has no measurable length along its local X axis.")
		source.free()
		return
	model_scale = physical_length_m / fitted_bounds.size.x
	_lift_dark_materials(source)
	var muzzle_sign := signf(muzzle_on_positive_x)
	var rotation_y := deg_to_rad(90.0 * muzzle_sign)
	var visual_pivot := Node3D.new()
	visual_pivot.name = "NormalizedVisual"
	visual_pivot.rotation.y = rotation_y
	visual_pivot.scale = Vector3.ONE * model_scale
	add_child(visual_pivot)
	var grip_point := Vector3(
		lerpf(fitted_bounds.position.x, fitted_bounds.end.x, grip_fraction),
		lerpf(fitted_bounds.position.y, fitted_bounds.end.y, grip_height_fraction),
		fitted_bounds.get_center().z
	)
	source.position = -grip_point
	source.name = "ImportedGLB"
	visual_pivot.add_child(source)
	_add_markers(grip_point, muzzle_sign)

func _lift_dark_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		if instance.mesh != null:
			for surface in range(instance.mesh.get_surface_count()):
				var source_material := instance.get_surface_override_material(surface)
				if source_material == null:
					source_material = instance.mesh.surface_get_material(surface)
				if source_material is StandardMaterial3D:
					var material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
					var color := material.albedo_color
					if maxf(color.r, maxf(color.g, color.b)) < 0.25:
						material.albedo_color = color.lerp(Color(0.78, 0.82, 0.9, color.a), 0.32)
					instance.set_surface_override_material(surface, material)
	for child in node.get_children():
		_lift_dark_materials(child)

func _collect_bounds(node: Node, parent_transform: Transform3D) -> Dictionary:
	var local_transform := Transform3D.IDENTITY
	if node is Node3D:
		local_transform = (node as Node3D).transform
	var node_transform := parent_transform * local_transform
	var result := {"found": false, "bounds": AABB()}
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mesh_bounds := (node as MeshInstance3D).get_aabb()
		for corner_index in range(8):
			var corner: Vector3 = node_transform * mesh_bounds.get_endpoint(corner_index)
			if not result["found"]:
				result["bounds"] = AABB(corner, Vector3.ZERO)
				result["found"] = true
			else:
				result["bounds"] = (result["bounds"] as AABB).expand(corner)
	for child in node.get_children():
		var child_result := _collect_bounds(child, node_transform)
		if not child_result["found"]:
			continue
		if not result["found"]:
			result = child_result
		else:
			result["bounds"] = (result["bounds"] as AABB).merge(child_result["bounds"])
	return result

func _add_markers(grip_point: Vector3, muzzle_sign: float) -> void:
	var to_viewmodel := Basis(Vector3.UP, deg_to_rad(90.0 * muzzle_sign)).scaled(Vector3.ONE * model_scale)
	var grip_marker := Marker3D.new()
	grip_marker.name = "GripPoint"
	grip_marker.position = Vector3.ZERO
	add_child(grip_marker)
	var support_marker := Marker3D.new()
	support_marker.name = "SupportPoint"
	support_marker.position = to_viewmodel * (Vector3(
		lerpf(fitted_bounds.position.x, fitted_bounds.end.x, support_fraction),
		lerpf(fitted_bounds.position.y, fitted_bounds.end.y, grip_height_fraction + 0.12),
		fitted_bounds.get_center().z
	) - grip_point)
	add_child(support_marker)
	var aim_marker := Marker3D.new()
	aim_marker.name = "AimPoint"
	aim_marker.position = to_viewmodel * (Vector3(
		lerpf(fitted_bounds.position.x, fitted_bounds.end.x, aim_fraction),
		lerpf(fitted_bounds.position.y, fitted_bounds.end.y, 0.68),
		fitted_bounds.get_center().z
	) - grip_point)
	add_child(aim_marker)
	var muzzle_x := fitted_bounds.end.x if muzzle_sign > 0.0 else fitted_bounds.position.x
	muzzle_marker = Marker3D.new()
	muzzle_marker.name = "MuzzlePoint"
	muzzle_marker.position = to_viewmodel * (Vector3(muzzle_x, fitted_bounds.get_center().y, fitted_bounds.get_center().z) - grip_point)
	add_child(muzzle_marker)
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.albedo_color = Color(1.0, 0.64, 0.18, 1.0)
	flash_material.emission_enabled = true
	flash_material.emission = Color(1.0, 0.36, 0.06, 1.0)
	flash_material.emission_energy_multiplier = 3.0
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.055
	flash_mesh.height = 0.11
	flash_mesh.material = flash_material
	var flash := MeshInstance3D.new()
	flash.name = "MuzzleFlash"
	flash.mesh = flash_mesh
	flash.position.z = -0.04
	flash.scale = Vector3(1.5, 1.0, 2.2)
	flash.visible = false
	muzzle_marker.add_child(flash)

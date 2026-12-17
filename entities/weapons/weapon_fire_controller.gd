class_name WeaponFireController
extends Node
## Ballistic tracer simulation is independent from the weapon mesh and viewmodel pose.

signal ammo_changed(magazine: int, reserve: int)
signal shot_resolved(hit_position: Vector3, did_hit: bool)

const MAGAZINE_SIZE := 30
const MAX_DISTANCE := 500.0
const INSTANT_HITSCAN_DISTANCE := 200.0
const PROJECTILE_SPEED := 300.0
const TRACER_LENGTH := 1.0
const FIRE_INTERVAL := 0.12
const RELOAD_DURATION := 1.15

var magazine_ammo: int = MAGAZINE_SIZE
var reserve_ammo: int = 90
var cooldown_left: float = 0.0
var reload_left: float = 0.0
var projectiles: Array[Dictionary] = []
var tracer_core_material: StandardMaterial3D

@onready var player: CharacterBody3D = get_parent() as CharacterBody3D
@onready var aim_camera: Camera3D = player.get_node("Head/Camera3D") as Camera3D
@onready var viewmodel: Node = player.get_node("ViewmodelSystem")

func _process(delta: float) -> void:
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left == 0.0:
			var needed: int = MAGAZINE_SIZE - magazine_ammo
			if needed > 0 and reserve_ammo > 0:
				var loaded: int = mini(needed, reserve_ammo)
				magazine_ammo += loaded
				reserve_ammo -= loaded
				ammo_changed.emit(magazine_ammo, reserve_ammo)
	_advance_projectiles(delta)

func try_fire() -> bool:
	if cooldown_left > 0.0 or reload_left > 0.0 or magazine_ammo <= 0:
		return false
	cooldown_left = FIRE_INTERVAL
	magazine_ammo -= 1
	ammo_changed.emit(magazine_ammo, reserve_ammo)
	viewmodel.call("add_recoil")
	viewmodel.call("flash_muzzle")

	var viewport_size := aim_camera.get_viewport().get_visible_rect().size
	var screen_center := viewport_size * 0.5
	var ray_origin := aim_camera.project_ray_origin(screen_center)
	var ray_direction := aim_camera.project_ray_normal(screen_center)
	var muzzle_position: Vector3 = viewmodel.call("get_muzzle_world_position")
	var aim_point := ray_origin + ray_direction * MAX_DISTANCE
	var bullet_direction: Vector3 = (aim_point - muzzle_position).normalized()
	var instant_endpoint := _ballistic_position(muzzle_position, bullet_direction, INSTANT_HITSCAN_DISTANCE, 0.0)
	var instant_query := PhysicsRayQueryParameters3D.create(muzzle_position, instant_endpoint, 0xFFFFFFFF, [player.get_rid()])
	var instant_hit: Dictionary = aim_camera.get_world_3d().direct_space_state.intersect_ray(instant_query)
	if not instant_hit.is_empty():
		_resolve_hit(instant_hit)
		return true
	_spawn_tracer(instant_endpoint, bullet_direction, INSTANT_HITSCAN_DISTANCE)
	return true

func reload() -> void:
	if reload_left > 0.0 or magazine_ammo >= MAGAZINE_SIZE or reserve_ammo <= 0:
		return
	reload_left = RELOAD_DURATION

func _spawn_tracer(start: Vector3, direction: Vector3, initial_distance: float = 0.0) -> void:
	if tracer_core_material == null:
		tracer_core_material = _make_tracer_material(Color(1.0, 0.98, 0.88), Color(1.0, 0.86, 0.58), 0.4)
	var tracer := Node3D.new()
	tracer.name = "TracerDroplet"
	var core := MeshInstance3D.new()
	core.name = "WhiteCore"
	core.mesh = _build_teardrop_mesh(TRACER_LENGTH, 0.024, tracer_core_material)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.add_child(core)
	var tracer_light := OmniLight3D.new()
	tracer_light.name = "SoftTracerLight"
	tracer_light.position = Vector3(0.0, 0.0, -TRACER_LENGTH * 0.62)
	tracer_light.light_color = Color(1.0, 0.84, 0.56)
	tracer_light.light_energy = 0.3
	tracer_light.omni_range = 1.25
	tracer_light.shadow_enabled = false
	tracer.add_child(tracer_light)
	_effect_parent().add_child(tracer)
	tracer.global_position = start
	tracer.look_at(start + direction, Vector3.UP)
	projectiles.append({
		"tracer": tracer,
		"direction": direction,
		"distance": initial_distance,
		"previous_position": start,
		"origin": start,
		"wait_first_frame": true,
	})

func _advance_projectiles(delta: float) -> void:
	for index in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[index]
		if projectile["wait_first_frame"]:
			projectile["wait_first_frame"] = false
			projectiles[index] = projectile
			continue
		var old_distance: float = projectile["distance"]
		var new_distance: float = minf(old_distance + PROJECTILE_SPEED * delta, MAX_DISTANCE)
		var direction: Vector3 = projectile["direction"]
		var previous_position: Vector3 = projectile["previous_position"]
		var next_position := _ballistic_position(previous_position, direction, new_distance, old_distance)
		var query := PhysicsRayQueryParameters3D.create(previous_position, next_position, 0xFFFFFFFF, [player.get_rid()])
		var hit: Dictionary = aim_camera.get_world_3d().direct_space_state.intersect_ray(query)
		var tracer: Node3D = projectile["tracer"]
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			tracer.global_position = hit_position - direction * TRACER_LENGTH
			tracer.look_at(hit_position, Vector3.UP)
			_resolve_hit(hit)
			# Keep the one-meter tracer visible long enough to register at close range.
			get_tree().create_timer(0.12).timeout.connect(tracer.queue_free)
			projectiles.remove_at(index)
			continue
		tracer.global_position = next_position - direction * TRACER_LENGTH
		tracer.look_at(next_position, Vector3.UP)
		projectile["distance"] = new_distance
		projectile["previous_position"] = next_position
		projectiles[index] = projectile
		if new_distance >= MAX_DISTANCE:
			shot_resolved.emit(next_position, false)
			tracer.queue_free()
			projectiles.remove_at(index)

func _ballistic_position(origin: Vector3, direction: Vector3, distance: float, previous_distance: float) -> Vector3:
	var drop_delta := _bullet_drop(distance) - _bullet_drop(previous_distance)
	return origin + direction * (distance - previous_distance) - Vector3.UP * drop_delta

func _resolve_hit(hit: Dictionary) -> void:
	var hit_position: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
	var target: Object = hit.get("collider")
	if target != null:
		if target.has_method(&"apply_damage"):
			target.call(&"apply_damage", 10.0)
		elif target.has_method(&"take_damage"):
			target.call(&"take_damage", 10.0)
	_spawn_impact(hit_position, hit_normal)
	shot_resolved.emit(hit_position, true)

func _bullet_drop(distance: float) -> float:
	if distance <= 200.0:
		return 0.06 * pow(distance / 200.0, 2.0)
	if distance <= 300.0:
		return lerpf(0.06, 0.18, (distance - 200.0) / 100.0)
	return lerpf(0.18, 1.4, clampf((distance - 300.0) / 200.0, 0.0, 1.0))

func _make_tracer_material(color: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = emission
	material.emission_energy_multiplier = energy
	return material

func _build_teardrop_mesh(length: float, max_radius: float, material: Material) -> ArrayMesh:
	# Profile runs from a fine tail to a rounded shoulder and pointed nose.
	var profile: Array[Vector2] = [
		Vector2(0.0, 0.12), Vector2(0.08, 0.38), Vector2(0.22, 0.68),
		Vector2(0.42, 0.9), Vector2(0.62, 1.0), Vector2(0.76, 0.94),
		Vector2(0.88, 0.72), Vector2(0.96, 0.38), Vector2(1.0, 0.025),
	]
	const SIDES := 12
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(profile.size() - 1):
		for side in range(SIDES):
			var next_side := (side + 1) % SIDES
			var a := _teardrop_vertex(profile[ring], side, length, max_radius, SIDES)
			var b := _teardrop_vertex(profile[ring], next_side, length, max_radius, SIDES)
			var c := _teardrop_vertex(profile[ring + 1], side, length, max_radius, SIDES)
			var d := _teardrop_vertex(profile[ring + 1], next_side, length, max_radius, SIDES)
			surface.add_vertex(a)
			surface.add_vertex(c)
			surface.add_vertex(b)
			surface.add_vertex(b)
			surface.add_vertex(c)
			surface.add_vertex(d)
	surface.generate_normals()
	var mesh := surface.commit() as ArrayMesh
	mesh.surface_set_material(0, material)
	return mesh

func _teardrop_vertex(point: Vector2, side: int, length: float, max_radius: float, sides: int) -> Vector3:
	var angle := TAU * float(side) / float(sides)
	var radius := max_radius * point.y
	return Vector3(cos(angle) * radius, sin(angle) * radius, -point.x * length)

func _spawn_impact(position: Vector3, normal: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.065
	mesh.height = 0.13
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.48, 0.12, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.22, 0.035, 1.0)
	material.emission_energy_multiplier = 1.2
	mesh.material = material
	var impact := MeshInstance3D.new()
	impact.mesh = mesh
	impact.position = position + normal * 0.025
	_effect_parent().add_child(impact)
	get_tree().create_timer(0.16).timeout.connect(impact.queue_free)

func _effect_parent() -> Node:
	var active_scene: Node = get_tree().current_scene
	return active_scene if active_scene != null else get_tree().root

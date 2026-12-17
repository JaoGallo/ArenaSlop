class_name WeaponFireController
extends Node
## Ballistic tracer simulation is independent from the weapon mesh and viewmodel pose.

signal ammo_changed(magazine: int, reserve: int)
signal shot_resolved(hit_position: Vector3, did_hit: bool)

const MAGAZINE_SIZE := 30
const MAX_DISTANCE := 500.0
const PROJECTILE_SPEED := 900.0
const TRACER_LENGTH := 1.0
const FIRE_INTERVAL := 0.12
const RELOAD_DURATION := 1.15

var magazine_ammo: int = MAGAZINE_SIZE
var reserve_ammo: int = 90
var cooldown_left: float = 0.0
var reload_left: float = 0.0
var projectiles: Array[Dictionary] = []
var tracer_material: StandardMaterial3D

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
	_spawn_tracer(muzzle_position, bullet_direction)
	return true

func reload() -> void:
	if reload_left > 0.0 or magazine_ammo >= MAGAZINE_SIZE or reserve_ammo <= 0:
		return
	reload_left = RELOAD_DURATION

func _spawn_tracer(start: Vector3, direction: Vector3) -> void:
	if tracer_material == null:
		tracer_material = StandardMaterial3D.new()
		tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tracer_material.albedo_color = Color(0.55, 0.95, 1.0, 1.0)
		tracer_material.emission_enabled = true
		tracer_material.emission = Color(0.25, 0.82, 1.0, 1.0)
		tracer_material.emission_energy_multiplier = 3.0
	var tracer_mesh := BoxMesh.new()
	tracer_mesh.size = Vector3(0.045, 0.045, TRACER_LENGTH)
	tracer_mesh.material = tracer_material
	var tracer := MeshInstance3D.new()
	tracer.mesh = tracer_mesh
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effect_parent().add_child(tracer)
	tracer.global_position = start + direction * (TRACER_LENGTH * 0.5)
	tracer.look_at(tracer.global_position + direction, Vector3.UP)
	projectiles.append({
		"tracer": tracer,
		"direction": direction,
		"distance": 0.0,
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
		var tracer: MeshInstance3D = projectile["tracer"]
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
			tracer.global_position = hit_position - direction * (TRACER_LENGTH * 0.5)
			tracer.look_at(tracer.global_position + direction, Vector3.UP)
			var target: Object = hit.get("collider")
			if target != null:
				if target.has_method(&"apply_damage"):
					target.call(&"apply_damage", 10.0)
				elif target.has_method(&"take_damage"):
					target.call(&"take_damage", 10.0)
			_spawn_impact(hit_position, hit_normal)
			shot_resolved.emit(hit_position, true)
			# Keep the one-meter tracer visible long enough to register even when
			# a nearby obstacle stops the 900 m/s projectile in a single frame.
			get_tree().create_timer(0.12).timeout.connect(tracer.queue_free)
			projectiles.remove_at(index)
			continue
		tracer.global_position = next_position - direction * (TRACER_LENGTH * 0.5)
		tracer.look_at(tracer.global_position + direction, Vector3.UP)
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

func _bullet_drop(distance: float) -> float:
	if distance <= 200.0:
		return 0.06 * pow(distance / 200.0, 2.0)
	if distance <= 300.0:
		return lerpf(0.06, 0.18, (distance - 200.0) / 100.0)
	return lerpf(0.18, 1.4, clampf((distance - 300.0) / 200.0, 0.0, 1.0))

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

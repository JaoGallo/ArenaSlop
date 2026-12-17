extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred(&"_run")

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error(message)

func _run() -> void:
	var arena := (load("res://maps/arenas/movement_lab.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	var player: CharacterBody3D = arena.get_node("Player")
	var main_camera: Camera3D = player.get_node("Head/Camera3D")
	var viewmodel: WeaponViewmodel = player.get_node("ViewmodelSystem")
	var fire_controller: WeaponFireController = player.get_node("WeaponFireController")
	_check(viewmodel.weapon_catalog.size() == 10, "all ten imported weapon resources are in the selector")
	_check(player.call("_weapon_index_for_key", KEY_1) == 0 and player.call("_weapon_index_for_key", KEY_0) == 9,
		"number keys 1 through 0 select the complete weapon catalog")
	var shared_hud_script: Script = player.get_node("HUD/MovementHUD").get_script()
	_check(player.has_node("HUD/MovementHUD/Stats") and player.has_node("HUD/MovementHUD/Prompt")
		and player.has_node("HUD/MovementHUD/Help"), "player has the shared stats, capture prompt and controls HUD")
	for phase_path in ["res://main.tscn", "res://maps/arenas/symmetry_arena.tscn"]:
		var phase_scene := (load(phase_path) as PackedScene).instantiate()
		root.add_child(phase_scene)
		var phase_player: Node = phase_scene.get_node("Player")
		_check(phase_player.get_node("HUD/MovementHUD").get_script() == shared_hud_script,
			"phase uses the same shared HUD scene and script: " + phase_path)
		phase_scene.queue_free()
		await process_frame
	for i in range(5):
		await process_frame
	_check(viewmodel.data != null, "viewmodel has per-weapon resource data")
	_check(viewmodel.data.viewmodel_fov == 55.0 and viewmodel.data.near_clip == 0.02
		and viewmodel.data.far_clip == 5.0, "viewmodel camera starts with configured clipping and FOV")
	_check(viewmodel.viewmodel_viewport.transparent_bg, "SubViewport has transparent background")
	_check(viewmodel.viewmodel_viewport.world_3d != root.get_viewport().world_3d,
		"SubViewport uses an isolated World3D so arena geometry cannot occlude the weapon")
	_check(viewmodel.viewmodel_camera.get_cull_mask_value(20)
		and not main_camera.get_cull_mask_value(20), "viewmodel render layer is exclusive")
	_check(viewmodel.viewmodel_viewport.size.x > 0 and viewmodel.viewmodel_viewport.size.y > 0,
		"SubViewport adapts to the active viewport size")
	_check(viewmodel.weapon_root != null and viewmodel.weapon_root.name == "ActiveWeapon",
		"configured imported weapon is instantiated")
	var markers_present: bool = true
	for marker_name in ["GripPoint", "SupportPoint", "AimPoint", "MuzzlePoint"]:
		markers_present = markers_present and viewmodel.weapon_root.find_child(marker_name, true, false) is Marker3D
	_check(markers_present, "imported weapon exposes all four named markers")
	var barrel_direction := -viewmodel.muzzle_marker.global_basis.z.normalized()
	var camera_direction := -viewmodel.viewmodel_camera.global_basis.z.normalized()
	_check(barrel_direction.angle_to(camera_direction) < deg_to_rad(0.2),
		"weapon muzzle axis is aligned with the camera centerline")
	_check(viewmodel.weapon_root.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"viewmodel has no physical collision")
	var fitted_models_pass: bool = true
	for weapon_index in range(viewmodel.weapon_catalog.size()):
		viewmodel.select_weapon(weapon_index)
		await process_frame
		var adapter := viewmodel.weapon_root as ImportedWeaponAdapter
		fitted_models_pass = fitted_models_pass and adapter != null
		if adapter != null:
			fitted_models_pass = fitted_models_pass and is_equal_approx(adapter.fitted_bounds.size.x * adapter.model_scale, adapter.physical_length_m)
			fitted_models_pass = fitted_models_pass and viewmodel.muzzle_marker.position.z < 0.0
	_check(fitted_models_pass, "all ten weapons use physical length scaling and point down local -Z")
	_check(InputMap.has_action(&"fire") and InputMap.has_action(&"aim") and InputMap.has_action(&"reload"),
		"fire, ADS and reload input actions are registered")
	viewmodel.toggle_editor()
	_check(viewmodel.editor.visible, "F8 editor panel can be toggled on")
	viewmodel.toggle_editor()
	_check(not viewmodel.editor.visible, "F8 editor panel can be toggled off")
	viewmodel.set_ads(true)
	for i in range(30):
		await physics_frame
	_check(viewmodel.aiming_down_sights and viewmodel.pose_offset.position.distance_to(viewmodel.data.ads_position) < 0.03,
		"ADS input transitions to the configured viewmodel pose")
	viewmodel.set_ads(false)
	var target_body := StaticBody3D.new()
	var target_collision := CollisionShape3D.new()
	var target_shape := BoxShape3D.new()
	target_shape.size = Vector3(2, 2, 0.5)
	target_collision.shape = target_shape
	target_body.add_child(target_collision)
	arena.add_child(target_body)
	var ray_origin := main_camera.project_ray_origin(main_camera.get_viewport().get_visible_rect().size * 0.5)
	var ray_direction := main_camera.project_ray_normal(main_camera.get_viewport().get_visible_rect().size * 0.5)
	target_body.global_position = ray_origin + ray_direction * 3.0
	for i in range(3):
		await physics_frame
	var starting_ammo: int = fire_controller.magazine_ammo
	var shot_hit: Array[bool] = [false]
	fire_controller.shot_resolved.connect(func(_position: Vector3, did_hit: bool) -> void: shot_hit[0] = did_hit)
	_check(fire_controller.try_fire(), "ballistic fire accepts a shot")
	_check(fire_controller.magazine_ammo == starting_ammo - 1, "shot consumes one round")
	for i in range(3):
		await process_frame
	_check(shot_hit[0], "moving ballistic tracer hits the target")
	_check(not fire_controller.try_fire(), "fire cadence blocks an immediate second shot")
	fire_controller.reload()
	for i in range(75):
		await physics_frame
	_check(fire_controller.magazine_ammo == 30 and fire_controller.reserve_ammo == 89,
		"reload restores the magazine from reserve ammo")
	viewmodel.add_recoil()
	for i in range(3):
		await process_frame
	_check(not viewmodel.recoil_pivot.rotation.is_zero_approx(), "shot recoil animates an independent pivot")
	print("VIEWMODEL_SMOKE: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

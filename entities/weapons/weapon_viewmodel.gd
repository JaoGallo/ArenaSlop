class_name WeaponViewmodel
extends Node3D
## Owns the viewmodel viewport, transform layers, marker lookup and procedural poses.

const VIEWMODEL_LAYER := 20
const CameraMotion = preload("res://entities/player/camera_motion.gd")
const WEAPON_CATALOG_PATHS := [
	"res://entities/weapons/data/weapon_m4a1.tres",
	"res://entities/weapons/data/weapon_barrett_m82.tres",
	"res://entities/weapons/data/weapon_hk_mp5.tres",
	"res://entities/weapons/data/weapon_spas_12.tres",
	"res://entities/weapons/data/weapon_desert_eagle.tres",
	"res://entities/weapons/data/weapon_colt_python.tres",
	"res://entities/weapons/data/weapon_milkor_mgl.tres",
	"res://entities/weapons/data/weapon_mosquefal_m968.tres",
	"res://entities/weapons/data/weapon_rpg_7.tres",
	"res://entities/weapons/data/weapon_msbs_grot_bayonet.tres",
]

@export var data: WeaponViewmodelData

@onready var viewmodel_viewport: SubViewport = $SubViewport
@onready var viewmodel_camera: Camera3D = $SubViewport/ViewmodelCamera
@onready var pose_offset: Node3D = $SubViewport/ViewmodelCamera/ViewmodelRoot/PoseOffset
@onready var sway_pivot: Node3D = $SubViewport/ViewmodelCamera/ViewmodelRoot/PoseOffset/SwayPivot
@onready var bob_pivot: Node3D = $SubViewport/ViewmodelCamera/ViewmodelRoot/PoseOffset/SwayPivot/BobPivot
@onready var recoil_pivot: Node3D = $SubViewport/ViewmodelCamera/ViewmodelRoot/PoseOffset/SwayPivot/BobPivot/RecoilPivot
@onready var weapon_attachment: Node3D = $SubViewport/ViewmodelCamera/ViewmodelRoot/PoseOffset/SwayPivot/BobPivot/RecoilPivot/WeaponAttachment
@onready var display: TextureRect = $ViewmodelLayer/ViewmodelTexture
@onready var editor: ViewmodelEditor = $EditorLayer/Editor
@onready var ammo_label: Label = $WeaponHUD/Ammo
@onready var weapon_name_label: Label = $WeaponHUD/WeaponName
@onready var weapon_hud_layer: CanvasLayer = $WeaponHUD

var player: CharacterBody3D
var fire_controller: WeaponFireController
var main_camera: Camera3D
var movement_camera: CameraMotion
var weapon_root: Node3D
var weapon_catalog: Array[WeaponViewmodelData] = []
var active_weapon_index: int = 0
var muzzle_marker: Marker3D
var muzzle_flash: MeshInstance3D
var debug_markers: Array[MeshInstance3D] = []
var marker_debug_enabled: bool = false
var aiming_down_sights: bool = false
var editor_open: bool = false
var recoil_offset: Vector3 = Vector3.ZERO
var recoil_velocity: Vector3 = Vector3.ZERO
var jump_offset: float = 0.0
var landing_offset: float = 0.0
var was_grounded: bool = false
var previous_camera_cull_mask: int = 0
var size_signal_connected: bool = false
var weapon_selector_root: Control
var weapon_selector_items: Array[PanelContainer] = []
var weapon_selector_index: int = 0

func _ready() -> void:
	player = get_parent() as CharacterBody3D
	_load_weapon_catalog()
	_build_weapon_selector()
	fire_controller = player.get_node_or_null("WeaponFireController") as WeaponFireController
	main_camera = player.get_node("Head/Camera3D") as Camera3D
	movement_camera = main_camera as CameraMotion
	previous_camera_cull_mask = main_camera.cull_mask
	main_camera.set_cull_mask_value(VIEWMODEL_LAYER, false)
	viewmodel_viewport.own_world_3d = true
	viewmodel_viewport.transparent_bg = true
	viewmodel_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewmodel_camera.current = true
	viewmodel_camera.set_cull_mask_value(VIEWMODEL_LAYER, true)
	viewmodel_camera.fov = data.viewmodel_fov
	viewmodel_camera.near = data.near_clip
	viewmodel_camera.far = data.far_clip
	display.texture = viewmodel_viewport.get_texture()
	_update_viewport_size()
	get_window().size_changed.connect(_update_viewport_size)
	size_signal_connected = true
	_load_saved_configuration()
	pose_offset.position = data.base_position
	pose_offset.rotation = Vector3(deg_to_rad(data.base_rotation.x), deg_to_rad(data.base_rotation.y), deg_to_rad(data.base_rotation.z))
	_spawn_weapon_model()
	_configure_editor()
	_update_weapon_name()
	was_grounded = player.is_on_floor()
	_sync_camera()

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var dt := minf(delta, 0.1)
	_sync_camera()
	_update_pose(dt)
	_keep_viewmodel_visible()
	_update_ammo_display()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		toggle_editor()
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if is_instance_valid(main_camera):
		main_camera.cull_mask = previous_camera_cull_mask
	if size_signal_connected and get_window().size_changed.is_connected(_update_viewport_size):
		get_window().size_changed.disconnect(_update_viewport_size)

func _load_saved_configuration() -> void:
	var save_path := _configuration_save_path()
	if not FileAccess.file_exists(save_path):
		return
	var saved := ResourceLoader.load(save_path) as WeaponViewmodelData
	if saved != null:
		data = saved
		viewmodel_camera.fov = data.viewmodel_fov
		viewmodel_camera.near = data.near_clip
		viewmodel_camera.far = data.far_clip

func _load_weapon_catalog() -> void:
	for resource_path in WEAPON_CATALOG_PATHS:
		var weapon_data := load(resource_path) as WeaponViewmodelData
		if weapon_data != null:
			weapon_catalog.append(weapon_data)
	if weapon_catalog.is_empty() and data != null:
		weapon_catalog.append(data)
	if weapon_catalog.is_empty():
		return
	if data == null:
		data = weapon_catalog[0]
	for index in range(weapon_catalog.size()):
		if weapon_catalog[index].configuration_id == data.configuration_id:
			active_weapon_index = index
			data = weapon_catalog[index]
			return

func select_weapon(index: int) -> void:
	if index < 0 or index >= weapon_catalog.size():
		return
	if index == active_weapon_index and is_instance_valid(weapon_root):
		return
	active_weapon_index = index
	data = weapon_catalog[index]
	_load_saved_configuration()
	viewmodel_camera.fov = data.viewmodel_fov
	viewmodel_camera.near = data.near_clip
	viewmodel_camera.far = data.far_clip
	pose_offset.position = data.base_position
	pose_offset.rotation = Vector3(deg_to_rad(data.base_rotation.x), deg_to_rad(data.base_rotation.y), deg_to_rad(data.base_rotation.z))
	aiming_down_sights = false
	if is_instance_valid(weapon_root):
		weapon_root.free()
	weapon_root = null
	muzzle_marker = null
	muzzle_flash = null
	debug_markers.clear()
	_spawn_weapon_model()
	if editor_open:
		editor.configure(data)
	_update_weapon_name()
	set_weapon_selector_index(index)

func get_weapon_count() -> int:
	return weapon_catalog.size()

func set_weapon_selector_active(active: bool) -> void:
	if weapon_selector_root != null:
		weapon_selector_root.visible = active
	weapon_hud_layer.visible = not active

func set_weapon_selector_index(index: int) -> void:
	if index < 0 or index >= weapon_selector_items.size():
		return
	weapon_selector_index = index
	for item_index in range(weapon_selector_items.size()):
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.10, 0.16, 0.22, 0.96) if item_index == index else Color(0.025, 0.04, 0.06, 0.92)
		style.border_color = Color(0.45, 0.85, 1.0, 1.0) if item_index == index else Color(0.22, 0.32, 0.40, 0.9)
		style.set_border_width_all(2 if item_index == index else 1)
		style.set_corner_radius_all(5)
		weapon_selector_items[item_index].add_theme_stylebox_override("panel", style)

func _build_weapon_selector() -> void:
	var selector_layer := CanvasLayer.new()
	selector_layer.name = "WeaponSelectorLayer"
	selector_layer.layer = 11
	add_child(selector_layer)
	weapon_selector_root = Control.new()
	weapon_selector_root.name = "WeaponSelector"
	weapon_selector_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	weapon_selector_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_selector_root.visible = false
	selector_layer.add_child(weapon_selector_root)
	var panel := PanelContainer.new()
	panel.name = "WeaponSelectorPanel"
	panel.anchor_left = 0.03
	panel.anchor_right = 0.97
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -142.0
	panel.offset_bottom = -18.0
	panel.add_theme_stylebox_override("panel", _weapon_selector_panel_style())
	weapon_selector_root.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "SEGURE Q  •  A / D PARA ESCOLHER  •  SOLTE Q PARA EQUIPAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 15)
	layout.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	layout.add_child(row)
	for index in range(weapon_catalog.size()):
		var item := PanelContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size = Vector2(0.0, 72.0)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(item)
		var labels := VBoxContainer.new()
		labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
		labels.alignment = BoxContainer.ALIGNMENT_CENTER
		item.add_child(labels)
		var number := Label.new()
		number.text = str(index + 1 if index < 9 else 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
		number.add_theme_font_size_override("font_size", 12)
		labels.add_child(number)
		var name_label := Label.new()
		name_label.text = weapon_catalog[index].display_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_font_size_override("font_size", 11)
		labels.add_child(name_label)
		weapon_selector_items.append(item)
	set_weapon_selector_index(active_weapon_index)

func _weapon_selector_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.025, 0.04, 0.94)
	style.border_color = Color(0.28, 0.60, 0.76, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style

func _spawn_weapon_model() -> void:
	if data.weapon_model == null:
		push_warning("WeaponViewmodelData has no weapon_model; the viewmodel will be empty.")
		return
	weapon_root = data.weapon_model.instantiate() as Node3D
	if weapon_root == null:
		push_error("The configured viewmodel scene must have a Node3D root.")
		return
	weapon_root.name = "ActiveWeapon"
	weapon_attachment.add_child(weapon_root)
	_set_render_layer_recursive(weapon_root)
	muzzle_marker = weapon_root.find_child("MuzzlePoint", true, false) as Marker3D
	muzzle_flash = weapon_root.find_child("MuzzleFlash", true, false) as MeshInstance3D
	_create_marker_visuals()

func _set_render_layer_recursive(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = 1 << (VIEWMODEL_LAYER - 1)
	for child in node.get_children():
		_set_render_layer_recursive(child)

func _create_marker_visuals() -> void:
	if weapon_root == null:
		return
	var marker_colors := {
		"GripPoint": Color(0.3, 0.9, 0.5, 1),
		"SupportPoint": Color(0.25, 0.75, 1.0, 1),
		"AimPoint": Color(1.0, 0.85, 0.2, 1),
		"MuzzlePoint": Color(1.0, 0.3, 0.15, 1),
	}
	for marker_name in marker_colors:
		var marker := weapon_root.find_child(marker_name, true, false) as Marker3D
		if marker == null:
			push_warning("Weapon model is missing Marker3D: %s" % marker_name)
			continue
		var sphere := SphereMesh.new()
		sphere.radius = 0.018
		sphere.height = 0.036
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = marker_colors[marker_name]
		sphere.material = material
		var marker_visual := MeshInstance3D.new()
		marker_visual.name = "EditorMarker"
		marker_visual.mesh = sphere
		marker_visual.layers = 1 << (VIEWMODEL_LAYER - 1)
		marker_visual.visible = marker_debug_enabled
		marker.add_child(marker_visual)
		debug_markers.append(marker_visual)

func _configure_editor() -> void:
	editor.configure(data)
	editor.markers_toggled.connect(_set_marker_debug)
	editor.procedures_toggled.connect(_set_procedural_motion)

func _sync_camera() -> void:
	if not is_instance_valid(main_camera):
		return
	viewmodel_camera.global_transform = main_camera.global_transform
	viewmodel_camera.fov = data.viewmodel_fov
	viewmodel_camera.near = data.near_clip
	viewmodel_camera.far = data.far_clip

func _update_viewport_size() -> void:
	if not is_instance_valid(viewmodel_viewport):
		return
	var visible_size := get_viewport().get_visible_rect().size
	viewmodel_viewport.size = Vector2i(maxi(1, int(visible_size.x)), maxi(1, int(visible_size.y)))

func _update_pose(delta: float) -> void:
	var sprinting: bool = player.current_sprinting and player.get_horizontal_speed() > 1.0
	var crouching: bool = player.crouch_amount > 0.15
	var target_position := data.base_position
	var target_rotation := data.base_rotation
	if sprinting and not aiming_down_sights:
		target_position = data.sprint_position
		target_rotation = data.sprint_rotation
	elif crouching and not aiming_down_sights:
		target_position = data.crouch_position
		target_rotation = data.crouch_rotation
	if aiming_down_sights:
		target_position = data.ads_position
		target_rotation = data.ads_rotation
	# In the editor, choosing Sprint or ADS previews that pose immediately,
	# without requiring the player to start running or aim in the game.
	if editor_open and editor.pose_selector != null:
		match editor.pose_selector.selected:
			1:
				target_position = data.sprint_position
				target_rotation = data.sprint_rotation
			2:
				target_position = data.ads_position
				target_rotation = data.ads_rotation
	var response := 1.0 - exp(-maxf(data.sway_speed, 0.1) * delta)
	pose_offset.position = pose_offset.position.lerp(target_position, response)
	pose_offset.rotation = pose_offset.rotation.lerp(Vector3(deg_to_rad(target_rotation.x), deg_to_rad(target_rotation.y), deg_to_rad(target_rotation.z)), response)

	var procedural_scale := 1.0 if data.procedural_motion_enabled else 0.0
	var local_velocity: Vector3 = player.global_basis.inverse() * player.velocity
	var mouse_sway: Vector2 = movement_camera.mouse_sway if movement_camera != null else Vector2.ZERO
	var target_sway_rotation := Vector3(-mouse_sway.y, mouse_sway.x, mouse_sway.x * 0.5) * data.sway_intensity
	var target_sway_position := Vector3(-local_velocity.x * 0.0025, 0.0, 0.0) * data.sway_intensity
	sway_pivot.rotation = sway_pivot.rotation.lerp(target_sway_rotation * procedural_scale, response)
	sway_pivot.position = sway_pivot.position.lerp(target_sway_position * procedural_scale, response)

	var moving: bool = player.get_horizontal_speed() > 0.5 and player.is_on_floor()
	var phase: float = movement_camera.phase if movement_camera != null else 0.0
	var bob_phase := phase * data.bob_frequency
	var bob_weight := 1.0 if moving else 0.0
	var target_bob := Vector3(sin(bob_phase) * data.bob_intensity * 0.65,
		-absf(cos(bob_phase)) * data.bob_intensity, 0.0) * bob_weight
	var grounded := player.is_on_floor()
	if was_grounded and not grounded:
		jump_offset = -data.jump_motion_intensity
	if not was_grounded and grounded:
		landing_offset = data.landing_motion_intensity
	was_grounded = grounded
	jump_offset = move_toward(jump_offset, 0.0, delta * 0.25)
	landing_offset = move_toward(landing_offset, 0.0, delta * 0.45)
	target_bob.y += jump_offset - landing_offset
	bob_pivot.position = bob_pivot.position.lerp(target_bob * procedural_scale, response)

	var spring_rate := maxf(data.recoil_recovery, 0.1)
	recoil_velocity += (-recoil_offset * spring_rate * spring_rate - recoil_velocity * spring_rate * 1.6) * delta
	recoil_offset += recoil_velocity * delta
	recoil_pivot.rotation = recoil_pivot.rotation.lerp(recoil_offset * procedural_scale, response)

func set_ads(enabled: bool) -> void:
	aiming_down_sights = enabled

func add_recoil() -> void:
	recoil_velocity.x += data.recoil_pitch * data.recoil_intensity
	recoil_velocity.y += randf_range(-data.recoil_yaw, data.recoil_yaw) * data.recoil_intensity

func flash_muzzle() -> void:
	if muzzle_flash == null:
		return
	muzzle_flash.visible = true
	get_tree().create_timer(0.055).timeout.connect(func() -> void:
		if is_instance_valid(muzzle_flash):
			muzzle_flash.visible = false)

func get_muzzle_world_position() -> Vector3:
	_sync_camera()
	if muzzle_marker != null:
		return muzzle_marker.global_position
	return viewmodel_camera.global_position - viewmodel_camera.global_basis.z * 0.8

func toggle_editor() -> void:
	editor_open = not editor_open
	editor.visible = editor_open
	if editor_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _set_marker_debug(enabled: bool) -> void:
	marker_debug_enabled = enabled
	for marker in debug_markers:
		marker.visible = enabled

func _set_procedural_motion(enabled: bool) -> void:
	data.procedural_motion_enabled = enabled

func _configuration_save_path() -> String:
	var key := data.configuration_id.strip_edges().to_lower().replace(" ", "_")
	if key.is_empty():
		key = "weapon"
	return "user://weapon_viewmodel_%s.tres" % key

func _keep_viewmodel_visible() -> void:
	# Keep the first-person weapon visible when it overlaps nearby world geometry.
	# Hiding the whole overlay on a single camera-to-muzzle hit made it disappear
	# whenever the player stood close to a wall or other solid object.
	display.visible = true

func _update_weapon_name() -> void:
	if weapon_catalog.is_empty():
		weapon_name_label.text = data.display_name
		return
	var slot := active_weapon_index + 1 if active_weapon_index < 9 else 0
	weapon_name_label.text = "%s  [%d]" % [data.display_name, slot]

func _update_ammo_display() -> void:
	if fire_controller == null:
		ammo_label.visible = false
		return
	ammo_label.visible = true
	ammo_label.text = "%02d  /  %02d" % [int(fire_controller.get("magazine_ammo")), int(fire_controller.get("reserve_ammo"))]

func set_marker_overlay_enabled(enabled: bool) -> void:
	_set_marker_debug(enabled)

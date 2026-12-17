class_name ViewmodelEditor
extends Control
## Small runtime tuning panel. It edits only WeaponViewmodelData values.

signal markers_toggled(enabled: bool)
signal procedures_toggled(enabled: bool)

var data: WeaponViewmodelData
var default_data: WeaponViewmodelData
var pose_selector: OptionButton
var position_fields: Array[SpinBox] = []
var rotation_fields: Array[SpinBox] = []
var fov_field: SpinBox
var sway_field: SpinBox
var bob_field: SpinBox
var recoil_field: SpinBox
var status_label: Label
var show_markers_button: CheckButton
var procedures_button: CheckButton
var grid_enabled: bool = false

func configure(viewmodel_data: WeaponViewmodelData) -> void:
	data = viewmodel_data
	default_data = viewmodel_data.duplicate(true) as WeaponViewmodelData
	_build_interface()
	visible = false

func _build_interface() -> void:
	for child in get_children():
		child.free()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = "ViewmodelTuningPanel"
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size = Vector2(360, 0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 620)
	panel.add_child(scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	var title := Label.new()
	title.text = "VIEWMODEL EDITOR  [F8]"
	title.add_theme_font_size_override("font_size", 20)
	content.add_child(title)
	pose_selector = OptionButton.new()
	pose_selector.add_item("Idle")
	pose_selector.add_item("Sprint")
	pose_selector.add_item("ADS")
	pose_selector.item_selected.connect(_refresh_pose_fields)
	content.add_child(pose_selector)

	var position_heading := Label.new()
	position_heading.text = "Posição da pose"
	content.add_child(position_heading)
	position_fields.clear()
	for axis in ["X", "Y", "Z"]:
		position_fields.append(_add_spin_row(content, "Posição " + axis, -2.0, 2.0, 0.01, _on_pose_position_changed.bind(position_fields.size())))

	var rotation_heading := Label.new()
	rotation_heading.text = "Rotação da pose (graus)"
	content.add_child(rotation_heading)
	rotation_fields.clear()
	for axis in ["X", "Y", "Z"]:
		rotation_fields.append(_add_spin_row(content, "Rotação " + axis, -180.0, 180.0, 1.0, _on_pose_rotation_changed.bind(rotation_fields.size())))

	fov_field = _add_spin_row(content, "FOV do viewmodel", 20.0, 100.0, 0.5, _on_fov_changed)
	sway_field = _add_spin_row(content, "Intensidade do sway", 0.0, 2.0, 0.01, _on_sway_changed)
	bob_field = _add_spin_row(content, "Intensidade do bob", 0.0, 0.2, 0.001, _on_bob_changed)
	recoil_field = _add_spin_row(content, "Intensidade do recoil", 0.0, 1.0, 0.01, _on_recoil_changed)

	show_markers_button = CheckButton.new()
	show_markers_button.text = "Mostrar marcadores"
	show_markers_button.toggled.connect(func(enabled: bool) -> void: markers_toggled.emit(enabled))
	content.add_child(show_markers_button)
	procedures_button = CheckButton.new()
	procedures_button.text = "Movimentos procedurais"
	procedures_button.button_pressed = data.procedural_motion_enabled
	procedures_button.toggled.connect(_on_procedures_changed)
	content.add_child(procedures_button)
	var grid_button := CheckButton.new()
	grid_button.text = "Grade de enquadramento"
	grid_button.toggled.connect(_on_grid_changed)
	content.add_child(grid_button)

	var buttons := HBoxContainer.new()
	content.add_child(buttons)
	var reset_button := Button.new()
	reset_button.text = "Restaurar"
	reset_button.pressed.connect(_restore_defaults)
	buttons.add_child(reset_button)
	var save_button := Button.new()
	save_button.text = "Salvar"
	save_button.pressed.connect(_save_configuration)
	buttons.add_child(save_button)
	var export_button := Button.new()
	export_button.text = "Exportar"
	export_button.pressed.connect(_export_configuration)
	buttons.add_child(export_button)
	status_label = Label.new()
	status_label.text = "F8 fecha o editor."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status_label)
	_refresh_pose_fields(0)
	_refresh_common_fields()

func _add_spin_row(parent: VBoxContainer, label_text: String, minimum: float, maximum: float,
		step: float, callback: Callable) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.step = step
	field.custom_minimum_size.x = 110
	field.value_changed.connect(callback)
	row.add_child(field)
	return field

func _refresh_pose_fields(index: int) -> void:
	if data == null:
		return
	pose_selector.select(index)
	var pose_position := _pose_position(index)
	var pose_rotation := _pose_rotation(index)
	for axis in range(3):
		position_fields[axis].set_value_no_signal(pose_position[axis])
		rotation_fields[axis].set_value_no_signal(pose_rotation[axis])

func _refresh_common_fields() -> void:
	fov_field.set_value_no_signal(data.viewmodel_fov)
	sway_field.set_value_no_signal(data.sway_intensity)
	bob_field.set_value_no_signal(data.bob_intensity)
	recoil_field.set_value_no_signal(data.recoil_intensity)

func _pose_position(index: int) -> Vector3:
	match index:
		1: return data.sprint_position
		2: return data.ads_position
		_: return data.base_position

func _pose_rotation(index: int) -> Vector3:
	match index:
		1: return data.sprint_rotation
		2: return data.ads_rotation
		_: return data.base_rotation

func _set_pose_position(value: Vector3) -> void:
	match pose_selector.selected:
		1: data.sprint_position = value
		2: data.ads_position = value
		_: data.base_position = value

func _set_pose_rotation(value: Vector3) -> void:
	match pose_selector.selected:
		1: data.sprint_rotation = value
		2: data.ads_rotation = value
		_: data.base_rotation = value

func _on_pose_position_changed(value: float, axis: int) -> void:
	var pose := _pose_position(pose_selector.selected)
	pose[axis] = value
	_set_pose_position(pose)

func _on_pose_rotation_changed(value: float, axis: int) -> void:
	var pose := _pose_rotation(pose_selector.selected)
	pose[axis] = value
	_set_pose_rotation(pose)

func _on_fov_changed(value: float) -> void:
	data.viewmodel_fov = value

func _on_sway_changed(value: float) -> void:
	data.sway_intensity = value

func _on_bob_changed(value: float) -> void:
	data.bob_intensity = value

func _on_recoil_changed(value: float) -> void:
	data.recoil_intensity = value

func _on_procedures_changed(enabled: bool) -> void:
	data.procedural_motion_enabled = enabled
	procedures_toggled.emit(enabled)

func _on_grid_changed(enabled: bool) -> void:
	grid_enabled = enabled
	queue_redraw()

func _restore_defaults() -> void:
	var defaults := default_data
	var model := data.weapon_model
	for property in ["base_position", "base_rotation", "viewmodel_fov", "near_clip", "far_clip",
			"ads_position", "ads_rotation", "sprint_position", "sprint_rotation", "crouch_position", "crouch_rotation",
			"sway_intensity", "sway_speed", "bob_intensity", "bob_frequency", "recoil_intensity", "recoil_recovery",
			"recoil_pitch", "recoil_yaw", "jump_motion_intensity", "landing_motion_intensity", "procedural_motion_enabled"]:
		data.set(property, defaults.get(property))
	data.weapon_model = model
	procedures_button.set_pressed_no_signal(data.procedural_motion_enabled)
	_refresh_pose_fields(pose_selector.selected)
	_refresh_common_fields()
	status_label.text = "Valores padrão restaurados."

func _save_configuration() -> void:
	var path := _configuration_path(false)
	var error := ResourceSaver.save(data, path)
	status_label.text = "Salvo em %s" % path if error == OK else "Falha ao salvar: %s" % error

func _export_configuration() -> void:
	var path := _configuration_path(true)
	var error := ResourceSaver.save(data, path)
	if error != OK:
		status_label.text = "Falha ao exportar: %s" % error
		return
	if OS.has_feature("web"):
		var bytes := FileAccess.get_file_as_bytes(path)
		JavaScriptBridge.download_buffer(bytes, "%s.tres" % data.configuration_id, "application/octet-stream")
	status_label.text = "Exportado em %s" % path

func _configuration_path(export_copy: bool) -> String:
	var key := data.configuration_id.strip_edges().to_lower().replace(" ", "_")
	if key.is_empty():
		key = "weapon"
	var suffix := "_export" if export_copy else ""
	return "user://weapon_viewmodel_%s%s.tres" % [key, suffix]

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.028, 0.042, 0.94)
	style.border_color = Color(0.25, 0.58, 0.72, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_top = 10
	style.content_margin_right = 12
	style.content_margin_bottom = 10
	return style

func _draw() -> void:
	if not grid_enabled:
		return
	var color := Color(0.35, 0.82, 0.98, 0.34)
	var rect := get_rect()
	for division in [1.0 / 3.0, 2.0 / 3.0]:
		draw_line(Vector2(rect.size.x * division, 0), Vector2(rect.size.x * division, rect.size.y), color, 1.0)
		draw_line(Vector2(0, rect.size.y * division), Vector2(rect.size.x, rect.size.y * division), color, 1.0)
	draw_rect(Rect2(Vector2.ZERO, rect.size), color, false, 1.0)

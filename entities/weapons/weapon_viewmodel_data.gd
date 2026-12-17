class_name WeaponViewmodelData
extends Resource
## Per-weapon presentation values. Positions are camera-local and rotations are degrees.

@export var weapon_model: PackedScene
@export var configuration_id: String = "placeholder_rifle"
@export var display_name: String = "Placeholder Rifle"
@export var base_position: Vector3 = Vector3(0.31, -0.27, -0.65)
@export var base_rotation: Vector3 = Vector3(0.031, 0.036, 0.0)
@export_range(1.0, 140.0, 0.1) var viewmodel_fov: float = 55.0
@export_range(0.01, 1.0, 0.01) var near_clip: float = 0.02
@export_range(1.0, 20.0, 0.1) var far_clip: float = 5.0

@export var ads_position: Vector3 = Vector3(0.0, -0.15, -0.48)
@export var ads_rotation: Vector3 = Vector3(0.017, 0.0, 0.0)
@export var sprint_position: Vector3 = Vector3(0.31, -0.27, -0.65)
@export var sprint_rotation: Vector3 = Vector3(0.031, 0.036, 0.0)
@export var crouch_position: Vector3 = Vector3(0.31, -0.31, -0.62)
@export var crouch_rotation: Vector3 = Vector3(0.036, 0.036, 0.0)

@export_range(0.0, 2.0, 0.01) var sway_intensity: float = 0.8
@export_range(0.1, 30.0, 0.1) var sway_speed: float = 12.0
@export_range(0.0, 0.2, 0.001) var bob_intensity: float = 0.025
@export_range(0.1, 20.0, 0.1) var bob_frequency: float = 1.0
@export_range(0.0, 1.0, 0.01) var recoil_intensity: float = 0.35
@export_range(0.1, 30.0, 0.1) var recoil_recovery: float = 9.0
@export_range(0.0, 0.5, 0.005) var recoil_pitch: float = 0.10
@export_range(0.0, 0.2, 0.005) var recoil_yaw: float = 0.025
@export_range(0.0, 0.2, 0.005) var jump_motion_intensity: float = 0.035
@export_range(0.0, 0.2, 0.005) var landing_motion_intensity: float = 0.055
@export var procedural_motion_enabled: bool = true

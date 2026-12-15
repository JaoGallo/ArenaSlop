extends Resource
## All movement values are adjustable in the player inspector.
@export_range(1.0, 30.0) var ground_speed: float = 8.5
@export_range(1.0, 100.0) var ground_acceleration: float = 76.0
@export_range(1.0, 100.0) var ground_friction: float = 54.0
@export_range(1.0, 100.0) var air_acceleration: float = 32.0
@export_range(0.1, 15.0) var air_wish_speed: float = 8.5
@export_range(0.0, 100.0) var air_steering: float = 32.0
@export_range(0.0, 100.0) var air_braking: float = 12.0
@export_range(1.0, 40.0) var max_horizontal_speed: float = 19.0
@export_range(1.0, 50.0) var gravity: float = 24.0
@export_range(1.0, 20.0) var jump_speed: float = 8.5
@export_range(1.0, 20.0) var double_jump_speed: float = 7.5
@export var auto_bunny_hop: bool = true
@export_range(0.1, 0.5) var dodge_window: float = 0.25
@export_range(1.0, 30.0) var dodge_speed: float = 15.0
@export_range(0.0, 15.0) var dodge_lift: float = 4.5
@export_range(0.001, 0.02, 0.001) var mouse_sensitivity: float = 0.0025

# Stances and movement mode (initial tuning, not extracted BF3 values).
@export_range(0.5, 8.5) var walk_speed: float = 4.0
@export_range(0.5, 8.5) var crouch_speed: float = 3.2
@export_range(0.8, 1.7) var crouch_height: float = 1.2
@export_range(0.75, 1.6) var crouch_eye_height: float = 1.05
@export_range(0.05, 1.0) var crouch_down_time: float = 0.22
@export_range(0.05, 1.0) var crouch_up_time: float = 0.26
@export_range(0.0, 50.0) var momentum_ground_decay: float = 12.0

# One contact wall jump per airborne sequence, independent from double jump.
@export_range(0.05, 0.8) var wall_dodge_reach: float = 0.12
@export_range(1.0, 25.0) var wall_dodge_speed: float = 11.5
@export_range(0.0, 15.0) var wall_dodge_lift: float = 6.0
@export_range(0.0, 0.3, 0.01) var wall_jump_push_time: float = 0.14

# Low ledges: measured from the player's feet, not from the camera.
@export_range(0.1, 1.0) var mantle_min_height: float = 0.30
@export_range(0.5, 2.0) var mantle_max_height: float = 1.35
@export_range(0.1, 1.0) var mantle_reach: float = 0.65
@export_range(0.15, 1.0) var mantle_short_time: float = 0.35
@export_range(0.15, 1.0) var mantle_tall_time: float = 0.55

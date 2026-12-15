extends Camera3D
## Visual-only camera effects. The body yaw and Head pitch remain immediate.
const COLLISION_MARGIN: float = 0.005

@export_range(0.0, 2.0, 0.05) var intensity: float = 1.0
@export_range(0.0, 1.0, 0.05) var walking_sway_scale: float = 0.75
@export_range(0.0, 0.15, 0.005) var bob_height: float = 0.075
@export_range(0.0, 0.10, 0.005) var bob_width: float = 0.045
@export_range(0.0, 10.0) var strafe_roll_degrees: float = 6.0
@export_range(0.0, 10.0) var mouse_sway_degrees: float = 4.0
@export_range(0.0, 15.0) var air_fov_gain: float = 4.0
@export_range(1.0, 30.0) var response: float = 14.0
@export_range(0.0, 20.0, 0.5) var angular_effect_limit: float = 12.0
@export_range(0.0, 0.3, 0.005) var position_effect_limit: float = 0.19
@onready var body: CharacterBody3D = get_parent().get_parent() as CharacterBody3D
@onready var base_fov: float = fov
var clearance_shape: SphereShape3D = SphereShape3D.new()
var clearance_query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var phase: float = 0.0
var bob_weight: float = 0.0
var locomotion_scale: float = 1.0
var mouse_sway: Vector2 = Vector2.ZERO
var last_local_velocity: Vector3 = Vector3.ZERO
var filtered_accel: Vector3 = Vector3.ZERO
var spring_offset: Vector3 = Vector3.ZERO
var spring_velocity: Vector3 = Vector3.ZERO
var kick_angles: Vector3 = Vector3.ZERO
var kick_velocity: Vector3 = Vector3.ZERO
var mantle_progress: float = 0.0

@export_range(0.0, 2.0, 0.05) var mantle_sway_scale: float = 1.0

func _ready() -> void:
    clearance_query.shape = clearance_shape
    clearance_query.exclude = [body.get_rid()]

func add_mouse_motion(relative: Vector2) -> void:
    var limit := deg_to_rad(mouse_sway_degrees)
    mouse_sway += relative * 0.0007
    mouse_sway = mouse_sway.limit_length(limit)

func kick_launch(strength: float) -> void:
    spring_velocity.y -= 1.15 * strength
    kick_velocity.x += 0.85 * strength

func kick_dodge(side: float) -> void:
    spring_velocity.y -= 0.8
    kick_velocity.z += -side * 2.3
    kick_velocity.x += 0.5

func kick_mantle(height_fraction: float) -> void:
    # A small body dip and pitch at the start of the pull-up, purely visual.
    var strength: float = lerpf(0.7, 1.0, clampf(height_fraction, 0.0, 1.0))
    spring_velocity.y -= 1.7 * strength
    spring_velocity.z += 0.65 * strength
    kick_velocity.x -= 1.6 * strength
    kick_velocity.z += 0.35 * strength

func set_mantle_progress(progress: float) -> void:
    mantle_progress = clampf(progress, 0.0, 1.0)

func _mantle_sway_weight() -> float:
    # No residual offset after completion or cancellation.
    if mantle_progress <= 0.0 or mantle_progress >= 1.0:
        return 0.0
    return sin(PI * mantle_progress) * mantle_sway_scale

func kick_stance(lowering: bool) -> void:
    var direction: float = -1.0 if lowering else 1.0
    spring_velocity.y += direction * 0.65
    kick_velocity.x -= direction * 0.60
    kick_velocity.z += direction * 0.22

func kick_landing(speed: float, local_horizontal: Vector3 = Vector3.ZERO) -> void:
    var strength := clampf(speed / 13.0, 0.25, 1.4)
    spring_velocity.y -= 4.25 * strength
    kick_velocity.x -= 2.52 * strength
    var travel := (local_horizontal / 19.0).limit_length(1.0)
    spring_velocity += travel * 0.8 * strength
    kick_velocity.z -= travel.x * 1.15 * strength
    kick_velocity.x += travel.z * 0.7 * strength

func cycle_intensity() -> void:
    if intensity > 0.75:
        intensity = 0.45
    elif intensity > 0.0:
        intensity = 0.0
    else:
        intensity = 1.0

func reset_motion() -> void:
    phase = 0.0
    bob_weight = 0.0
    locomotion_scale = 1.0
    mouse_sway = Vector2.ZERO
    last_local_velocity = Vector3.ZERO
    filtered_accel = Vector3.ZERO
    spring_offset = Vector3.ZERO
    spring_velocity = Vector3.ZERO
    kick_angles = Vector3.ZERO
    kick_velocity = Vector3.ZERO
    mantle_progress = 0.0
    position = Vector3.ZERO
    rotation = Vector3.ZERO
    fov = base_fov

func _process(delta: float) -> void:
    if delta <= 0.0:
        return
    var dt := minf(delta, 0.1)
    var blend := 1.0 - exp(-response * dt)
    var local := body.global_transform.basis.inverse() * body.velocity
    var speed := Vector2(local.x, local.z).length()
    var grounded := body.is_on_floor()
    locomotion_scale = lerpf(locomotion_scale, walking_sway_scale if grounded else 1.0, blend)
    var target_weight := clampf(speed / 8.5, 0.0, 1.35) if grounded else 0.0
    bob_weight = lerpf(bob_weight, target_weight, blend)
    phase = fmod(phase + speed * 1.7 * dt, TAU)
    filtered_accel = filtered_accel.lerp(((local - last_local_velocity) / dt).limit_length(85.0), blend)
    last_local_velocity = local
    mouse_sway *= exp(-10.0 * dt)
    # Substep damped springs to remain stable at low browser FPS.
    var steps := maxi(1, ceili(dt * 120.0))
    var h := dt / float(steps)
    for i in range(steps):
        spring_velocity += (-220.0 * spring_offset - 18.0 * spring_velocity) * h
        spring_offset += spring_velocity * h
        kick_velocity += (-190.0 * kick_angles - 15.0 * kick_velocity) * h
        kick_angles += kick_velocity * h
    var walking_bob := bob_weight * locomotion_scale
    var bob := Vector3(sin(phase) * bob_width, -cos(phase * 2.0) * bob_height, 0.0) * walking_bob
    var offset := bob + spring_offset + Vector3(-filtered_accel.x * 0.0006, 0.0, -filtered_accel.z * 0.0007) * locomotion_scale
    var roll := -clampf(local.x / 8.5, -1.0, 1.0) * deg_to_rad(strafe_roll_degrees) * locomotion_scale
    var air_pitch := clampf(-local.y * 0.003, -0.06, 0.06) if not grounded else 0.0
    var angles := Vector3(air_pitch + mouse_sway.y + sin(phase * 2.0) * 0.025 * walking_bob,
        -mouse_sway.x * 0.35, roll + mouse_sway.x * 0.6 + sin(phase) * 0.035 * walking_bob) + kick_angles
    # A small shoulder lean and pitch through the lift and crossing, not
    # a new physical movement. The envelope fades out at both ends.
    var mantle_weight := _mantle_sway_weight()
    offset += Vector3(0.018, -0.008, -0.015) * mantle_weight
    angles += Vector3(deg_to_rad(-2.0) * sin(TAU * mantle_progress),
        0.0, deg_to_rad(1.3)) * mantle_weight
    rotation = rotation.lerp((angles * intensity).limit_length(deg_to_rad(angular_effect_limit)), blend)
    var target_fov := base_fov if grounded else base_fov + air_fov_gain * intensity
    fov = lerpf(fov, clampf(target_fov, 1.0, 179.0), blend)
    var candidate := position.lerp((offset * intensity).limit_length(position_effect_limit), blend)
    position = _constrain_offset(candidate)

func _constrain_offset(candidate: Vector3) -> Vector3:
    if candidate.is_zero_approx():
        return candidate
    # Enclose the near plane so camera rotation and FOV cannot clip its corners.
    var half_extents := get_camera_projection().get_viewport_half_extents()
    clearance_shape.radius = sqrt(half_extents.length_squared() + near * near) + COLLISION_MARGIN
    var head := get_parent() as Node3D
    clearance_query.transform = Transform3D(Basis.IDENTITY, head.global_position)
    clearance_query.motion = head.global_basis * candidate
    clearance_query.collision_mask = body.collision_mask
    var space := get_world_3d().direct_space_state
    # cast_motion ignores initial overlaps: suppress cosmetics in a tight space.
    if not space.intersect_shape(clearance_query, 1).is_empty():
        return Vector3.ZERO
    var fractions := space.cast_motion(clearance_query)
    return candidate * fractions[0]

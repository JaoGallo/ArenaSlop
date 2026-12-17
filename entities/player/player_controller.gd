extends CharacterBody3D

const MovementSettings = preload("res://entities/player/movement_settings.gd")
const CameraMotion = preload("res://entities/player/camera_motion.gd")
const MovementMath = preload("res://entities/player/movement_math.gd")
const MantleProbe = preload("res://entities/player/mantle_probe.gd")
const LEVEL_SELECT_SCENE := "res://ui/menus/level_select.tscn"
const WALL_SIDE_ALIGNMENT: float = 0.8 # Within about 37 degrees of either side.
const DODGE_ACTIONS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
const DODGE_DIRECTIONS: Array[Vector3] = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]

@export var movement: MovementSettings = MovementSettings.new()
@onready var head: Node3D = $Head
@onready var camera_motion: CameraMotion = $Head/Camera3D
@onready var body_shape: CollisionShape3D = $CollisionShape3D
var stance_capsule: CapsuleShape3D
var stand_height: float
var stand_eye_height: float
var crouch_requested: bool = false
var crouch_amount: float = 0.0
var run_locked: bool = true
var current_sprinting: bool = false
var previous_run_mode: bool = true
var crouch_blocked_until_release: bool = false
var wall_dodge_available: bool = true
var wall_jump_push_left: float = 0.0
var wall_jump_push_normal: Vector3 = Vector3.ZERO
var mantle_active: bool = false
var mantle_start: Vector3 = Vector3.ZERO
var mantle_raised: Vector3 = Vector3.ZERO
var mantle_target: Vector3 = Vector3.ZERO
var mantle_time: float = 0.0
var mantle_duration: float = 0.45
var mantle_carry: Vector3 = Vector3.ZERO
var mantle_blocks_hop: bool = false
var spawn_position: Vector3
var spawn_yaw: float
var simulation_time: float = 0.0
var last_tap: Dictionary = {}
var air_jump_available: bool = true
var dodge_available: bool = true
var launch_pending: bool = false
var launch_velocity: Vector3 = Vector3.ZERO
var last_move: String = "READY"
var weapon_selector_active: bool = false
var pending_weapon_index: int = 0

func _ready() -> void:
    # Duplicate the shape so one player's stance cannot resize other players.
    stance_capsule = body_shape.shape.duplicate() as CapsuleShape3D
    body_shape.shape = stance_capsule
    stand_height = stance_capsule.height
    stand_eye_height = head.position.y
    spawn_position = global_position
    spawn_yaw = rotation.y

func _input(event: InputEvent) -> void:
    var viewmodel: Node = $ViewmodelSystem
    if event is InputEventKey:
        var keycode: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
        if keycode == KEY_Q and not bool(viewmodel.get("editor_open")):
            if event.pressed and not weapon_selector_active:
                _begin_weapon_selection(viewmodel)
            elif not event.pressed and weapon_selector_active:
                _finish_weapon_selection(viewmodel)
            get_viewport().set_input_as_handled()
            return
        if weapon_selector_active and event.pressed:
            if keycode == KEY_A:
                _step_weapon_selection(viewmodel, -1)
                get_viewport().set_input_as_handled()
                return
            if keycode == KEY_D:
                _step_weapon_selection(viewmodel, 1)
                get_viewport().set_input_as_handled()
                return
    if weapon_selector_active:
        return
    if not bool(viewmodel.get("editor_open")):
        if (event is InputEventMouseButton and event.pressed
                and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]):
            _cycle_weapon(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
            get_viewport().set_input_as_handled()
            return
        if event is InputEventKey and event.pressed and not event.echo:
            var weapon_index := _weapon_index_for_key(event.physical_keycode)
            if weapon_index < 0:
                weapon_index = _weapon_index_for_key(event.keycode)
            if weapon_index >= 0:
                viewmodel.call("select_weapon", weapon_index)
                get_viewport().set_input_as_handled()
                return
    # The browser only allows pointer lock after an explicit user gesture.
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not bool($ViewmodelSystem.get("editor_open")):
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            get_viewport().set_input_as_handled()
    if event.is_action_pressed(&"ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        last_tap.clear()
        get_tree().call_deferred("change_scene_to_file", LEVEL_SELECT_SCENE)
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
        camera_motion.cycle_intensity()
    if event is InputEventKey and event.pressed and not event.echo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        if event.physical_keycode == KEY_CAPSLOCK:
            run_locked = not run_locked
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        camera_motion.add_mouse_motion(event.screen_relative)
        rotate_y(-event.screen_relative.x * movement.mouse_sensitivity)
        head.rotation.x = clampf(head.rotation.x - event.screen_relative.y * movement.mouse_sensitivity,
            deg_to_rad(-89.0), deg_to_rad(89.0))

func _unhandled_input(event: InputEvent) -> void:
    if weapon_selector_active:
        return
    var fire_controller: Node = $WeaponFireController
    var viewmodel: Node = $ViewmodelSystem
    if event.is_action_pressed(&"fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        fire_controller.call("try_fire")
    elif event.is_action_pressed(&"aim") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        viewmodel.call("set_ads", true)
    elif event.is_action_released(&"aim"):
        viewmodel.call("set_ads", false)
    elif event.is_action_pressed(&"reload") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        fire_controller.call("reload")

func _weapon_index_for_key(keycode: int) -> int:
    match keycode:
        KEY_1, KEY_KP_1: return 0
        KEY_2, KEY_KP_2: return 1
        KEY_3, KEY_KP_3: return 2
        KEY_4, KEY_KP_4: return 3
        KEY_5, KEY_KP_5: return 4
        KEY_6, KEY_KP_6: return 5
        KEY_7, KEY_KP_7: return 6
        KEY_8, KEY_KP_8: return 7
        KEY_9, KEY_KP_9: return 8
        KEY_0, KEY_KP_0: return 9
        _: return -1

func _cycle_weapon(direction: int) -> void:
    var viewmodel: Node = $ViewmodelSystem
    var weapon_count := int(viewmodel.get("weapon_catalog").size())
    if weapon_count == 0:
        return
    var active_index := int(viewmodel.get("active_weapon_index"))
    viewmodel.call("select_weapon", posmod(active_index + direction, weapon_count))

func _begin_weapon_selection(viewmodel: Node) -> void:
    weapon_selector_active = true
    pending_weapon_index = int(viewmodel.get("active_weapon_index"))
    $HUD.visible = false
    viewmodel.call("set_weapon_selector_active", true)
    viewmodel.call("set_weapon_selector_index", pending_weapon_index)

func _step_weapon_selection(viewmodel: Node, direction: int) -> void:
    var weapon_count := int(viewmodel.call("get_weapon_count"))
    if weapon_count <= 0:
        return
    pending_weapon_index = posmod(pending_weapon_index + direction, weapon_count)
    viewmodel.call("set_weapon_selector_index", pending_weapon_index)

func _finish_weapon_selection(viewmodel: Node) -> void:
    viewmodel.call("select_weapon", pending_weapon_index)
    weapon_selector_active = false
    viewmodel.call("set_weapon_selector_active", false)
    $HUD.visible = true

func _physics_process(delta: float) -> void:
    simulation_time += delta
    var active: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    if not active:
        last_tap.clear()
    if active and Input.is_action_just_pressed(&"reset_player"):
        respawn()
        return
    if global_position.y < -12.0:
        respawn()
        return

    if mantle_active:
        if not launch_pending:
            _tick_mantle(delta)
            return
        mantle_active = false
        camera_motion.set_mantle_progress(0.0)
    var grounded: bool = is_on_floor()
    if grounded:
        air_jump_available = true
        dodge_available = true
        wall_dodge_available = true
        wall_jump_push_left = 0.0
    var gameplay_input_active: bool = active and not weapon_selector_active
    var axes: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back") if gameplay_input_active else Vector2.ZERO
    var wish: Vector3 = (transform.basis * Vector3(axes.x, 0.0, axes.y)).normalized()
    var horizontal := Vector3(velocity.x, 0.0, velocity.z)
    var jump_pressed: bool = gameplay_input_active and Input.is_action_just_pressed(&"jump")
    var jump_held: bool = gameplay_input_active and Input.is_action_pressed(&"jump")
    var running: bool = run_locked != (active and Input.is_physical_key_pressed(KEY_SHIFT))
    current_sprinting = running and active and axes.length_squared() > 0.01
    _read_stance_input(gameplay_input_active, grounded, running, jump_pressed)
    _update_stance(delta)
    var upright: bool = crouch_amount <= 0.001 and not crouch_requested
    var ground_target: float = movement.ground_speed if running else movement.walk_speed
    if not upright:
        ground_target = movement.crouch_speed
    if not launch_pending and grounded and active and upright and wish.length_squared() > 0.01:
        if _try_start_mantle(wish.normalized(), horizontal, true):
            _tick_mantle(delta)
            return
    if not jump_held:
        mantle_blocks_hop = false
    # Space + forward on a low ledge takes precedence over a regular jump.
    # Only lateral wall jumps are allowed; frontal ledges keep mantle priority.
    if not launch_pending and upright and jump_pressed and axes.y < -0.2:
        var forward: Vector3 = -global_basis.z.normalized()
        if _try_start_mantle(forward, horizontal):
            _tick_mantle(delta)
            return
    var ground_jump: bool = grounded and upright and (jump_pressed or (movement.auto_bunny_hop and jump_held and not mantle_blocks_hop))
    var dodge: Vector3 = _read_dodge(grounded) if gameplay_input_active and upright else Vector3.ZERO
    var wall_jump: Vector3 = Vector3.ZERO
    if not launch_pending and not grounded and upright and jump_pressed and wall_dodge_available:
        wall_jump = _read_wall_jump(wish)
    if wall_jump_push_left > 0.0:
        wall_jump_push_left = maxf(0.0, wall_jump_push_left - delta)
        # Holding the key toward the wall must not immediately erase the push.
        if wish.dot(wall_jump_push_normal) < 0.0:
            wish = wish.slide(wall_jump_push_normal)

    if launch_pending:
        horizontal = Vector3.ZERO
        velocity.y = launch_velocity.y
        launch_pending = false
        wall_jump_push_left = 0.0
        last_move = "JUMP PAD"
        camera_motion.kick_launch(1.0)
    elif not wall_jump.is_zero_approx():
        # Push along the actual wall normal, never along the held input.
        horizontal = horizontal.slide(wall_jump) + wall_jump * movement.wall_dodge_speed
        velocity.y = maxf(velocity.y, movement.wall_dodge_lift)
        wall_dodge_available = false
        wall_jump_push_normal = wall_jump
        wall_jump_push_left = movement.wall_jump_push_time
        last_move = "WALL JUMP"
        camera_motion.kick_dodge((transform.basis.inverse() * wall_jump).x)
        camera_motion.kick_launch(0.55)
    elif not dodge.is_zero_approx():
        horizontal = dodge * movement.dodge_speed
        velocity.y = movement.dodge_lift
        dodge_available = false
        last_move = "DODGE"
        camera_motion.kick_dodge((transform.basis.inverse() * dodge).x)
    elif ground_jump:
        # Skip friction on the jump frame to keep momentum when bunny hopping.
        horizontal = MovementMath.accelerate(horizontal, wish, ground_target, movement.ground_acceleration, delta).limit_length(maxf(ground_target, horizontal.length()))
        velocity.y = movement.jump_speed
        last_move = "JUMP"
        camera_motion.kick_launch(0.4)
    elif grounded:
        var carry_boost: bool = upright and running and horizontal.length() > ground_target and horizontal.normalized().dot(wish) > 0.65
        var friction: float = movement.momentum_ground_decay if carry_boost else movement.ground_friction
        horizontal = MovementMath.move_ground(horizontal, wish, ground_target,
            movement.ground_acceleration, friction, delta)
        velocity.y = 0.0
        last_move = "CROUCH" if not upright else ("GROUND" if running else "WALK")
    else:
        horizontal = MovementMath.steer_air(horizontal, wish, movement.air_wish_speed,
            movement.air_acceleration, movement.air_steering, movement.air_braking, delta)
        velocity.y -= movement.gravity * delta
        if jump_pressed and air_jump_available:
            velocity.y = movement.double_jump_speed
            air_jump_available = false
            last_move = "DOUBLE JUMP"
            camera_motion.kick_launch(0.65)
        elif last_move in ["GROUND", "READY", "WALK", "CROUCH"]:
            last_move = "AIR"

    horizontal = horizontal.limit_length(movement.max_horizontal_speed)
    velocity.x = horizontal.x
    velocity.z = horizontal.z
    var impact_speed: float = maxf(0.0, -velocity.y)
    var landing_direction: Vector3 = global_basis.inverse() * horizontal
    move_and_slide()
    if not grounded and is_on_floor() and impact_speed > 2.0:
        camera_motion.kick_landing(impact_speed, landing_direction)

func _read_dodge(grounded: bool) -> Vector3:
    if not grounded:
        last_tap.clear()
        return Vector3.ZERO
    var result := Vector3.ZERO
    for i in range(DODGE_ACTIONS.size()):
        var action: StringName = DODGE_ACTIONS[i]
        if not Input.is_action_just_pressed(action):
            continue
        var previous: float = float(last_tap.get(action, -100.0))
        last_tap[action] = simulation_time
        if not result.is_zero_approx() or simulation_time - previous > movement.dodge_window:
            continue
        var direction: Vector3 = (global_basis * DODGE_DIRECTIONS[i]).normalized()
        if dodge_available:
            result = direction
        if not result.is_zero_approx():
            last_tap.erase(action)
    return result

func _read_wall_jump(wish: Vector3) -> Vector3:
    if wish.is_zero_approx():
        return Vector3.ZERO
    # A/D only, relative to the current body yaw. Forward/back input alone
    # cannot trigger a wall jump; diagonal movement is still allowed.
    var side: Vector3 = global_basis.x.normalized()
    var lateral_input: float = wish.dot(side)
    if lateral_input < -0.01 and Input.is_action_pressed(&"move_left"):
        return _wall_jump_normal(-side)
    if lateral_input > 0.01 and Input.is_action_pressed(&"move_right"):
        return _wall_jump_normal(side)
    return Vector3.ZERO

func _is_lateral_wall(normal: Vector3) -> bool:
    if absf(normal.y) > 0.25:
        return false
    var horizontal_normal := Vector3(normal.x, 0.0, normal.z).normalized()
    return absf(horizontal_normal.dot(global_basis.x.normalized())) >= WALL_SIDE_ALIGNMENT

func has_side_wall_contact() -> bool:
    if is_on_floor() or not is_on_wall():
        return false
    for i in range(get_slide_collision_count()):
        var collision := get_slide_collision(i)
        for j in range(collision.get_collision_count()):
            if _is_lateral_wall(collision.get_normal(j)):
                return true
    return false

func _wall_jump_normal(toward: Vector3) -> Vector3:
    # Use the real capsule, not a ray from the camera. The short reach is
    # contact tolerance; the player cannot jump from a distant wall.
    var collision := KinematicCollision3D.new()
    if not test_move(global_transform, toward * movement.wall_dodge_reach, collision, safe_margin, false, 4):
        return Vector3.ZERO
    for i in range(collision.get_collision_count()):
        var normal: Vector3 = collision.get_normal(i)
        if not _is_lateral_wall(normal):
            continue
        normal.y = 0.0
        normal = normal.normalized()
        if normal.dot(-toward) >= WALL_SIDE_ALIGNMENT:
            return normal
    return Vector3.ZERO

func _try_start_mantle(forward: Vector3, horizontal: Vector3, auto_step_only: bool = false) -> bool:
    var plan: Dictionary = MantleProbe.find_plan(self, stance_capsule.radius, forward,
        movement.mantle_min_height, movement.mantle_max_height, movement.mantle_reach)
    if plan.is_empty():
        return false
    if auto_step_only:
        var obstacle: Node = plan.get("collider") as Node
        if obstacle == null or not obstacle.is_in_group("auto_jump"):
            return false
    mantle_active = true
    mantle_start = global_position
    mantle_raised = plan["raised"]
    mantle_target = plan["target"]
    mantle_time = 0.0
    var height: float = plan["height"]
    var fraction: float = clampf(inverse_lerp(movement.mantle_min_height, movement.mantle_max_height, height), 0.0, 1.0)
    mantle_duration = lerpf(movement.mantle_short_time, movement.mantle_tall_time, fraction)
    var travel: Vector3 = (mantle_target - mantle_raised).normalized()
    mantle_carry = travel * minf(maxf(0.0, horizontal.dot(travel)) * 0.65, movement.ground_speed)
    velocity = Vector3.ZERO
    wall_jump_push_left = 0.0
    last_tap.clear()
    last_move = "MANTLE"
    camera_motion.set_mantle_progress(0.0)
    camera_motion.kick_mantle(fraction)
    return true

func _tick_mantle(delta: float) -> void:
    mantle_time += delta
    var progress: float = clampf(mantle_time / maxf(mantle_duration, 0.01), 0.0, 1.0)
    camera_motion.set_mantle_progress(progress)
    # Smooth lift followed by crossing. The two sweeps are always separate,
    # even when a physics step crosses the phase boundary.
    const LIFT_END: float = 0.52
    if progress >= LIFT_END and mantle_start.y < mantle_raised.y:
        if global_position.y < mantle_raised.y - 0.002:
            if not _move_mantle_to(Vector3(global_position.x, mantle_raised.y, global_position.z)):
                _abort_mantle()
                return
    var point: Vector3
    if progress < LIFT_END:
        point = mantle_start.lerp(mantle_raised, smoothstep(0.0, LIFT_END, progress))
    else:
        point = mantle_raised.lerp(mantle_target, smoothstep(LIFT_END, 1.0, progress))
    var before: Vector3 = global_position
    if not _move_mantle_to(point):
        _abort_mantle()
        return
    velocity = (global_position - before) / maxf(delta, 0.001)
    if progress >= 1.0:
        mantle_active = false
        mantle_blocks_hop = Input.is_action_pressed(&"jump")
        velocity = mantle_carry
        # Refresh CharacterBody3D floor state after move_and_collide traversal.
        velocity.y = -5.0
        move_and_slide()
        if is_on_floor():
            air_jump_available = true
            dodge_available = true
            wall_dodge_available = true
        last_move = "MANTLE COMPLETE"

func _move_mantle_to(point: Vector3) -> bool:
    var motion: Vector3 = point - global_position
    if motion.length_squared() <= 0.0000001:
        return true
    return move_and_collide(motion) == null

func _abort_mantle() -> void:
    mantle_active = false
    camera_motion.set_mantle_progress(0.0)
    mantle_blocks_hop = Input.is_action_pressed(&"jump")
    velocity = Vector3.DOWN
    move_and_slide()
    last_move = "MANTLE BLOCKED"

func _read_stance_input(active: bool, grounded: bool, running: bool, jump_pressed: bool) -> void:
    var crouch_held: bool = Input.is_physical_key_pressed(KEY_C)
    var sprint_started: bool = active and running and not previous_run_mode
    previous_run_mode = running

    # Holding C overrides the default run mode; an explicit switch back to
    # running cancels crouch until C is released and pressed again.
    if not crouch_held:
        crouch_blocked_until_release = false
    elif not active or sprint_started or (grounded and jump_pressed and crouch_requested):
        crouch_blocked_until_release = true

    var requested: bool = active and crouch_held and not crouch_blocked_until_release and (grounded or crouch_requested)
    if requested != crouch_requested:
        crouch_requested = requested
        camera_motion.kick_stance(crouch_requested)

func _update_stance(delta: float) -> void:
    var target: float = 1.0 if crouch_requested else 0.0
    var duration: float = movement.crouch_down_time if crouch_requested else movement.crouch_up_time
    var next_amount: float = move_toward(crouch_amount, target, delta / maxf(duration, 0.01))
    if is_equal_approx(next_amount, crouch_amount):
        return
    var eased: float = smoothstep(0.0, 1.0, next_amount)
    var height: float = lerpf(stand_height, clampf(movement.crouch_height, stance_capsule.radius * 2.0, stand_height), eased)
    if next_amount < crouch_amount and not _has_stance_clearance(height):
        return
    crouch_amount = next_amount
    _apply_stance(height, lerpf(stand_eye_height, minf(movement.crouch_eye_height, stand_eye_height), eased))

func _has_stance_clearance(height: float) -> bool:
    var probe := CapsuleShape3D.new()
    probe.radius = stance_capsule.radius
    probe.height = height
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = probe
    query.exclude = [get_rid()]
    query.collision_mask = collision_mask
    # Tiny inset from the supporting floor; otherwise its contact can block standing.
    query.transform = Transform3D(global_basis, global_position + Vector3.UP * (height * 0.5 + 0.012))
    return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _apply_stance(height: float, eye: float) -> void:
    stance_capsule.height = height
    body_shape.position.y = height * 0.5
    head.position.y = eye

func launch_from_pad(impulse: Vector3) -> void:
    launch_velocity = Vector3(0.0, maxf(0.0, impulse.y), 0.0)
    launch_pending = true
    air_jump_available = true

func respawn() -> void:
    global_position = spawn_position
    rotation.y = spawn_yaw
    head.rotation.x = 0.0
    velocity = Vector3.ZERO
    last_tap.clear()
    launch_pending = false
    air_jump_available = true
    dodge_available = true
    last_move = "READY"
    wall_dodge_available = true
    wall_jump_push_left = 0.0
    wall_jump_push_normal = Vector3.ZERO
    mantle_active = false
    mantle_blocks_hop = false
    mantle_time = 0.0
    crouch_requested = false
    crouch_blocked_until_release = Input.is_physical_key_pressed(KEY_C)
    previous_run_mode = run_locked != Input.is_physical_key_pressed(KEY_SHIFT)
    crouch_amount = 0.0
    _apply_stance(stand_height, stand_eye_height)
    camera_motion.reset_motion()

func get_horizontal_speed() -> float:
    return Vector2(velocity.x, velocity.z).length()

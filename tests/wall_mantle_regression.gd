extends SceneTree

const PlayerController = preload("res://entities/player/player_controller.gd")
var failures: int = 0

func _initialize() -> void:
    call_deferred(&"_run")

func _check(condition: bool, description: String) -> void:
    if condition:
        print("PASS: ", description)
    else:
        failures += 1
        push_error(description)

func _run() -> void:
    var arena: Node = load("res://maps/arenas/movement_lab.tscn").instantiate()
    root.add_child(arena)
    var player: PlayerController = arena.get_node("Player")
    player.set_physics_process(false)
    await physics_frame
    # West wall inner face x = -21.5, capsule radius = 0.38.
    player.global_position = Vector3(-21.08, 0.8, 16.0)
    player.rotation.y = 0.0
    await physics_frame
    Input.action_press(&"move_left")
    _check(player._read_wall_jump(Vector3.LEFT).dot(Vector3.RIGHT) > 0.95,
        "hold A beside left wall: normal pushes right")
    Input.action_release(&"move_left")
    Input.action_press(&"move_right")
    _check(player._read_wall_jump(Vector3.RIGHT).is_zero_approx(),
        "holding away does not trigger the wall jump")
    Input.action_release(&"move_right")
    Input.action_press(&"move_left")
    Input.action_press(&"move_forward")
    _check(player._read_wall_jump((Vector3.LEFT + Vector3.FORWARD).normalized()).dot(Vector3.RIGHT) > 0.95,
        "diagonal input still permits lateral wall jump")
    Input.action_release(&"move_left")
    Input.action_release(&"move_forward")
    # Same physical wall, but now it is in front of or behind the player.
    player.rotation.y = PI * 0.5
    await physics_frame
    Input.action_press(&"move_forward")
    _check(player._read_wall_jump(-player.global_basis.z).is_zero_approx(),
        "W + Space at frontal wall cannot trigger wall jump")
    Input.action_press(&"move_left")
    _check(player._read_wall_jump((-player.global_basis.z - player.global_basis.x).normalized()).is_zero_approx(),
        "diagonal input cannot turn frontal wall into lateral wall")
    Input.action_release(&"move_left")
    Input.action_release(&"move_forward")
    player.rotation.y = -PI * 0.5
    await physics_frame
    Input.action_press(&"move_back")
    _check(player._read_wall_jump(player.global_basis.z).is_zero_approx(),
        "S + Space at rear wall cannot trigger wall jump")
    Input.action_release(&"move_back")
    player.rotation.y = PI * 0.25
    _check(not player._is_lateral_wall(Vector3.RIGHT), "45 degree frontal-side wall rejected")
    player.rotation.y = PI
    await physics_frame
    Input.action_press(&"move_right")
    _check(player._read_wall_jump(Vector3.LEFT).dot(Vector3.RIGHT) > 0.95,
        "hold D beside right wall: normal pushes left relative to view")
    Input.action_release(&"move_right")
    player.rotation.y = 0.0
    player.global_position.x = -20.0
    await physics_frame
    _check(player._wall_jump_normal(Vector3.LEFT).is_zero_approx(),
        "distant wall cannot trigger wall jump")
    player.global_position = Vector3(-21.08, 0.05, 16.0)
    await physics_frame
    _check(not player._try_start_mantle(Vector3.LEFT, Vector3.ZERO),
        "full-height perimeter wall cannot be climbed from ground")
    # StepOne has top at 0.9, front edge z = 8.
    player.global_position = Vector3(-13.0, 0.02, 8.75)
    player.velocity = Vector3.ZERO
    await physics_frame
    var started: bool = player._try_start_mantle(Vector3.FORWARD, Vector3.ZERO)
    _check(started, "0.9m platform is detected with full capsule clearance")
    if started:
        for i in range(60):
            if not player.mantle_active:
                break
            await physics_frame
            player._tick_mantle(1.0 / 60.0)
        _check(not player.mantle_active and player.global_position.y > 0.88
            and player.global_position.z < 8.0, "continuous mantle reaches platform")
        _check(player.last_move == "MANTLE COMPLETE", "mantle finishes without collision abort")
    player.respawn()
    player.global_position = Vector3(-13.0, 0.02, 8.75)
    var ceiling := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(3.0, 0.2, 2.0)
    shape.shape = box
    ceiling.add_child(shape)
    arena.add_child(ceiling)
    ceiling.global_position = Vector3(-13.0, 2.5, 7.0)
    await physics_frame
    _check(not player._try_start_mantle(Vector3.FORWARD, Vector3.ZERO),
        "insufficient overhead clearance rejects mantle")
    player.camera_motion.set_mantle_progress(0.5)
    _check(player.camera_motion._mantle_sway_weight() > 0.9, "mantle sway peaks during traversal")
    player.camera_motion.set_mantle_progress(1.0)
    _check(is_zero_approx(player.camera_motion._mantle_sway_weight()), "mantle sway ends on completion")
    player.camera_motion.set_mantle_progress(0.5)
    player.respawn()
    _check(is_zero_approx(player.camera_motion._mantle_sway_weight()), "respawn clears mantle sway")
    _check(not player.mantle_active and player.wall_dodge_available and player.air_jump_available,
        "respawn resets traversal state")
    print("WALL_MANTLE_REGRESSION: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)

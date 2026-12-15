extends SceneTree
## Integration checks that do not require a real pointer lock or hardware input.

var failures: int = 0

func _initialize() -> void:
    call_deferred(&"_run")

func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        failures += 1
        push_error(message)

func _ticks(count: int) -> void:
    for i in range(count):
        await physics_frame

func _run() -> void:
    _check(Engine.physics_ticks_per_second == 60, "physics runs at 60 Hz")
    var arena: Node3D = load("res://maps/arenas/movement_lab.tscn").instantiate()
    root.add_child(arena)
    var player: CharacterBody3D = arena.get_node("Player")
    var camera: Camera3D = player.get_node("Head/Camera3D")
    await _ticks(30)

    # Ground speed alone must not widen the FOV.
    player.set_physics_process(false)
    camera.set_process(false)
    player.velocity = Vector3(19, 0, 0)
    for i in range(120):
        camera._process(1.0 / 60.0)
    _check(player.is_on_floor() and is_equal_approx(camera.fov, 90.0),
        "ground movement keeps base FOV at high speed")
    player.respawn()
    player.set_physics_process(true)
    camera.set_process(true)

    # Exercise Area3D signals, not just a direct call to the launch method.
    for pad_name in ["JumpPadA", "JumpPadB"]:
        var pad: Area3D = arena.get_node(pad_name)
        var entries := {"count": 0}
        pad.body_entered.connect(func(body: Node3D) -> void:
            if body == player:
                entries.count += 1)
        pad.rotation = Vector3(0.2, 0.8, 0.1)
        player.respawn()
        player.global_position = pad.global_position + Vector3(0, 0.05, 0)
        player.velocity = Vector3(8, 0, -3)
        var launched: bool = false
        for i in range(12):
            await _ticks(1)
            if player.velocity.y > 15.9:
                launched = true
                break
        _check(launched, pad_name + ": real trigger launches at 16 m/s")
        _check(Vector2(player.velocity.x, player.velocity.z).is_zero_approx(),
            pad_name + ": rotated pad clears entry momentum")
        _check(player.air_jump_available, pad_name + ": double jump remains available")
        await _ticks(24)
        _check(entries.count == 1 and not player.launch_pending and player.velocity.y < 15.9,
            pad_name + ": no duplicate impulse during ascent")

    player.global_position = Vector3(0, 8, 17)
    await _ticks(2)
    player.air_jump_available = false
    player.launch_from_pad(Vector3(7, 16, -9))
    await _ticks(2)
    _check(player.air_jump_available, "pad restores an already consumed air jump")
    player.velocity = Vector3(100, 0, 100)
    await _ticks(2)
    _check(player.get_horizontal_speed() <= player.movement.max_horizontal_speed + 0.001,
        "controller enforces horizontal speed limit")

    player.respawn()
    player.global_position = Vector3(21, 0.03, 17)
    player.velocity = Vector3(19, 0, 0)
    var touched_wall: bool = false
    var stayed_inside: bool = true
    for i in range(8):
        await _ticks(1)
        touched_wall = touched_wall or player.is_on_wall()
        stayed_inside = stayed_inside and player.global_position.x < 21.14
    _check(touched_wall and stayed_inside, "arena wall blocks the player capsule")
    player.global_position.y = -13
    await _ticks(2)
    _check(player.global_position.distance_to(player.spawn_position) < 0.15,
        "falling below the arena triggers respawn")

    player.set_physics_process(false)
    camera.set_process(false)
    player.global_position = Vector3(0, 10, 17)
    player.velocity = Vector3.ZERO
    player.move_and_slide() # Refresh floor contact after teleporting the frozen body.
    for air_velocity in [Vector3.ZERO, Vector3(0, 16, 0), Vector3(0, -16, 0), Vector3(2, 0, 0), Vector3(19, 0, 0)]:
        camera.reset_motion()
        player.velocity = air_velocity
        for i in range(120):
            camera._process(1.0 / 60.0)
        _check(not player.is_on_floor() and is_equal_approx(camera.fov, 94.0),
            "air FOV opens to 94 degrees with velocity %s" % air_velocity)
    player.global_position = player.spawn_position
    player.velocity = Vector3(0, -10, 0)
    player.move_and_slide()
    camera._process(1.0 / 60.0)
    _check(player.is_on_floor() and camera.fov > 90.0 and camera.fov < 94.0,
        "landing starts a smooth return to base FOV")
    for i in range(120):
        camera._process(1.0 / 60.0)
    _check(is_equal_approx(camera.fov, 90.0), "landing restores base FOV")
    player.global_position = Vector3(0, 10, 17)
    player.velocity = Vector3.ZERO
    player.move_and_slide()
    var original_transform := player.transform
    var original_head_transform: Transform3D = player.get_node("Head").transform
    for fps in [15, 30, 60, 144, 240]:
        camera.reset_motion()
        camera.intensity = 1.0
        player.velocity = Vector3(19, -20, 0)
        camera.kick_launch(1.0)
        camera.kick_dodge(1.0)
        camera.kick_landing(20.0)
        var stable: bool = true
        for i in range(fps * 3):
            camera.add_mouse_motion(Vector2(720, -300) / float(fps))
            camera._process(1.0 / float(fps))
            stable = stable and camera.position.is_finite() and camera.rotation.is_finite()
            stable = stable and camera.position.length() <= 0.1901
            stable = stable and camera.rotation.length() <= deg_to_rad(12.01)
            stable = stable and camera.fov >= 90.0 and camera.fov <= 94.001
        _check(stable, "camera stays finite and bounded at %d FPS" % fps)
    _check(player.transform.is_equal_approx(original_transform)
        and player.get_node("Head").transform.is_equal_approx(original_head_transform),
        "camera effects leave body and head transforms unchanged")
    camera.cycle_intensity()
    _check(is_equal_approx(camera.intensity, 0.45), "camera reduced intensity")
    for i in range(120):
        camera._process(1.0 / 60.0)
    _check(is_equal_approx(camera.fov, 91.8), "reduced camera intensity also reduces airborne FOV gain")
    camera.cycle_intensity()
    for i in range(120):
        camera._process(1.0 / 60.0)
    _check(is_zero_approx(camera.intensity) and camera.position.length() < 0.0001
        and camera.rotation.length() < 0.0001 and is_equal_approx(camera.fov, 90.0),
        "disabled camera effects settle to the base pose and FOV")
    camera.cycle_intensity()
    _check(is_equal_approx(camera.intensity, 1.0), "camera intense mode restored")

    # A low ceiling must constrain cosmetics immediately, including an existing offset.
    var ceiling := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(5, 0.2, 5)
    collider.shape = box
    ceiling.add_child(collider)
    arena.add_child(ceiling)
    ceiling.global_position = player.global_position + Vector3(0, 1.9, 0)
    await _ticks(3)
    player.velocity = Vector3.ZERO
    camera.reset_motion()
    camera.spring_offset = Vector3(0, 0.19, 0)
    camera.spring_velocity = Vector3(0, 2, 0)
    camera.position = camera.spring_offset
    camera._process(1.0 / 60.0)
    _check(camera.global_position.y + camera.near < ceiling.global_position.y - 0.1,
        "camera and near-plane clearance stay below a low ceiling")

    player.launch_from_pad(Vector3(0, 16, 0))
    player.respawn()
    _check(not player.launch_pending and camera.position.is_zero_approx()
        and camera.rotation.is_zero_approx() and is_equal_approx(camera.fov, 90.0),
        "respawn clears pending launch and camera springs")
    print("MOVEMENT_REGRESSION: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)

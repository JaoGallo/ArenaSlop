extends SceneTree

const MovementMath = preload("res://entities/player/movement_math.gd")
var failures: int = 0

func _initialize() -> void:
    call_deferred(&"_run")

func _check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)
    else:
        print("PASS: ", message)

func _run() -> void:
    var v: Vector3 = MovementMath.accelerate(Vector3.ZERO, Vector3.FORWARD, 8.5, 60.0, 0.1)
    _check(is_equal_approx(v.length(), 6.0), "ground acceleration")
    v = MovementMath.accelerate(Vector3.FORWARD * 8.5, Vector3.FORWARD, 8.5, 60.0, 0.1)
    _check(is_equal_approx(v.length(), 8.5), "directional speed cap")
    v = MovementMath.accelerate(Vector3.FORWARD * 8.5, Vector3.RIGHT, 2.5, 22.0, 0.1)
    _check(v.length() > 8.5 and v.x > 0.0, "air strafe preserves momentum")
    _check(MovementMath.friction(Vector3.RIGHT, 50.0, 0.1).is_zero_approx(), "friction stops without overshoot")
    v = MovementMath.steer_air(Vector3.FORWARD * 12.0, Vector3.BACK, 8.5, 32.0, 32.0, 12.0, 0.25)
    _check(v.z > 0.0, "air steering reverses momentum")
    v = MovementMath.steer_air(Vector3.FORWARD * 8.0, Vector3.ZERO, 8.5, 32.0, 32.0, 12.0, 0.25)
    _check(is_equal_approx(v.length(), 5.0), "air braking on release")
    var lab: PackedScene = load("res://maps/arenas/movement_lab.tscn")
    if lab == null:
        push_error("Could not load movement lab")
        quit(1)
        return
    var arena: Node = lab.instantiate()
    root.add_child(arena)
    var player = arena.get_node("Player")
    for action in [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump", &"reset_player"]:
        _check(InputMap.has_action(action), "InputMap: " + String(action))
        if InputMap.has_action(action):
            _check(not InputMap.action_get_events(action).is_empty(), "binding: " + String(action))
    for i in range(30):
        await physics_frame
    _check(player.is_on_floor(), "player settles on floor")
    player.launch_from_pad(Vector3(0, 12, -8))
    for i in range(3):
        await physics_frame
    _check(player.velocity.y > 0.0 and is_zero_approx(player.velocity.z) and is_zero_approx(player.velocity.x), "jump pad launch is vertical even with legacy angled impulse")
    _check(arena.get_node("JumpPadA").get("launch").is_equal_approx(Vector3(0, 16, 0)), "pad A vertical")
    _check(arena.get_node("JumpPadB").get("launch").is_equal_approx(Vector3(0, 16, 0)), "pad B vertical")
    player.respawn()
    _check(player.global_position.is_equal_approx(player.spawn_position), "respawn location")
    _check(player.velocity.is_zero_approx(), "respawn resets velocity")
    print("MOVEMENT_SMOKE: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)

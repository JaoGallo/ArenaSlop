extends SceneTree

const MovementMath = preload("res://entities/player/movement_math.gd")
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
    const DT: float = 1.0 / 60.0
    for speed in [8.5, 4.0, 3.2]:
        for turn_rate in [90.0, 180.0, 360.0, 720.0]:
            var v: Vector3 = Vector3.FORWARD * speed
            var bounded: bool = true
            for tick in range(600):
                var wish: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(turn_rate * tick * DT))
                v = MovementMath.move_ground(v, wish, speed, 76.0, 54.0, DT)
                bounded = bounded and v.length() <= speed + 0.001
            _check(bounded, "ground turn %s deg/s at stance %s m/s" % [turn_rate, speed])
    var boost: Vector3 = MovementMath.move_ground(Vector3.FORWARD * 15.0,
        Vector3.FORWARD, 8.5, 76.0, 12.0, DT)
    _check(absf(boost.length() - 14.8) < 0.001, "ground boost decays smoothly")
    for start_speed in [0.0, 8.5, 11.5, 15.0]:
        var air: Vector3 = Vector3.FORWARD * start_speed
        var bounded: bool = true
        for tick in range(600):
            var wish: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(360.0 * tick * DT))
            air = MovementMath.steer_air(air, wish, 8.5, 32.0, 32.0, 12.0, DT)
            bounded = bounded and air.length() <= maxf(8.5, start_speed) + 0.001
        _check(bounded, "air turning preserves but does not generate boost: %s" % start_speed)
    var reverse: Vector3 = MovementMath.steer_air(Vector3.FORWARD * 12.0,
        Vector3.BACK, 8.5, 32.0, 32.0, 12.0, 0.25)
    _check(reverse.z > 0.0, "air steering still reverses momentum")
    print("TURN_SPEED_REGRESSION: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)

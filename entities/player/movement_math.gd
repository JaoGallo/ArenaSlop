extends RefCounted
## Quake-inspired acceleration: limit speed along the desired direction,
## not the entire velocity vector, to allow air strafing.
static func accelerate(current: Vector3, direction: Vector3, wish_speed: float,
        acceleration: float, delta: float) -> Vector3:
    if direction.is_zero_approx():
        return current
    var remaining: float = wish_speed - current.dot(direction)
    if remaining <= 0.0:
        return current
    return current + direction * minf(acceleration * delta, remaining)

static func friction(current: Vector3, deceleration: float, delta: float) -> Vector3:
    return current.move_toward(Vector3.ZERO, deceleration * delta)

## Friction and acceleration must not create extra speed when the view turns.
## Existing impulses may exceed stance speed, but decay instead of compounding.
static func move_ground(current: Vector3, direction: Vector3, wish_speed: float,
        acceleration: float, deceleration: float, delta: float) -> Vector3:
    var slowed := friction(current, deceleration, delta)
    var speed_limit: float = maxf(wish_speed, slowed.length())
    return accelerate(slowed, direction, wish_speed, acceleration, delta).limit_length(speed_limit)

## Steer toward the input direction while retaining speed when turning.
## Releasing input deliberately brakes a little for accurate landings.
static func steer_air(current: Vector3, direction: Vector3, wish_speed: float,
        acceleration: float, steering: float, braking: float, delta: float) -> Vector3:
    if direction.is_zero_approx():
        return current.move_toward(Vector3.ZERO, braking * delta)
    var accelerated := accelerate(current, direction, wish_speed, acceleration, delta)
    var target := direction * maxf(wish_speed, current.length())
    # Steering trades a little momentum for the ability to reverse or land precisely.
    # Turning the mouse is not a source of impulse. Preserve existing boost,
    # but do not allow projected acceleration to create a new one.
    return accelerated.move_toward(target, steering * delta).limit_length(maxf(wish_speed, current.length()))

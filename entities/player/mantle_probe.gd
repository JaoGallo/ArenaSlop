extends RefCounted
## Detect a low, walkable ledge and verify the full standing capsule's path.
## Physics queries only; the controller owns all motion and camera feedback.

const TOP_CLEARANCE: float = 0.06
const EDGE_INSET: float = 0.10

static func find_plan(body: CharacterBody3D, radius: float, forward: Vector3,
        min_height: float, max_height: float, reach: float) -> Dictionary:
    var feet: Vector3 = body.global_position
    var space := body.get_world_3d().direct_space_state
    var exclude: Array[RID] = [body.get_rid()]
    # Multiple heights handle both low obstacles and ledges met during a jump.
    var heights: Array[float] = [0.20, 0.48, 0.80, 1.10]
    for sample in heights:
        if sample >= max_height:
            continue
        var start: Vector3 = feet + Vector3.UP * sample
        var wall: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
            start, start + forward * (radius + reach), body.collision_mask, exclude))
        if wall.is_empty():
            continue
        var normal: Vector3 = wall["normal"]
        if absf(normal.y) > 0.25:
            continue
        normal.y = 0.0
        normal = normal.normalized()
        if normal.dot(-forward) < 0.65:
            continue
        var face: Vector3 = wall["position"]
        # Sample well inside the edge, leaving room for the capsule radius.
        var inside: Vector3 = face - normal * (radius + EDGE_INSET)
        var top_start := Vector3(inside.x, feet.y + max_height + 0.12, inside.z)
        var top_end := Vector3(inside.x, feet.y + min_height - 0.02, inside.z)
        var top: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
            top_start, top_end, body.collision_mask, exclude))
        if top.is_empty():
            continue
        var surface: Vector3 = top["position"]
        var surface_normal: Vector3 = top["normal"]
        var height: float = surface.y - feet.y
        if height < min_height or height > max_height or surface_normal.y < cos(body.floor_max_angle):
            continue
        var target: Vector3 = surface + Vector3.UP * TOP_CLEARANCE
        var raised: Vector3 = Vector3(feet.x, target.y, feet.z)
        # Avoid teleporting: both the lift and the crossing must fit the capsule.
        var raised_transform: Transform3D = body.global_transform
        raised_transform.origin = raised
        if body.test_move(body.global_transform, raised - feet):
            continue
        if body.test_move(raised_transform, target - raised):
            continue
        return {"raised": raised, "target": target, "height": height, "collider": wall["collider"]}
    return {}

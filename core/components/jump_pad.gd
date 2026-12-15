extends Area3D
## All pads launch vertically, regardless of scene rotation.
@export var launch: Vector3 = Vector3(0.0, 16.0, 0.0)

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
    if body.has_method(&"launch_from_pad"):
        body.call(&"launch_from_pad", Vector3(0.0, maxf(0.0, launch.y), 0.0))

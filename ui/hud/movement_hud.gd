extends Control

@export var player_path: NodePath
@onready var player = get_node(player_path)
@onready var stats: Label = $Stats
@onready var prompt: Label = $Prompt

func _process(_delta: float) -> void:
    stats.text = "FPS %d | SPEED %.1f m/s
%s | AIR JUMP: %s" % [
        Engine.get_frames_per_second(), player.get_horizontal_speed(), player.last_move,
        "READY" if player.air_jump_available else "USED"]
    stats.text += " | WALL JUMP: %s | RUN LOCK: %s" % [
        ("CONTACT" if player.has_side_wall_contact() else "READY") if player.wall_dodge_available else "USED", "ON" if player.run_locked else "OFF"]
    prompt.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED

func _draw() -> void:
    var center: Vector2 = size * 0.5
    var color := Color(0.8, 0.96, 1.0, 0.9)
    draw_line(center - Vector2(9, 0), center - Vector2(3, 0), color, 2.0)
    draw_line(center + Vector2(3, 0), center + Vector2(9, 0), color, 2.0)
    draw_line(center - Vector2(0, 9), center - Vector2(0, 3), color, 2.0)
    draw_line(center + Vector2(0, 3), center + Vector2(0, 9), color, 2.0)

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED:
        queue_redraw()

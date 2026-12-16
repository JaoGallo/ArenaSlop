extends Control

const LEVEL_ONE := "res://maps/arenas/movement_lab.tscn"
const LEVEL_TWO := "res://main.tscn"
const LEVEL_THREE := "res://maps/arenas/symmetry_arena.tscn"

func _ready() -> void:
	$Center/Content/LevelOne.pressed.connect(_start_level.bind(LEVEL_ONE))
	$Center/Content/LevelTwo.pressed.connect(_start_level.bind(LEVEL_TWO))
	$Center/Content/LevelThree.pressed.connect(_start_level.bind(LEVEL_THREE))

func _start_level(scene_path: String) -> void:
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Não foi possível abrir a fase: %s" % scene_path)

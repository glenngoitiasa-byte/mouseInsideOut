extends Control

@onready var btn_story: Button = $HBoxContainer/HBoxContainer2/Button
@onready var btn_generation: Button = $HBoxContainer/HBoxContainer2/VBoxContainer/Button3
@onready var btn_creation: Button = $HBoxContainer/HBoxContainer2/VBoxContainer/Button2

const LEVEL_MAP_SCENE: String = "res://scenes/level_map.tscn"
const RANDOM_MENU_SCENE: String = "res://scenes/RandomLevelMenu.tscn"
const CREATION_SCENE: String = ""

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	btn_story.pressed.connect(_on_btn_story_pressed)
	btn_generation.pressed.connect(_on_btn_generation_pressed)
	btn_creation.pressed.connect(_on_btn_creation_pressed)
	
func _on_btn_story_pressed() -> void:
	get_tree().change_scene_to_file(LEVEL_MAP_SCENE)

func _on_btn_generation_pressed() -> void:
	get_tree().change_scene_to_file(RANDOM_MENU_SCENE)

func _on_btn_creation_pressed() -> void:
	get_tree().change_scene_to_file(CREATION_SCENE)

# res://scenes/MainMenu.gd
extends Control

# Ruta a la siguiente pantalla 
const LEVEL_MAP_SCENE: String = "res://scenes/level_map.tscn"
const RANDOM_MENU_SCENE: String = "res://scenes/RandomLevelMenu.tscn"
const ACHIEVEMENTS_SCENE: String = "res://scenes/interfaces/achievements_menu.tscn"
const LEVEL_CHOOSE_SCENE: String = "res://scenes/level_menu.tscn"

@onready var btn_play: Button = $CenterContainer/VBoxContainer/BtnPlay
@onready var btn_creation: Button = $CenterContainer/VBoxContainer/BtnCreation
@onready var btn_achievements: Button = $CenterContainer/VBoxContainer/BtnAchievements
@onready var btn_stats: Button = $CenterContainer/VBoxContainer/BtnStats
@onready var btn_settings: Button = $CenterContainer/VBoxContainer/BtnSettings

func _ready() -> void:
	btn_play.pressed.connect(_on_btn_play_pressed)
	btn_creation.pressed.connect(_on_btn_creation_pressed)
	btn_achievements.pressed.connect(_on_btn_achievements_pressed)
	btn_stats.pressed.connect(_on_btn_stats_pressed)
	btn_settings.pressed.connect(_on_btn_settings_pressed)
	
	# Enfocar automáticamente el primer botón para navegación con teclado
	btn_play.grab_focus()

# 1.  Transición al mapa de niveles
func _on_btn_play_pressed() -> void:
	get_tree().change_scene_to_file(LEVEL_CHOOSE_SCENE)

# 2. Opción Creación
func _on_btn_creation_pressed() -> void:
	get_tree().change_scene_to_file(RANDOM_MENU_SCENE)
# 3. Opción Logros 
func _on_btn_achievements_pressed() -> void:
	get_tree().change_scene_to_file(ACHIEVEMENTS_SCENE)

func _on_btn_stats_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/interfaces/stats.tscn")

# 4. Opción Configuración 
func _on_btn_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/configuration.tscn")

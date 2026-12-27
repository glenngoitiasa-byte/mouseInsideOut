extends Control

@onready var music_slider: HSlider = $Label3/HSlider
@onready var sfx_slider: HSlider = $Label4/HSlider
@onready var btn_reset: Button = $Button
@onready var btn_back: Button = $Button2
@onready var reset_dialog: ConfirmationDialog = $ConfirmationDialog

var music_bus_idx: int
var sfx_bus_idx: int

func _ready() -> void:
	music_bus_idx = AudioServer.get_bus_index("Music")
	sfx_bus_idx = AudioServer.get_bus_index("SFX")
	
	# Cargar valores guardados (por defecto 1.0 = 100%)
	var saved_music: float = SaveManager.current_save.get("music_volume", 1.0)
	var saved_sfx: float = SaveManager.current_save.get("sfx_volume", 1.0)
	
	music_slider.value = saved_music
	sfx_slider.value = saved_sfx
	_apply_bus_volume(music_bus_idx, saved_music)
	_apply_bus_volume(sfx_bus_idx, saved_sfx)
	
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	btn_reset.pressed.connect(_on_btn_reset_pressed)
	reset_dialog.confirmed.connect(_on_reset_confirmed)
	btn_back.pressed.connect(_on_btn_back_pressed)

func _apply_bus_volume(bus_idx: int, linear_val: float) -> void:
	if bus_idx == -1:
		return
	AudioServer.set_bus_mute(bus_idx, linear_val <= 0.001)
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(max(linear_val, 0.001)))

func _on_music_changed(value: float) -> void:
	_apply_bus_volume(music_bus_idx, value)
	SaveManager.current_save["music_volume"] = value

func _on_sfx_changed(value: float) -> void:
	_apply_bus_volume(sfx_bus_idx, value)
	SaveManager.current_save["sfx_volume"] = value

func _on_btn_reset_pressed() -> void:
	reset_dialog.dialog_text = "¿Seguro que quieres borrar todo tu progreso y códigos guardados? Esta acción no se puede deshacer."
	reset_dialog.popup_centered()

func _on_reset_confirmed() -> void:
	# Conservar el volumen elegido al reiniciar el progreso
	var m_vol: float = SaveManager.current_save.get("music_volume", 1.0)
	var s_vol: float = SaveManager.current_save.get("sfx_volume", 1.0)
	
	if SaveManager.has_method("reset_save"):
		SaveManager.reset_save()
	else:
		SaveManager.current_save.clear()
		
	SaveManager.current_save["music_volume"] = m_vol
	SaveManager.current_save["sfx_volume"] = s_vol
	SaveManager.save_game()

func _on_btn_back_pressed() -> void:
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

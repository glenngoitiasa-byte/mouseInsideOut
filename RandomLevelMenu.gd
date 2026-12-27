# res://scenes/RandomLevelMenu.gd
extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const PLAYABLE_LEVEL_SCENE: String = "res://scenes/playable_level.tscn"

@onready var btn_music: Button = $GeneratorSection/VBoxContainer2/Button
@onready var music_popup: PopupPanel = $PopupPanel
@onready var tracks_list: VBoxContainer = $PopupPanel/MarginContainer/VBoxContainer
@onready var preview_player: AudioStreamPlayer = get_node_or_null("PreviewPlayer")
var track_buttons: Array[Button] = []

# Referencias Top y Tarjetas
@onready var btn_back: Button = $VBoxContainer/TopBar/BtnBack
@onready var btn_play_template: Button = $CardScroll/CardHBox/CardTemplante/VBoxContainer/BtnPlay
@onready var template_seed_input: LineEdit = $CardScroll/CardHBox/CardTemplante/VBoxContainer/InputSeed

# Referencias Formulario de Generación
@onready var btn_generate: Button = $GeneratorSection/VBoxContainer/BtnGenerate
@onready var input_name: LineEdit = $GeneratorSection/VBoxContainer3/VBoxContainer2/InputName
@onready var option_algo: OptionButton = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer/VBoxContainer/OptionSub
@onready var input_seed: LineEdit = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer/VBoxContainer2/InputSeed
#@onready var option_size: OptionButton = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer/VBoxContainer3/OptionSize
@onready var input_cheese: LineEdit = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer2/VBoxContainer/InputCheese
@onready var check_dark: CheckBox = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer2/HBoxContainer/CheckDark
@onready var check_password: CheckBox = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer2/HBoxContainer/CheckPassword
@onready var card_hbox: HBoxContainer = $CardScroll/CardHBox
@onready var card_template: Control = $CardScroll/CardHBox/CardTemplante
@onready var spin_size: SpinBox = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer/VBoxContainer3/SpinSize
@onready var spin_cheese: SpinBox = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer2/VBoxContainer/SpinCheese;

@onready var menu_sentencias: MenuButton = $GeneratorSection/VBoxContainer3/VBoxContainer2/HBoxContainer2/VBoxContainer2/OptioKeywords

# Siempre activas
const BASE_TOKENS: Array[String] = [
	"avanzar", "girar_izquierda", "girar_derecha", "escapar",
	"frente_libre", "izquierda_libre", "derecha_libre", "casilla_salida",
	"true", "false", "pass"
]

# Opciones que el jugador puede activar o desactivar
const OPTIONAL_GROUPS: Array[Dictionary] = [
	{"label": "Condicionales (if / elif / else)", "tokens": ["if", "elif", "else", "not", "and", "or"]},
	{"label": "Bucle while", "tokens": ["while", "break"]},
	{"label": "Bucle for", "tokens": ["for", "in", "range", "break"]},
	{"label": "Variables (var)", "tokens": ["var", "pwd", "size"]},
	{"label": "Funciones (func)", "tokens": ["func", "main", "inicio"]}
]

func _ready() -> void:
	btn_back.pressed.connect(_on_btn_back_pressed)
	btn_generate.pressed.connect(_on_btn_generate_pressed)
	
	_setup_dropdowns()
	_setup_size_selector()
	_setup_cheese_selector()
	_load_saved_cards()
	_setup_sentencias_menu()
	_setup_music_popup()

func _setup_dropdowns() -> void:
	option_algo.add_item("Prim")
	option_algo.add_item("Backtracking")
	option_algo.add_item("Kruskal")
	

func _setup_size_selector() -> void:
	spin_size.min_value = 9
	spin_size.max_value = 31
	spin_size.step = 2
	spin_size.value = 17
	#spin_size.get_line_edit().editable = false # Solo scroll o flechas
	
	# Evita escribir o seleccionar texto sin desactivar las flechas ni ponerlo en gris
	var line_edit: LineEdit = spin_size.get_line_edit()
	line_edit.focus_mode = Control.FOCUS_NONE
	line_edit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	spin_size.value_changed.connect(_on_size_changed)
	_on_size_changed(spin_size.value)

func _on_size_changed(new_value: float) -> void:
	var val := int(new_value)
	# Hace que en pantalla se vea "15x15", "17x17", etc.
	spin_size.suffix = "x" + str(val)

func _setup_cheese_selector() -> void:
	spin_cheese.min_value = 0
	spin_cheese.max_value = 5
	spin_cheese.step = 1
	spin_cheese.value = 3
	_lock_spinbox_text(spin_cheese)

func _lock_spinbox_text(spin: SpinBox) -> void:
	var line_edit: LineEdit = spin.get_line_edit()
	line_edit.focus_mode = Control.FOCUS_NONE
	line_edit.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_btn_generate_pressed() -> void:
	# 1. Obtener y validar la semilla
	var seed_text: String = input_seed.text.strip_edges()
	var final_seed: int = seed_text.to_int() if seed_text.is_valid_int() else randi()
	input_seed.text = str(final_seed) # Actualizar el texto por si estaba vacío
	
	# 2. Recopilar el resto de los datos
	var level_name = input_name.text.strip_edges()
	if level_name == "": level_name = "Nivel Aleatorio"
	
	var algo_str = option_algo.get_item_text(option_algo.selected)
	var size_val: int = int(spin_size.value)
	var size_str: String = "%dx%d" % [size_val, size_val] # Ej: "23x23"
	
	var final_cheeses: int = int(spin_cheese.value)
	
	# 3. Empaquetar la tarjeta con todos los datos
	var card_data = {
		"name": level_name,
		"seed": final_seed,
		"size": size_str,
		"cheeses": final_cheeses,
		"algorithm": algo_str,
		"is_dark": check_dark.button_pressed,
		"has_password": check_password.button_pressed
	}
	
	# 4. Guardar la tarjeta en el SaveManager por GlobalState
	print("[CREACIÓN] Guardando y generando laberinto '", level_name, "' con algoritmo: ", algo_str)
	GlobalState.save_random_level_card(card_data)
	
	# 5. Iniciar el nivel
	_launch_level(str(final_seed))
	
func _launch_level(seed_string: String) -> void:
	var final_seed: int = seed_string.to_int() if seed_string.is_valid_int() else randi()
	
	var size_val: int = int(spin_size.value)
	GlobalState.current_maze_width = size_val
	GlobalState.current_maze_height = size_val
	GlobalState.current_cheese_count = int(spin_cheese.value)
	GlobalState.current_allowed_keywords = _get_selected_allowed_keywords()
	
	# NUEVO: pasar modificadores y nombre
	GlobalState.current_is_dark_mode = check_dark.button_pressed
	GlobalState.current_has_password = check_password.button_pressed
	GlobalState.current_random_level_name = input_name.text.strip_edges()
	
	GlobalState.is_random_mode = true
	GlobalState.current_seed = final_seed
	get_tree().change_scene_to_file(PLAYABLE_LEVEL_SCENE)



func _on_btn_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _load_saved_cards() -> void:
	# 1. Ocultar el molde original
	card_template.hide()
	
	# 2. Limpiar tarjetas clonadas anteriormente (por si el menú se recarga)
	for child in card_hbox.get_children():
		if child != card_template:
			child.queue_free()
			
	# 3. Leer los niveles guardados
	var saved_levels: Array = SaveManager.current_save["random_levels_saved"]
	var best_scores = SaveManager.current_save["player_stats"]["best_scores"]
	
	# 4. Generar una tarjeta por cada nivel
	for level_data in saved_levels:
		var new_card = card_template.duplicate()
		card_hbox.add_child(new_card)
		new_card.show()
		
		# Referencias internas de la tarjeta clonada
		var input_seed_card = new_card.get_node("VBoxContainer/InputSeed")
		var btn_play = new_card.get_node("VBoxContainer/BtnPlay")
		
		#  rutas relativas a new_card
		var label_pasos = new_card.get_node_or_null("VBoxContainer/HBoxScore/LabelSteps")
		var label_lineas = new_card.get_node_or_null("VBoxContainer/HBoxBadge/LabelLines")
		var label_quesos = new_card.get_node_or_null("VBoxContainer/HBoxBadge2/LabelCheeses")
		var label_rango = new_card.get_node_or_null("VBoxContainer/HBoxContainer/LabelRank")
		
		# Llenar la semilla
		if input_seed_card:
			input_seed_card.text = str(level_data["seed"])
			input_seed_card.editable = false 
			
		# 5. Cargar Estadísticas y Récords
		var level_key = "random_" + str(int(level_data["seed"]))
		print("[MENU] Buscando llave: ", level_key, " | Guardadas: ", best_scores.keys())
		
		if best_scores.has(level_key):
			var record = best_scores[level_key]
			print("LEYENDO RÉCORD DE ", level_key, ": ", record)
			if label_pasos: label_pasos.text = "Pasos: " + str(record["best_steps"])
			if label_lineas: label_lineas.text = "Líneas: " + str(record["best_lines"])
			if label_quesos: label_quesos.text = "Quesos: " + str(record["max_cheeses"])
			if label_rango: 
				label_rango.text = "Rango: " + str(record["rank"])
				if record["rank"] == "S":
					label_rango.modulate = Color(1, 0.8, 0) # Tinte dorado
		else:
			if label_pasos: label_pasos.text = "Pasos: --"
			if label_lineas: label_lineas.text = "Líneas: --"
			if label_quesos: label_quesos.text = "Quesos: --"
			if label_rango: label_rango.text = "Rango: ?"
			
		# Conectar el botón jugar
		btn_play.pressed.connect(func(): _launch_saved_level(level_data))

func _launch_saved_level(data: Dictionary) -> void:
	GlobalState.is_random_mode = true
	GlobalState.current_seed = data["seed"]
	GlobalState.current_cheese_count = data["cheeses"]
	GlobalState.current_random_level_name = data.get("name", "Nivel Aleatorio")
	
	# NUEVO: restaurar modificadores guardados en la tarjeta
	GlobalState.current_is_dark_mode = data.get("is_dark", false)
	GlobalState.current_has_password = data.get("has_password", false)
	
	var parsed_size: int = _parse_saved_size(data.get("size", "15x15"))
	GlobalState.current_maze_width = parsed_size
	GlobalState.current_maze_height = parsed_size
			
	get_tree().change_scene_to_file(PLAYABLE_LEVEL_SCENE)

func _parse_saved_size(raw_size) -> int:
	if typeof(raw_size) == TYPE_INT or typeof(raw_size) == TYPE_FLOAT:
		return clampi(int(raw_size), 9, 31)
	
	var text := str(raw_size)
	# Compatibilidad con guardados anteriores
	match text:
		"Pequeño (9x9)": return 9
		"Mediano (15x15)": return 15
		"Grande (21x21)": return 21
	
	# Nuevo formato "23x23" -> toma la primera parte antes de la "x"
	var parts := text.split("x")
	if parts.size() > 0 and parts[0].is_valid_int():
		return clampi(parts[0].to_int(), 9, 31)
	
	return 15

func _setup_sentencias_menu() -> void:
	var popup: PopupMenu = menu_sentencias.get_popup()
	popup.clear()
	popup.hide_on_checkable_item_selection = false # Mantiene el menú abierto al hacer clic
	
	# 1. Mostrar las básicas marcadas y bloqueadas (solo informativo)
	popup.add_check_item("Básicas (avanzar, girar, escapar, sensores)", 999)
	var base_idx: int = popup.get_item_index(999)
	popup.set_item_checked(base_idx, true)
	popup.set_item_disabled(base_idx, true)
	popup.add_separator()
	
	# 2. Agregar las opcionales (activadas por defecto)
	for i in range(OPTIONAL_GROUPS.size()):
		popup.add_check_item(OPTIONAL_GROUPS[i]["label"], i)
		var idx: int = popup.get_item_index(i)
		popup.set_item_checked(idx, true)
		
	if not popup.id_pressed.is_connected(_on_sentencia_toggled):
		popup.id_pressed.connect(_on_sentencia_toggled)

func _on_sentencia_toggled(id: int) -> void:
	var popup: PopupMenu = menu_sentencias.get_popup()
	var idx: int = popup.get_item_index(id)
	if idx == -1 or popup.is_item_disabled(idx):
		return
	popup.set_item_checked(idx, not popup.is_item_checked(idx))

func _get_selected_allowed_keywords() -> Array[String]:
	var result: Array[String] = BASE_TOKENS.duplicate()
	var popup: PopupMenu = menu_sentencias.get_popup()
	
	for i in range(OPTIONAL_GROUPS.size()):
		var idx: int = popup.get_item_index(i)
		if idx != -1 and popup.is_item_checked(idx):
			for token in OPTIONAL_GROUPS[i]["tokens"]:
				if not result.has(token):
					result.append(token)
					
	return result

func _setup_music_popup() -> void:
	btn_music.pressed.connect(_on_btn_music_pressed)
	music_popup.popup_hide.connect(_stop_preview)
	
	for child in tracks_list.get_children():
		child.queue_free()
	track_buttons.clear()
	
	for i in range(GlobalState.MUSIC_TRACKS.size()):
		var track: Dictionary = GlobalState.MUSIC_TRACKS[i]
		var row := HBoxContainer.new()
		
		# Botón para seleccionar el track
		var select_btn := Button.new()
		select_btn.text = track["name"]
		select_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		select_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		select_btn.pressed.connect(func(): _select_track(i))
		row.add_child(select_btn)
		track_buttons.append(select_btn)
		
		# Botón de preview (se habilita solo cuando el track tenga archivo)
		var play_btn := Button.new()
		play_btn.text = "▶"
		play_btn.tooltip_text = "Escuchar vista previa"
		play_btn.disabled = track["path"].is_empty()
		play_btn.pressed.connect(func(): _preview_track(i))
		row.add_child(play_btn)
		
		tracks_list.add_child(row)
		
	_update_music_ui()

func _on_btn_music_pressed() -> void:
	music_popup.popup_centered()

func _select_track(index: int) -> void:
	GlobalState.current_music_index = index
	_update_music_ui()
	_stop_preview()
	music_popup.hide()

func _preview_track(index: int) -> void:
	if preview_player == null:
		return
	var path: String = GlobalState.MUSIC_TRACKS[index]["path"]
	if not path.is_empty() and ResourceLoader.exists(path):
		preview_player.stream = load(path)
		preview_player.play()

func _stop_preview() -> void:
	if preview_player != null and preview_player.playing:
		preview_player.stop()

func _update_music_ui() -> void:
	var idx: int = GlobalState.current_music_index
	
	if idx < 0 or idx >= GlobalState.MUSIC_TRACKS.size():
		btn_music.text = "Música: Ninguna"
		for btn in track_buttons:
			btn.modulate = Color(1, 1, 1)
		return
		
	btn_music.text = "Música: " + GlobalState.MUSIC_TRACKS[idx]["name"]
	for i in range(track_buttons.size()):
		track_buttons[i].modulate = Color(0.5, 1.0, 0.5) if i == idx else Color(1, 1, 1)

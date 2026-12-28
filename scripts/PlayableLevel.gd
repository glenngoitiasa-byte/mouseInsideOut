# res://scenes/PlayableLevel.gd
extends Control

# Configuración de mapa
var START_CELL: Vector2i = Vector2i(1, 1)
var START_DIR_INDEX: int = 1 
var GOAL_CELL: Vector2i = Vector2i(1, 14) # Coordenadas de salida pred
const MAX_COLLISIONS: int = 5
const MAX_CONSOLE_LINES: int = 150

@onready var btn_pause: Button = $MainHBox/RightVBox/ControlsHBox/BtnExecute
@onready var btn_step: Button = $MainHBox/RightVBox/ControlsHBox/BtnStep
@onready var btn_step_back: Button = $MainHBox/RightVBox/ControlsHBox/BtnStepBack

# Referencias a nodos de UI
@onready var code_editor: CodeEdit = $MainHBox/RightVBox/CodeEditor
@onready var console_log: RichTextLabel = $MainHBox/LeftVBox/ConsoleContainer/ConsoleLog
@onready var btn_execute: Button = $MainHBox/RightVBox/ControlsHBox/BtnExecute
@onready var btn_stop: Button = $MainHBox/RightVBox/ControlsHBox/BtnStop
@onready var btn_free_view: Button = $MainHBox/RightVBox/ControlsHBox/BtnView
@onready var viewport_container: SubViewportContainer = $MainHBox/LeftVBox/MazeArea/SubViewportContainer
@onready var btn_hint: Button = $MainHBox/RightVBox/ControlsHBox/BtnHint
@onready var guide_dialog: AcceptDialog = $AcceptDialog
@onready var speed_slider: HSlider = $MainHBox/RightVBox/ControlsHBox/VBoxContainer/SpeedSlider

@onready var btn_tab1: Button = $MainHBox/RightVBox/HBoxContainer/Tab1
@onready var btn_tab2: Button = $MainHBox/RightVBox/HBoxContainer/Tab2
@onready var btn_tab3: Button = $MainHBox/RightVBox/HBoxContainer/Tab3
@onready var btn_exit: Button = $MainHBox/RightVBox/HBoxContainer/Exit
@onready var exit_dialog: ConfirmationDialog = $ExitDialog

# Referencias a nodos de la escena
@onready var mouse_character: MouseCharacter = $MainHBox/LeftVBox/MazeArea/SubViewportContainer/SubViewport/Node2D/MouseCharacter
@onready var map_container: Node2D = $MainHBox/LeftVBox/MazeArea/SubViewportContainer/SubViewport/Node2D
@onready var free_camera: Camera2D = $MainHBox/LeftVBox/MazeArea/SubViewportContainer/SubViewport/FreeCamera


@onready var guide_popup: PopupPanel = $LevelGuidePopup
@onready var guide_title_label: Label = $LevelGuidePopup/MarginContainer/VBoxContainer/LabelTitle
@onready var guide_body_label: RichTextLabel = $LevelGuidePopup/MarginContainer/VBoxContainer/LabelBody
@onready var btn_close_guide: Button = $LevelGuidePopup/MarginContainer/VBoxContainer/BtnClose

@onready var results_popup: PopupPanel = $ResultsPopup
@onready var result_title_label: Label = $ResultsPopup/MarginContainer/VBoxContainer/LabelResultTitle
@onready var result_rank_label: RichTextLabel = $ResultsPopup/MarginContainer/VBoxContainer/LabelRank
@onready var result_stats_label: RichTextLabel = $ResultsPopup/MarginContainer/VBoxContainer/RichTextLabelStats
@onready var btn_retry_level: Button = $ResultsPopup/MarginContainer/VBoxContainer/HBoxContainer/BtnRetryLevel
@onready var btn_next_level: Button = $ResultsPopup/MarginContainer/VBoxContainer/HBoxContainer/BtnNextOrMap

@onready var btn_answer: Button = $MainHBox/RightVBox/HBoxContainer/answer
@onready var btn_clear: Button = $MainHBox/RightVBox/HBoxContainer/Clear
@onready var answer_dialog: ConfirmationDialog = $ConfirmationDialog
@onready var clear_dialog: ConfirmationDialog = $ConfirmationDialog2

var is_showing_answer: bool = false

# Código óptimo por nivel de historia
const LEVEL_OPTIMAL_CODES: Dictionary = {
	1: "avanzar()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\navanzar()\ngirar_izquierda()\navanzar()\navanzar()\ngirar_izquierda()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\nif casilla_salida():\n\tescapar()",
	2: "avanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\navanzar()\ngirar_izquierda()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\ngirar_izquierda()\navanzar()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\ngirar_derecha()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\navanzar()\nif casilla_salida():\n\tescapar()",
	3: "while frente_libre():\n\tavanzar()\n\tif casilla_salida():\n\t\tescapar()\n\tif derecha_libre():\n\t\tgirar_derecha()\n\tif izquierda_libre():\n\t\tgirar_izquierda()",
	4: "func inicio():\n\tbuscarMOUS()\n\tsalir()\n\nfunc salir():\n\tgirar_derecha()\n\twhile frente_libre():\n\t\tavanzar()\n\t\tif casilla_salida():\n\t\t\tescapar()\n\t\tif not frente_libre():\n\t\t\trecolectar()\n\t\t\tgirar_derecha()\n\t\t\tgirar_derecha()\n\nfunc buscarMOUS():\n\tvar i = 0\n\tvar e = 0\n\twhile frente_libre():\n\t\tavanzar()\n\t\tif izquierda_libre() and not frente_libre():\n\t\t\tgirar_izquierda()\n\t\tif derecha_libre() and not frente_libre():\n\t\t\tgirar_derecha()\n\t\tif not derecha_libre() and not izquierda_libre() and not frente_libre():\n\t\t\trecolectar()\n\t\t\tgirar_izquierda()\n\t\t\tgirar_izquierda()\n\t\tif izquierda_libre() and frente_libre() and not derecha_libre():\n\t\t\ti = i+1\n\t\t\tif i == 8:\n\t\t\t\tgirar_izquierda()\n\t\t\t\ti = 0\n\t\tif izquierda_libre() and frente_libre() and derecha_libre():\n\t\t\te = e+1\n\t\t\tif e == 4:\n\t\t\t\tbreak",
	5: ""
}

# Sistema de guardado en caché de las pestañas
# Identificador único de nivel para la memoria de pestañas
var level_key: String = ""
var saved_codes: Array = ["", "", ""]
var current_tab_index: int = 0

# Referencias dinámicas 
var tilemap_layer: TileMapLayer = null
var collectibles_node: Node2D = null
var current_map_node: Node2D = null

# Estado del nivel y Recolectables
var is_executing: bool = false
var execution_start_time: float = 0.0
var collision_count: int = 0

var password_collected: Array[String] = []
var level_state: String = "READY"
var step_count: int = 0
var current_execution_id: int = 0
var console_line_count: int = 0

# Variables temporales para la ejecución actual evaluzación
var run_collisions: int = 0
var run_steps: int = 0
var run_cheeses: int = 0

var is_paused: bool = false
var step_requested: bool = false

# Variables de camara libre
var is_free_view_enabled: bool = false
var is_dragging_map: bool = false

var mouse_camera: Camera2D = null
const MIN_ZOOM: float = 0.5
const MAX_ZOOM: float = 2.5
const ZOOM_STEP: float = 0.15

var map_bounds: Rect2 = Rect2()


var history_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var current_view_snap: Dictionary = {}

var active_executing_line: int = -1 # Línea 0-indexed que se está ejecutando (-1 = ninguna)
	

@export var icon_free_view_on: Texture2D
@export var icon_free_view_off: Texture2D

const LEVEL_STARTER_CODES: Dictionary = {
	1: "avanzar()\navanzar()\navanzar()\ngirar_derecha()\navanzar()",
	2: "avanzar()\navanzar()\navanzar()\navanzar()\nif derecha_libre():\n\tgirar_derecha()\n\tavanzar()",
	3: "while frente_libre():\n\tavanzar()\n\tif derecha_libre():\n\t\tgirar_derecha()",
	4: "",
	5: ""
}


const LEVEL_GUIDES: Dictionary = {
	1: {
		"title": "Nivel 1: Secuencia",
		"body": "Cada línea se ejecuta de arriba abajo en orden.\n\nComandos base: [color=#58a6ff][b]avanzar()[/b][/color], [color=#58a6ff][b]girar_derecha()[/b][/color], [color=#58a6ff][b]girar_izquierda()[/b][/color] y [color=#58a6ff][b]escapar()[/b][/color].\n\nTienes un ejemplo listo en la [b]Pestaña 1[/b]: presiona [b]Ejecutar[/b] para ver cómo se mueve el ratón y luego complétalo hasta la meta."
	},
	2: {
		"title": "Nivel 2: Condicional if para escapar",
		"body": "Usa [color=#ff7b72][b]if[/b][/color] para ejecutar el bloque [b]tabulado[/b] solo cuando se cumpla una condición, como [color=#79c0ff][b]casilla_salida()[/b][/color] o [color=#79c0ff][b]frente_libre()[/b][/color].\n\nCuando estés en la meta, llama a [color=#58a6ff][b]escapar()[/b][/color] dentro del [color=#ff7b72][b]if[/b][/color] para activar la salida sin penalizaciones.\n\nPrueba primero el código de la [b]Pestaña 1[/b] y ajusta tu condición para escapar."
	},
	3: {
		"title": "Nivel 2: Bucle while",
		"body": "La estructura [color=#ff7b72][b]while[/b][/color] repite el bloque [b]tabulado[/b] mientras su condición sea verdadera.\n\nEjemplo de sensor: [color=#79c0ff][b]frente_libre()[/b][/color].\n\nPrueba primero el código de la [b]Pestaña 1[/b] y luego adapta los giros para recorrer las bifurcaciones."
	},
	4: {
		"title": "Nivel 3: Visión reducida",
		"body": "En la penumbra conviene combinar [color=#ff7b72][b]while[/b][/color] y [color=#ff7b72][b]if[/b][/color] con sensores:\n[color=#79c0ff][b]frente_libre()[/b][/color], [color=#79c0ff][b]izquierda_libre()[/b][/color] y [color=#79c0ff][b]derecha_libre()[/b][/color].\n\nEjecuta la [b]Pestaña 1[/b] como base y amplía su lógica para avanzar sin chocar."
	},
	5: {
		"title": "Nivel 4: Variables",
		"body": "Declara variables con [color=#d2a8ff][b]var[/b][/color] (como contadores) para llevar el control de tu progreso y recolectar los caracteres en orden.\n\nCorre primero el ejemplo de la [b]Pestaña 1[/b] y constrúyelo desde ahí."
	},
	#6: {
	#	"title": "Nivel 5: Cambio dinámico",
	#	"body": "Las posiciones cambian en cada partida, así que evita rutas rígidas y apoya tu avance en [color=#ff7b72][b]while[/b][/color], [color=#ff7b72][b]if[/b][/color]/[color=#ff7b72][b]else[/b][/color] y [color=#d2a8ff][b]var[/b][/color].\n\nEmpieza probando la [b]Pestaña 1[/b] y ajusta tu estrategia."
	#}
}


func _ready() -> void:
	if btn_answer != null:
		btn_answer.pressed.connect(_on_btn_answer_pressed)
		# Ocultar o desactivar en modo aleatorio si no hay solución fija
		btn_answer.visible = not GlobalState.is_random_mode
	if btn_clear != null:
		btn_clear.pressed.connect(_on_btn_clear_pressed)
	if answer_dialog != null:
		answer_dialog.confirmed.connect(_on_answer_confirmed)
	if clear_dialog != null:
		clear_dialog.confirmed.connect(_on_clear_confirmed)
		
	if mouse_character != null:
		mouse_camera = mouse_character.find_child("Camera2D", true, false) as Camera2D
		if mouse_camera != null:
			mouse_camera.enabled = true
			mouse_camera.make_current()
			
	if free_camera != null:
		free_camera.enabled = false

	if btn_close_guide != null and guide_popup != null:
		btn_close_guide.pressed.connect(guide_popup.hide)
	
	if btn_step_back != null:
		btn_step_back.pressed.connect(_on_btn_step_back_pressed)

	# Forzar Toggle Mode para que la señal 'toggled' sí se dispare
	btn_free_view.toggle_mode = true
	btn_free_view.text = ""
	btn_free_view.icon = icon_free_view_off
	btn_free_view.tooltip_text = "Activar vista libre"
	btn_free_view.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Opcional: descomenta si quieres que el sprite se escale al tamaño del botón
	# btn_free_view.expand_icon = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	
	btn_free_view.toggled.connect(_on_btn_free_view_toggled)
	viewport_container.gui_input.connect(_on_viewport_gui_input)
	
		#Indicador de línea
	_setup_execution_line_indicator()
	
	# 1. Obtener clave de nivel real
	current_level_number = GlobalState.current_selected_level
	if not GlobalState.is_random_mode:
		level_key = "history_" + str(current_level_number)
	else:
		level_key = "random_" + str(GlobalState.current_seed)
	_load_or_init_level_codes()
		
	# 2. Garantizar que SaveManager tenga la estructura de diccionario correcta
	if not SaveManager.current_save.has("player_codes") or typeof(SaveManager.current_save["player_codes"]) != TYPE_DICTIONARY:
		SaveManager.current_save["player_codes"] = {}

	# 3. Leer o inicializar las 3 pestañas del nivel activo
	var all_codes: Dictionary = SaveManager.current_save["player_codes"]
	var is_new_entry: bool = not all_codes.has(level_key) or typeof(all_codes[level_key]) != TYPE_ARRAY

	if not is_new_entry:
		saved_codes = all_codes[level_key].duplicate()
		while saved_codes.size() < 3:
			saved_codes.append("")
		# Si la Pestaña 1 quedó vacía y no es modo aleatorio, precargamos el ejemplo del nivel
		if not GlobalState.is_random_mode and String(saved_codes[0]).strip_edges().is_empty() and LEVEL_STARTER_CODES.has(current_level_number):
			saved_codes[0] = LEVEL_STARTER_CODES[current_level_number]
	else:
		var starter: String = ""
		if not GlobalState.is_random_mode and LEVEL_STARTER_CODES.has(current_level_number):
			starter = LEVEL_STARTER_CODES[current_level_number]
		saved_codes = [starter, "", ""]
		all_codes[level_key] = saved_codes.duplicate()
		SaveManager.save_game()
	_open_level_guide()
	
	if btn_retry_level != null:
		btn_retry_level.pressed.connect(_on_btn_retry_level_pressed)
	if btn_next_level != null:
		btn_next_level.pressed.connect(_on_btn_next_level_pressed)
	
	# 4. Asignar explícitamente el texto de la pestaña activa al editor
	current_tab_index = 0
	code_editor.text = saved_codes[current_tab_index]
		
	# 5. Configurar UI y señales
	speed_slider.min_value = 0.25
	speed_slider.max_value = 3.0
	speed_slider.step = 0.05
	speed_slider.value = 1.0
	speed_slider.custom_minimum_size.x = 140
	speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	speed_slider.value_changed.connect(_on_speed_slider_value_changed)
	btn_execute.pressed.connect(_on_btn_execute_pressed)
	btn_stop.pressed.connect(_on_btn_stop_pressed)
	btn_hint.pressed.connect(_on_btn_hint_pressed)
	
	code_editor.text_changed.connect(_on_code_edit_text_changed)
	btn_tab1.pressed.connect(func(): _switch_tab(0))
	btn_tab2.pressed.connect(func(): _switch_tab(1))
	btn_tab3.pressed.connect(func(): _switch_tab(2))
	btn_exit.pressed.connect(_on_btn_exit_pressed)
	btn_step.pressed.connect(_on_btn_step_pressed)
	exit_dialog.confirmed.connect(_on_exit_confirmed)
	

	
	_highlight_active_tab()
	console_log.scroll_following = true
	code_editor.draw_tabs = true
	
	_load_active_map()
	_reset_to_entrance()
	_apply_dynamic_colors()
	

# Guarda el borrador actual en la memoria del disco para este nivel específico
func _save_current_level_codes_to_disk() -> void:
	if is_showing_answer:
		return
	
	# Actualizar la pestaña actual en memoria
	saved_codes[current_tab_index] = code_editor.text
	
	# Asegurar diccionario en el SaveManager
	if not SaveManager.current_save.has("player_codes") or typeof(SaveManager.current_save["player_codes"]) != TYPE_DICTIONARY:
		SaveManager.current_save["player_codes"] = {}
		
	# Sobrescribir las 3 pestañas de este nivel específico y guardar en disco
	SaveManager.current_save["player_codes"][level_key] = saved_codes.duplicate()
	SaveManager.save_game()
	print("[GUARDADO] Pestañas de ", level_key, " escritas en disco: ", saved_codes)
# Mantener la RAM (saved_codes) actualizada mientras el jugador teclea

func _on_code_edit_text_changed() -> void:
	if is_showing_answer:
		return
	saved_codes[current_tab_index] = code_editor.text
	_apply_dynamic_colors()
	
func _switch_tab(new_index: int) -> void:
	if current_tab_index == new_index or is_showing_answer:
		return

	# Guardar progreso en disco antes de cambiar de pestaña
	_save_current_level_codes_to_disk()
	clear_executing_line_highlight()

	current_tab_index = new_index
	code_editor.text = saved_codes[current_tab_index]
	_highlight_active_tab()
	print("[SISTEMA] Pestaña ", new_index + 1, " cargada para nivel: ", level_key)

	_apply_dynamic_colors()
	
func _highlight_active_tab() -> void:
	btn_tab1.modulate = Color(1, 1, 1) if current_tab_index != 0 else Color(0.5, 1, 0.5)
	btn_tab2.modulate = Color(1, 1, 1) if current_tab_index != 1 else Color(0.5, 1, 0.5)
	btn_tab3.modulate = Color(1, 1, 1) if current_tab_index != 2 else Color(0.5, 1, 0.5)

# Lógica del botón de salir
func _on_btn_exit_pressed() -> void:
	# Guardar en disco duro por si no cambió de pestaña antes de querer salir
	_save_current_level_codes_to_disk()
	exit_dialog.popup_centered()

func _on_exit_confirmed() -> void:
	# Regresar al menú principal o mapa
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _load_active_map() -> void:
	# 1. Limpiar mapa anterior si existe
	if current_map_node != null:
		current_map_node.queue_free()
		current_map_node = null
	
	# 2. Definir la ruta según el modo (Aleatorio o Historia)
	var map_path: String = ""
	if GlobalState.is_random_mode:
		map_path = "res://scenes/levels/level_random.tscn"
	else:
		map_path = "res://scenes/levels/level_0" + str(current_level_number) + ".tscn"
		
	if not ResourceLoader.exists(map_path):
		append_console("[ERROR] No se encontró el recurso: " + map_path)
		return
		
	# 3. Cargar e instanciar la subescena
	var map_scene = load(map_path)
	current_map_node = map_scene.instantiate()
	
	# 4. Insertar mapa en el contenedor y mandarlo al fondo
	map_container.add_child(current_map_node)
	map_container.move_child(current_map_node, 0)
	
	# 5. Generar laberinto antes de agregarlo a la pantalla solo aleatorios
	if GlobalState.is_random_mode and current_map_node.has_method("generate_seeded_maze"):
		current_map_node.generate_seeded_maze(GlobalState.current_seed)
		
	
	# 6. Vincular referencias de TileMap, Collectibles y Coordenadas
	tilemap_layer = current_map_node.get_node_or_null("TileMapLayer")
	collectibles_node = current_map_node.get_node_or_null("Collectibles")
	
	if tilemap_layer != null and tilemap_layer.tile_set != null:
		var used_rect: Rect2i = tilemap_layer.get_used_rect()
		var tile_size: Vector2 = Vector2(tilemap_layer.tile_set.tile_size)
		
		var top_left: Vector2 = tilemap_layer.to_global(Vector2(used_rect.position) * tile_size)
		var bottom_right: Vector2 = tilemap_layer.to_global(Vector2(used_rect.end) * tile_size)
		map_bounds = Rect2(top_left, bottom_right - top_left)
	
	if "start_cell" in current_map_node:
		START_CELL = current_map_node.start_cell
		START_DIR_INDEX = current_map_node.start_dir_index
		GOAL_CELL = current_map_node.goal_cell
	
	# Aplicar modo oscuro (ajusta los nombres de tus nodos de luz/oscuridad)
	var is_dark: bool = current_map_node.is_dark_level if ("is_dark_level" in current_map_node) else false

	if mouse_character != null and mouse_character.has_method("set_flashlight_enabled"):
		mouse_character.set_flashlight_enabled(is_dark)
		
	# Mostrar la contraseña objetivo en consola si aplica
	if "target_password" in current_map_node and not current_map_node.target_password.is_empty():
		append_console("[CONTRASEÑA] Recolecta en orden: " + "".join(PackedStringArray(current_map_node.target_password)))
		


func _on_speed_slider_value_changed(new_value: float) -> void:
	if mouse_character != null:
		mouse_character.set_speed_scale(new_value)

func append_console(message: String) -> void:
	if console_log == null:
		return
		
	console_line_count += 1
	
	# Purga el historial antiguo para evitar errores
	if console_line_count > MAX_CONSOLE_LINES:
		console_log.clear()
		console_line_count = 1
		console_log.append_text("[SISTEMA] Consola purgada automáticamente por límite de memoria.\n")
		
	console_log.append_text(message + "\n")

# (RQNF26, RQNF27) sensores
func is_front_free() -> bool:
	if mouse_character == null: return false
	return _is_cell_free(mouse_character.get_cell_in_direction(0))

func is_left_free() -> bool:
	if mouse_character == null: return false
	return _is_cell_free(mouse_character.get_cell_in_direction(-1))

func is_right_free() -> bool:
	if mouse_character == null: return false
	return _is_cell_free(mouse_character.get_cell_in_direction(1))

func _is_cell_free(cell_pos: Vector2i) -> bool:
	if _is_out_of_bounds(cell_pos):
		return false
	# RQNF26: Consulta source_id del TileMapLayer
	if tilemap_layer != null and tilemap_layer.get_cell_source_id(cell_pos) == -1:
		return false # Celda vacía o sin terreno
	return not _is_wall(cell_pos)

func is_on_goal() -> bool:
	if mouse_character == null: return false
	# Comprueba si la celda actual en la que está parado el ratón es la meta
	var current_cell = Vector2i(mouse_character.global_position / 32)
	return current_cell == GOAL_CELL

func _get_visible_letter_at(cell_pos: Vector2i) -> Node2D:
	if collectibles_node == null:
		return null
	for item in collectibles_node.get_children():
		if item is Node2D and item.visible:
			var is_cheese: bool = item.get_meta("is_cheese", false)
			var item_grid_pos: Vector2i = item.get_meta("grid_pos", Vector2i(-1, -1))
			if not is_cheese and item_grid_pos == cell_pos and item.has_meta("char_val"):
				return item
	return null

func is_on_letter() -> bool:
	if mouse_character == null:
		return false
	return _get_visible_letter_at(mouse_character.grid_pos) != null

func read_current_letter() -> String:
	if mouse_character == null:
		return ""
	var letter_node: Node2D = _get_visible_letter_at(mouse_character.grid_pos)
	if letter_node == null:
		return ""
	return str(letter_node.get_meta("char_val", ""))

func get_next_target_letter() -> String:
	if current_map_node == null or not ("target_password" in current_map_node):
		return ""
	var target: Array = current_map_node.target_password
	if password_collected.size() < target.size():
		return str(target[password_collected.size()])
	return ""

# (RQNF30, RQNF31, RQNF32) coleccionables
func _check_collectibles(cell_pos: Vector2i) -> void:
	if collectibles_node == null: return

	for item in collectibles_node.get_children():
		if item is Node2D and item.visible:
			var item_grid_pos = item.get_meta("grid_pos", Vector2i(-1, -1))
			if item_grid_pos == cell_pos and item.get_meta("is_cheese", false):
				item.visible = false
				run_cheeses += 1
				append_console("[QUESO] ¡Queso recolectado! Total: " + str(run_cheeses))

func _reset_collectibles() -> void:
	run_cheeses = 0
	password_collected.clear()
	if collectibles_node != null:
		for item in collectibles_node.get_children():
			if item is Node2D:
				item.visible = true # RQNF32: Reaparece todos los objetos

func _reset_to_entrance() -> void:
	if mouse_character != null:
		mouse_character.reset_to_start(START_CELL, START_DIR_INDEX)

	history_stack.clear()
	redo_stack.clear()
	collision_count = 0
	run_collisions = 0
	run_steps = 0
	run_cheeses = 0
	step_count = 0
	level_state = "READY"
	_reset_collectibles()


func execute_action(action_name: String):
	
	if not is_executing or mouse_character == null or level_state == "VICTORY" or level_state == "GAME_OVER":
		return

	var my_exec_id: int = current_execution_id

	# Congelar la ejecución en el frame si está pausado
	while is_paused and not step_requested:
		if not is_executing or current_execution_id != my_exec_id:
			return
		await get_tree().process_frame

	if not is_executing or current_execution_id != my_exec_id:
		return

	# Si estábamos pausados y pidieron un paso, consumimos la petición para volver a pausar en la siguiente acción
	if step_requested:
		step_requested = false

	# Guardar estado previo a esta acción para poder volver un paso atrás

	history_stack.append(_capture_execution_snapshot())
	redo_stack.clear()
	current_view_snap = {}
	
	var speed_scale: float = max(speed_slider.value, 0.1)

	match action_name:
		"avanzar":
			var target_cell = mouse_character.get_facing_cell()
			
			if _is_out_of_bounds(target_cell) or _is_wall(target_cell):
				collision_count += 1 
				append_console("[COLISIÓN] Impacto en celda " + str(target_cell) + ". Total choques: " + str(collision_count))
				
				if collision_count >= MAX_COLLISIONS:
					level_state = "GAME_OVER"
					append_console("[DERROTA] Demasiadas colisiones acumuladas.")
					return
				
				await get_tree().create_timer(0.2 / speed_scale).timeout
			else:
				step_count += 1 # paos
				append_console("[MOVIMIENTO] Avanzando a " + str(target_cell))
				await mouse_character.move_to_grid(target_cell, speed_scale)
				
				_check_collectibles(target_cell) 

		"escapar":

			var current_cell = Vector2i(mouse_character.global_position / 32)
			
			if current_cell == GOAL_CELL:
				append_console("[ACCIÓN] Escotilla de salida activada.")
				_check_win_condition(current_cell) # Llama función de victoria 
			else:
				collision_count += 1 # Penalización por intentar escapar donde no hay salida
				append_console("[ERROR] ¡Aquí no hay ninguna salida!")
				if collision_count >= MAX_COLLISIONS:
					level_state = "GAME_OVER"
		
		"recolectar":
			var current_cell: Vector2i = mouse_character.grid_pos
			var letter_node: Node2D = _get_visible_letter_at(current_cell)
			
			if letter_node != null:
				letter_node.visible = false
				var val: String = str(letter_node.get_meta("char_val", ""))
				password_collected.append(val)
				append_console("[CONTRASEÑA] Letra recolectada: " + val + " (Actual: " + "".join(PackedStringArray(password_collected)) + ")")
				await get_tree().create_timer(0.15 / speed_scale).timeout
			else:
				collision_count += 1
				append_console("[ERROR] ¡Aquí no hay ninguna letra para recolectar!")
				if collision_count >= MAX_COLLISIONS:
					level_state = "GAME_OVER"
					append_console("[DERROTA] Demasiadas colisiones acumuladas.")

		"girar_izquierda":
			step_count += 1
			append_console("[GIRO] Izquierda")
			await mouse_character.turn(-90.0, speed_scale)

		"girar_derecha":
			step_count += 1
			append_console("[GIRO] Derecha")
			await mouse_character.turn(90.0, speed_scale) 
		

func _is_out_of_bounds(cell_pos: Vector2i) -> bool:
	if tilemap_layer == null: return true
	return not tilemap_layer.get_used_rect().has_point(cell_pos)

func _is_wall(cell_pos: Vector2i) -> bool:
	if tilemap_layer == null: return true
	var tile_data: TileData = tilemap_layer.get_cell_tile_data(cell_pos)
	if tile_data == null: return true
	return tile_data.get_collision_polygons_count(0) > 0

func _on_btn_execute_pressed() -> void:
	# ESTADO 1: No está ejecutándose -> Iniciar el código
	if not is_executing:
		var user_code: String = code_editor.text.strip_edges()
		if user_code.is_empty():
			append_console("[ERROR] El editor está vacío.")
			return
			
		_save_current_level_codes_to_disk()
		append_console("[SISTEMA] Código guardado correctamente.")
		
		run_collisions = 0
		run_steps = 0
		run_cheeses = 0
		
		_reset_to_entrance()

		# Cambiar la apariencia del botón a estado de Pausa
		btn_execute.tooltip_text = "Pausar" 
		btn_execute.icon = load("res://assets/sprites/Pause.png")
		
		_compile_and_run(user_code)
		
	# ESTADO 2 y 3: Ya se está ejecutando -> Alternar Pausa/Reanudar
	else:
		is_paused = not is_paused
		if is_paused:
			append_console("[DEPURACIÓN] Ejecución pausada.")
			btn_execute.tooltip_text = "Reanudar"
			btn_execute.icon = load("res://assets/sprites/Start.png")
		else:
			append_console("[DEPURACIÓN] Ejecución reanudada.")
			btn_execute.tooltip_text = "Pausar"
			btn_execute.icon = load("res://assets/sprites/Pause.png")

@export var current_level_number: int = 3 # Nivel activo para filtrar instrucciones
func _compile_and_run(raw_code: String) -> void:
	current_execution_id += 1
	is_executing = true
	level_state = "RUNNING"
	code_editor.editable = false
	execution_start_time = Time.get_ticks_msec()
	clear_executing_line_highlight()
	
	append_console("[SISTEMA] Validando código...")
	
	var validation: CodeValidator.ValidationResult = CodeValidator.validate_code(raw_code, current_level_number, current_map_node.allowed_keywords)
	if not validation.is_valid:
		append_console("[ERROR SINTAXIS] Línea " + str(validation.line_number) + ": " + validation.error_message)
		highlight_error_line(validation.line_number)
		_reset_execution_state()
		return

	var script_source: String = "extends PlayerSandbox\n\n"
	var uses_main_structure: bool = raw_code.contains("func main():") or raw_code.contains("func inicio():")
	
	if not uses_main_structure:
		# Para Niveles 1-3: código suelto en run()
		script_source += "func run():\n"
		
	var lines: PackedStringArray = raw_code.split("\n")
	var user_functions: Array[String] = []
	
	# Pre-escaneo para registrar las funciones que invente el jugador
	for line in lines:
		var t = line.strip_edges()
		if t.begins_with("func "):
			var fn_name = t.replace("func ", "").split("(")[0].strip_edges()
			if fn_name != "main" and fn_name != "inicio" and fn_name != "run":
				user_functions.append(fn_name)

	# Inyección de código + indicador visual de línea activa
	for i in range(lines.size()):
		var line: String = lines[i]
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty() or trimmed.begins_with("#"):
			continue
		
		var indent_len: int = line.length() - line.lstrip(" \t").length()
		var leading_indent: String = line.left(indent_len).replace("    ", "\t")
		
		# Si no usa main, damos una tabulación extra para meterlo dentro del run() inyectado
		var final_indent: String = "\t" if not uses_main_structure else ""
		var full_indent: String = final_indent + leading_indent

		# No inyectar marcador antes de elif/else para no romper el bloque condicional,
		# ni justo después de una cabecera "func ...:"
		var can_mark_line: bool = not trimmed.begins_with("elif ") and not trimmed.begins_with("else:") and not trimmed.begins_with("func ")
		if can_mark_line:
			script_source += full_indent + "await level_ref.highlight_executing_line(" + str(i) + ")\n"
		
		# Detectar si la línea actual llama a una función creada por el usuario
		var is_user_func_call: bool = false
		for fn in user_functions:
			if trimmed.begins_with(fn + "("):
				is_user_func_call = true
				break
		
		# Inyección automática de await para comandos base Y para funciones del usuario
		if trimmed.begins_with("avanzar") or trimmed.begins_with("girar_") or trimmed.begins_with("escapar") or trimmed.begins_with("recolectar") or is_user_func_call:
			script_source += full_indent + "await " + trimmed + "\n"
		elif trimmed.begins_with("while ") or trimmed.begins_with("for "):
			script_source += full_indent + trimmed + "\n"
			script_source += full_indent + "\tawait Engine.get_main_loop().process_frame\n"
		else:
			script_source += full_indent + trimmed + "\n"

	var dynamic_script: GDScript = GDScript.new()
	dynamic_script.source_code = script_source
	var err: Error = dynamic_script.reload()

	if err != OK:
		append_console("[ERROR SINTAXIS] Código no válido o estructura de bloques incorrecta.")
		_reset_execution_state()
		return
	
	var sandbox_instance = dynamic_script.new(self, current_execution_id)
	
	sandbox_instance.pwd = password_collected
	
	# Ejecución inteligente basada en la estructura detectada
	if uses_main_structure:
		if sandbox_instance.has_method("main"):
			await sandbox_instance.main()
		elif sandbox_instance.has_method("inicio"):
			await sandbox_instance.inicio()
	else:
		if sandbox_instance.has_method("run"):
			await sandbox_instance.run()
			
	if is_executing and level_state == "RUNNING" and sandbox_instance.my_execution_id == current_execution_id:
		append_console("[FIN] Código completado sin alcanzar la meta.")
	_reset_execution_state()

func _reset_execution_state() -> void:
	current_execution_id += 1
	is_executing = false
	code_editor.editable = not is_showing_answer
	
	# Restaurar variables de depuración
	is_paused = false
	step_requested = false
	
	# Limpiar indicador de línea y devolver colores de sintaxis/bloques
	clear_executing_line_highlight()
	
	# Restaurar el botón principal a su estado original
	if btn_execute != null: 
		btn_execute.tooltip_text = "Ejecutar"
		btn_execute.icon = load("res://assets/sprites/Start.png")
		
func _on_btn_step_pressed() -> void:
	if not is_executing:
		return

	if not is_paused:
		_on_btn_execute_pressed()

	# Si el jugador había retrocedido, primero avanzamos en el historial ya recorrido
	if not redo_stack.is_empty():
		history_stack.append(current_view_snap)
		var next_snap: Dictionary = redo_stack.pop_back()
		current_view_snap = next_snap.duplicate(true)
		_apply_snapshot(next_snap)
		append_console("[DEPURACIÓN] Paso adelante -> Paso actual: " + str(step_count) + ".")
		return

	# Si estamos en el extremo actual del historial, ejecutamos el siguiente paso real
	step_requested = true

func _on_btn_stop_pressed() -> void:
	if is_executing:
		_set_editor_copy_blocked(false)
		_reset_execution_state()
		append_console("[AVISO] Ejecución detenida por el usuario.")
		
	if is_showing_answer:
		is_showing_answer = false
		code_editor.text = saved_codes[current_tab_index]
		code_editor.editable = true
		_apply_dynamic_colors()
		append_console("[SISTEMA] Vista de solución cerrada. Tu código ha sido restaurado.")
		
	_reset_to_entrance()

func _open_level_guide() -> void:
	if guide_popup == null or GlobalState.is_random_mode:
		return
	if not LEVEL_GUIDES.has(current_level_number):
		return
		
	var info: Dictionary = LEVEL_GUIDES[current_level_number]
	if guide_title_label != null:
		guide_title_label.text = info["title"]
	if guide_body_label != null:
		guide_body_label.text = info["body"]
		
	guide_popup.popup_centered()

func _on_btn_hint_pressed() -> void:
	_open_level_guide()

func _check_win_condition(mouse_grid_pos: Vector2i) -> void:
	if mouse_grid_pos == GOAL_CELL:
		
		# Si está en modo demostración (Answer), no cuenta como victoria
		if is_showing_answer:
			level_state = "DEMO_COMPLETED"
			_reset_execution_state()
			append_console("-------------------------------------------")
			append_console("[DEMO] Solución óptima completada (no cuenta como victoria).")
			append_console("[DEMO] Presiona Detener para volver a tu código y resolver el nivel.")
			append_console("-------------------------------------------")
			return
		
		# Verificar si el nivel requiere contraseña
		if current_map_node != null and "target_password" in current_map_node and not current_map_node.target_password.is_empty():
			if password_collected != current_map_node.target_password:
				append_console("[BLOQUEADO] Contraseña incorrecta o incompleta. Tienes: " + "".join(password_collected) + " | Objetivo: " + "".join(PackedStringArray(current_map_node.target_password)))
				return
				
		level_state = "VICTORY"
		
				# Modo Historia
		GlobalState.complete_history_level(current_level_number, run_cheeses, step_count, active_lines, collision_count, rank, code_editor.text)

		# Modo Aleatorio
		GlobalState.complete_random_level(GlobalState.current_seed, run_cheeses, step_count, collision_count, active_lines, rank, code_editor.text)
		
		_reset_execution_state()
		_save_current_level_codes_to_disk()

		append_console("-------------------------------------------")
		append_console("[¡VICTORIA!] ¡El ratón alcanzó la meta!")
		append_console("-------------------------------------------")
		
		# Contar líneas no vacías en el editor
		var active_lines: int = 0
		for line in code_editor.text.split("\n"):
			if line.strip_edges() != "": 
				active_lines += 1

		var rank: String = ""
		var max_c: int = current_map_node.max_cheeses if (current_map_node != null and "max_cheeses" in current_map_node) else 0

		if not GlobalState.is_random_mode:
			# --- MODO HISTORIA ---
			var ideal_l: int = current_map_node.ideal_lines if (current_map_node != null and "ideal_lines" in current_map_node) else 0
			var ideal_s: int = current_map_node.ideal_steps if (current_map_node != null and "ideal_steps" in current_map_node) else 0

			rank = GradingEngine.calculate_history_rank(
				run_cheeses,
				max_c,
				active_lines,
				ideal_l,
				step_count,
				ideal_s,
				collision_count
			)
			append_console("[VICTORIA] Rango obtenido: " + rank)
			GlobalState.complete_history_level(current_level_number, run_cheeses, step_count, active_lines, collision_count, rank)
			append_console("[SISTEMA] Progreso de historia guardado.")
		else:
			# --- MODO ALEATORIO ---
			if current_map_node == null or not ("max_cheeses" in current_map_node):
				max_c = GlobalState.current_cheese_count

			rank = GradingEngine.calculate_random_rank(
				run_cheeses,
				max_c,
				collision_count
			)
			
			append_console("[VICTORIA] Rango aleatorio obtenido: " + rank)
			
			# ¡Llamada directa al guardado de récords aleatorios!
			GlobalState.complete_random_level(GlobalState.current_seed, run_cheeses, step_count, collision_count, active_lines, rank)
			append_console("[SISTEMA] Récords de nivel aleatorio guardados en disco.")

		_show_results_popup(rank, active_lines, run_cheeses, max_c)

func _apply_dynamic_colors() -> void:
	var lines = code_editor.text.split("\n")
	
	# paleta de colores 
	var color_comando = Color(0.2, 0.6, 1.0, 0.25)  
	var color_control = Color(0.9, 0.4, 0.1, 0.30)  
	var color_func = Color(0.6, 0.2, 0.8, 0.30)   
	var color_vacio = Color(0, 0, 0, 0)           
	var color_var = Color(0.261, 0.58, 0.341, 0.729)
	var block_stack: Array[Dictionary] = []
	
	for i in range(lines.size()):
		var raw_line = lines[i]
		var trimmed = raw_line.strip_edges()
		
		# Contar tabulaciones exactas
		var current_indent = 0
		for c in raw_line:
			if c == "\t": current_indent += 1
			else: break
			
		# Limpiar bloques cerrados si el jugador retrocedió la tabulación
		while block_stack.size() > 0 and current_indent <= block_stack.back()["indent"]:
			block_stack.pop_back()
			
		var base_color = color_vacio
		var is_structure = false
		
		#  Identificar el tipo de instrucción principal de la línea
		if trimmed.begins_with("func "):
			base_color = color_func
			is_structure = true
		elif trimmed.begins_with("if") or trimmed.begins_with("elif") or trimmed.begins_with("else") or trimmed.begins_with("while") or trimmed.begins_with("for"):
			base_color = color_control
			is_structure = true
		elif trimmed.begins_with("avanzar") or trimmed.begins_with("girar") or trimmed.begins_with("escapar") or trimmed.begins_with("recolectar") or trimmed.begins_with("break") or trimmed.begins_with("pass"):
			base_color = color_comando
		elif trimmed.begins_with("var"):
			base_color = color_var

		code_editor.set_line_background_color(i, base_color)
		
		# Guardar en memoria si abrimos un bloque de control nuevo
		if is_structure and trimmed.ends_with(":"):
			block_stack.push_back({"indent": current_indent, "color": base_color})

func _on_btn_free_view_toggled(toggled_on: bool) -> void:
	is_free_view_enabled = toggled_on
	is_dragging_map = false
	
	if is_free_view_enabled:
		if mouse_camera != null:
			free_camera.global_position = mouse_camera.get_screen_center_position()
			free_camera.zoom = mouse_camera.zoom
			
		free_camera.enabled = true
		free_camera.make_current()
		btn_free_view.icon = icon_free_view_on
		btn_free_view.tooltip_text = "Volver a la cámara del ratón"
		append_console(" [Cámara] Cámara libre activada ")
		
		viewport_container.mouse_default_cursor_shape = Control.CURSOR_DRAG
	else:
		free_camera.enabled = false
		if mouse_camera != null:
			mouse_camera.make_current()
			
		btn_free_view.icon = icon_free_view_off
		btn_free_view.tooltip_text = "Activar vista libre"
		append_console(" [Cámara] Cámara de ratón activada ")
		viewport_container.mouse_default_cursor_shape = Control.CURSOR_ARROW
		
func _on_viewport_gui_input(event: InputEvent) -> void:
	if not is_free_view_enabled or free_camera == null:
		return
		
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_dragging_map = event.pressed
			
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			var new_zoom: float = clamp(free_camera.zoom.x + ZOOM_STEP, MIN_ZOOM, MAX_ZOOM)
			free_camera.zoom = Vector2(new_zoom, new_zoom)
			
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var new_zoom: float = clamp(free_camera.zoom.x - ZOOM_STEP, MIN_ZOOM, MAX_ZOOM)
			free_camera.zoom = Vector2(new_zoom, new_zoom)
			
	elif event is InputEventMouseMotion and is_dragging_map:
		free_camera.global_position -= event.relative / free_camera.zoom
		
		# Evitar que el centro de la cámara salga de los límites del TileMapLayer
		if map_bounds.size != Vector2.ZERO:
			free_camera.global_position = free_camera.global_position.clamp(map_bounds.position, map_bounds.end)

func _load_or_init_level_codes() -> void:
	if not SaveManager.current_save.has("player_codes") or typeof(SaveManager.current_save["player_codes"]) != TYPE_DICTIONARY:
		SaveManager.current_save["player_codes"] = {}

	var all_codes: Dictionary = SaveManager.current_save["player_codes"]

	if all_codes.has(level_key) and typeof(all_codes[level_key]) == TYPE_ARRAY:
		saved_codes = all_codes[level_key].duplicate()
		while saved_codes.size() < 3:
			saved_codes.append("")
		if not GlobalState.is_random_mode and String(saved_codes[0]).strip_edges().is_empty() and LEVEL_STARTER_CODES.has(current_level_number):
			saved_codes[0] = LEVEL_STARTER_CODES[current_level_number]
			print("[CODIGOS] key: ", level_key, " | lvl: ", current_level_number, " | random: ", GlobalState.is_random_mode, " | existe_en_save: ", all_codes.has(level_key), " | datos: ", saved_codes)
	else:
		var starter_code: String = ""
		if not GlobalState.is_random_mode and LEVEL_STARTER_CODES.has(current_level_number):
			starter_code = LEVEL_STARTER_CODES[current_level_number]
		saved_codes = [starter_code, "", ""]
		all_codes[level_key] = saved_codes.duplicate()

	current_tab_index = 0
	code_editor.text = saved_codes[current_tab_index]

func _show_results_popup(rank: String, active_lines: int, cheeses_collected: int, max_cheeses: int) -> void:
	if results_popup == null:
		return

	if result_title_label != null:
		result_title_label.text = "Nivel Aleatorio Completado" if GlobalState.is_random_mode else ("Nivel " + str(current_level_number) + " Completado")

	if result_rank_label != null:
		result_rank_label.text = "Rango: " + rank

	if result_stats_label != null:
		var stats_bbcode: String = ""
		stats_bbcode += "[b]Pasos:[/b] " + str(step_count) + "\n"
		stats_bbcode += "[b]Quesos:[/b] " + str(cheeses_collected) + "/" + str(max_cheeses) + "\n"
		stats_bbcode += "[b]Colisiones:[/b] " + str(collision_count) + "\n"
		stats_bbcode += "[b]Líneas de código:[/b] " + str(active_lines)
		result_stats_label.text = stats_bbcode

	if btn_next_level != null:
		btn_next_level.text = "Volver al Mapa" if GlobalState.is_random_mode else "Siguiente Nivel"

	results_popup.popup_centered()

func _on_btn_retry_level_pressed() -> void:
	if results_popup != null:
		results_popup.hide()
	_reset_execution_state()
	_reset_to_entrance()

func _on_btn_next_level_pressed() -> void:
	if results_popup != null:
		results_popup.hide()
	_save_current_level_codes_to_disk()

	if GlobalState.is_random_mode:
		get_tree().change_scene_to_file("res://scenes/level_map.tscn")
		return

	var next_level: int = current_level_number + 1
	if ResourceLoader.exists("res://scenes/levels/level_0" + str(next_level) + ".tscn"):
		GlobalState.current_selected_level = next_level
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file("res://scenes/level_map.tscn")
		
var execution_gutter_idx: int = -1

func _setup_execution_line_indicator() -> void:
	if code_editor == null:
		return

	if execution_gutter_idx == -1:
		execution_gutter_idx = code_editor.get_gutter_count()
		code_editor.add_gutter(execution_gutter_idx)

	code_editor.set_gutter_type(execution_gutter_idx, TextEdit.GUTTER_TYPE_STRING)
	code_editor.set_gutter_width(execution_gutter_idx, 24)
	code_editor.set_gutter_draw(execution_gutter_idx, true)

func highlight_executing_line(line_idx: int) -> void:
	if code_editor == null or not is_executing or level_state != "RUNNING":
		return

	clear_executing_line_highlight()

	if line_idx < 0 or line_idx >= code_editor.get_line_count():
		return

	active_executing_line = line_idx

	# Indicador en el margen izquierdo ("▶")
	code_editor.set_line_gutter_text(line_idx, execution_gutter_idx, "▶")
	code_editor.set_line_gutter_item_color(line_idx, execution_gutter_idx, Color(1.0, 0.85, 0.25))

	# Veladura suave temporal sobre la línea (se quita al pasar a la siguiente o terminar)
	code_editor.set_line_background_color(line_idx, Color(1.0, 0.9, 0.3, 0.14))

	code_editor.set_caret_line(line_idx, false)
	code_editor.center_viewport_to_caret()

func clear_executing_line_highlight() -> void:
	if code_editor == null:
		active_executing_line = -1
		return

	if active_executing_line >= 0 and active_executing_line < code_editor.get_line_count():
		code_editor.set_line_gutter_text(active_executing_line, execution_gutter_idx, "")

	active_executing_line = -1
	_apply_dynamic_colors()

func highlight_error_line(line_num_1_based: int) -> void:
	if code_editor == null:
		return
	clear_executing_line_highlight()

	var line_idx: int = line_num_1_based - 1
	if line_idx < 0 or line_idx >= code_editor.get_line_count():
		return

	active_executing_line = line_idx
	code_editor.set_line_gutter_text(line_idx, execution_gutter_idx, "!")
	code_editor.set_line_gutter_item_color(line_idx, execution_gutter_idx, Color(1.0, 0.35, 0.35))
	code_editor.set_line_background_color(line_idx, Color(1.0, 0.25, 0.25, 0.2))
	code_editor.set_caret_line(line_idx, false)
	code_editor.center_viewport_to_caret()

func _inject_line_markers(source_code: String) -> String:
	var lines: PackedStringArray = source_code.split("\n")
	var output_lines: PackedStringArray = []

	for i in range(lines.size()):
		var raw_line: String = lines[i]
		var trimmed: String = raw_line.strip_edges()

		# Conserva líneas vacías, comentarios y cláusulas intermedias (else / elif) pegadas a su bloque
		if trimmed.is_empty() or trimmed.begins_with("#") or trimmed.begins_with("else:") or trimmed.begins_with("elif "):
			output_lines.append(raw_line)
			continue

		# Extraer tabulaciones iniciales
		var indent_str: String = ""
		for ch in raw_line:
			if ch == "\t":
				indent_str += "\t"
			else:
				break

		# Evita meter un marcador justo después de "var " o "func " si no conviene,
		# o márcala antes de la sentencia manteniendo la misma indentación
		if not trimmed.begins_with("func "):
			output_lines.append(indent_str + "await _level.highlight_executing_line(" + str(i) + ")")

		output_lines.append(raw_line)

	return "\n".join(output_lines)
	
func _capture_execution_snapshot() -> Dictionary:
	var collectible_states: Array[Dictionary] = []
	if collectibles_node != null:
		for item in collectibles_node.get_children():
			if item is Node2D:
				collectible_states.append({
					"node": item,
					"visible": item.visible
				})

	return {
		"grid_pos": mouse_character.grid_pos if mouse_character != null else START_CELL,
		"dir_index": mouse_character.current_dir_index if mouse_character != null else START_DIR_INDEX,
		"step_count": step_count,
		"collision_count": collision_count,
		"run_cheeses": run_cheeses,
		"password_collected": password_collected.duplicate(),
		"collectibles": collectible_states,
		"line_idx": active_executing_line,
		"level_state": "RUNNING"
	}



func _on_btn_step_back_pressed() -> void:
	if not is_executing or history_stack.is_empty():
		append_console("[DEPURACIÓN] No hay pasos anteriores para retroceder.")
		return

	if not is_paused:
		is_paused = true
		if btn_execute != null:
			btn_execute.tooltip_text = "Reanudar"
			btn_execute.icon = load("res://assets/sprites/Start.png")

	# Guardar el estado que se está viendo ahora mismo para poder rehacerlo con Paso adelante
	if current_view_snap.is_empty():
		current_view_snap = _capture_execution_snapshot()
	redo_stack.append(current_view_snap)

	# Sacar y aplicar exactamente el paso inmediato anterior
	var target_snap: Dictionary = history_stack.pop_back()
	current_view_snap = target_snap.duplicate(true)
	_apply_snapshot(target_snap)

	append_console("[DEPURACIÓN] Paso atrás -> Paso actual: " + str(step_count) + ".")

func _apply_snapshot(snap: Dictionary) -> void:
	if mouse_character != null:
		mouse_character.kill_active_tween()
		mouse_character.grid_pos = snap["grid_pos"]
		mouse_character.current_dir_index = snap["dir_index"]
		mouse_character.update_world_position_instant()

	step_count = snap["step_count"]
	collision_count = snap["collision_count"]
	run_cheeses = snap["run_cheeses"]
	password_collected.assign(snap["password_collected"])
	level_state = snap["level_state"]

	for entry in snap["collectibles"]:
		var item: Node2D = entry["node"]
		if is_instance_valid(item):
			item.visible = entry["visible"]

	var line_idx: int = snap["line_idx"]
	if line_idx >= 0:
		highlight_executing_line(line_idx)
	else:
		clear_executing_line_highlight()





func _make_initial_snapshot() -> Dictionary:
	var collectible_states: Array[Dictionary] = []
	if collectibles_node != null:
		for item in collectibles_node.get_children():
			if item is Node2D:
				collectible_states.append({
					"node": item,
					"visible": item.visible
				})

	return {
		"grid_pos": START_CELL,
		"dir_index": START_DIR_INDEX,
		"step_count": 0,
		"collision_count": 0,
		"run_cheeses": 0,
		"password_collected": [],
		"collectibles": collectible_states,
		"line_idx": -1,
		"level_state": "RUNNING"
	}

func _on_btn_answer_pressed() -> void:
	if is_executing or is_showing_answer:
		return
	if not LEVEL_OPTIMAL_CODES.has(current_level_number) or LEVEL_OPTIMAL_CODES[current_level_number].strip_edges().is_empty():
		append_console("[AVISO] No hay una solución óptima disponible para este nivel.")
		return
		
	answer_dialog.dialog_text = "¿Mostrar el código óptimo? El editor quedará bloqueado hasta que presiones Detener."
	answer_dialog.popup_centered()

func _on_answer_confirmed() -> void:
	# Guardar primero el código actual del jugador para no perderlo
	_save_current_level_codes_to_disk()
	_set_editor_copy_blocked(true)
	is_showing_answer = true
	code_editor.text = LEVEL_OPTIMAL_CODES[current_level_number]
	code_editor.editable = false
	_apply_dynamic_colors()
	append_console("[SOLUCIÓN] Código óptimo cargado. Puedes ejecutarlo; presiona Detener para volver a tu código.")

func _on_btn_clear_pressed() -> void:
	if is_executing or is_showing_answer:
		return
	if code_editor.text.strip_edges().is_empty():
		return
		
	clear_dialog.dialog_text = "¿Seguro que quieres borrar todo el código de esta pestaña?"
	clear_dialog.popup_centered()

func _on_clear_confirmed() -> void:
	clear_executing_line_highlight()
	code_editor.text = ""
	saved_codes[current_tab_index] = ""
	_save_current_level_codes_to_disk()
	_apply_dynamic_colors()
	append_console("[SISTEMA] Editor limpiado.")

func _set_editor_copy_blocked(blocked: bool) -> void:
	if code_editor == null:
		return
	if blocked:
		code_editor.deselect()
	code_editor.selecting_enabled = not blocked
	code_editor.context_menu_enabled = not blocked
	code_editor.shortcut_keys_enabled = not blocked

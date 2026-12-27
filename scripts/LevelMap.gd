# res://scenes/LevelMap.gd
extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const PLAYABLE_LEVEL_SCENE: String = "res://scenes/playable_level.tscn"

# --- Referencias a nodos de interfaz (UI) ---
@onready var label_title: Label = $InfoPanel/HBoxContainer/VBox/LabelTitle
@onready var label_desc: Label = $InfoPanel/HBoxContainer/VBox/LabelDesc
@onready var label_stats: Label = $InfoPanel/HBoxContainer/VBox/LabelStats
@onready var btn_start_level: Button = $BtnStartLevel
@onready var btn_back: Button = $VBoxContainer/TopBar/BtnBack
@onready var mouse_avatar: Node2D = $Path2D/PathFollow2D/MouseAvatar
@onready var path_follow: PathFollow2D = $Path2D/PathFollow2D

# --- Referencias al mapa y paradas de nivel ---
@onready var level_nodes: Array[Node] = $LevelNodes.get_children()
@onready var path_2d: Path2D = $Path2D
@onready var rail_line: Line2D = $Line2D

var current_target_level: int = 0
var is_moving: bool = false

# --- Configuración visual de focos y halos por nivel (en orden del 1 al 5) ---
@export var bulb_on_list: Array[Texture2D] = [] # Textura encendida de cada foco
@export var glow_nodes: Array[CanvasItem] = [] # Nodos de resplandor exterior por foco
@export var ratio_threshold: float = 0.03 # Margen de tolerancia sobre progress_ratio

var _bulb_off_textures: Dictionary = {} # Guarda la textura apagada original de cada botón
var _active_bulb_level: int = -1 # Nivel cuyo foco está actualmente activo (-1 = ninguno)
var _flicker_tween: Tween = null # Tween activo de parpadeo/estabilización

# Metadatos y posición en el riel (ratio) de cada nivel
var levels_info: Dictionary = {
	1: {
		"title": "Nivel 1: Pasillo Inicial",
		"desc": "Aprende los comandos básicos de movimiento y secuencia.",
		"best_steps": 12,
		"cheeses": "1/1",
		"ratio": 0.14
	},
	2: {
		"title": "Nivel 2: Sensores",
		"desc": "Usa sensores, toma decisiones y utiliza los bucles while para llegar a la salida",
		"best_steps": 24,
		"cheeses": "3/3",
		"ratio": 0.33
	},
	3: {
		"title": "Nivel 3: Sensores a oscuras",
		"desc": "Domina los bucles 'while' y automatiza el ratón a oscuras con visión radial limitada para encontrar la salida",
		"best_steps": 45,
		"cheeses": "2/2",
		"ratio": 0.48
	},
	4: {
		"title": "Nivel 4: Resuelve la contraseña",
		"desc": "Aprende a utilizar variables para guardar estados y consigue los caracteres en el orden MOUSE para desbloquear la salida",
		"best_steps": "---",
		"cheeses": "0/0",
		"ratio": 0.76
	},
	5: {
		"title": "Nivel 5: Contraseña aleatoria",
		"desc": "Navega a oscuras usando visión radial y consigue los caracteres de la contraseña TEC en orden mientras cambian de lugar en cada ejecución.",
		"best_steps": "---",
		"cheeses": "0/3",
		"ratio": 0.99
	}
}


func _ready() -> void:
	btn_start_level.pressed.connect(_on_btn_start_level_pressed)
	btn_back.pressed.connect(_on_btn_back_pressed)
	var _unlocked_max = SaveManager.current_save["history_levels_unlocked"]

	# Conectar señales de selección y vista previa en cada nodo de nivel
	for idx in range(level_nodes.size()):
		var level_num: int = idx + 1
		var node = level_nodes[idx]

		if node is TextureButton:
			node.pressed.connect(func(): _select_level(level_num))
			node.mouse_entered.connect(func(): _preview_info(level_num))
		elif node is Area2D:
			node.input_event.connect(func(_v, event, _i):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_select_level(level_num)
			)
			node.mouse_entered.connect(func(): _preview_info(level_num))

	# Estado inicial neutral al abrir el mapa
	current_target_level = 0
	if path_follow != null:
		path_follow.progress_ratio = 0.0

	label_title.text = "Punto de Partida"
	label_desc.text = "Selecciona un nivel en el mapa para enviar al ratón."
	label_stats.text = ""
	btn_start_level.disabled = true

	# Preparar focos apagados, ocultar halos y sincronizar estado inicial según ratio
	_setup_bulbs()
	_update_bulbs_by_ratio()


func _process(_delta: float) -> void:
	if path_follow == null:
		return
	# Revisa continuamente si el ratón entra o sale del umbral de ratio de algún nivel
	_update_bulbs_by_ratio()


# Actualiza el panel lateral con la información y récords guardados del nivel
func _update_info_panel(level_num: int) -> void:
	if not levels_info.has(level_num):
		return

	var data = levels_info[level_num]
	label_title.text = data["title"]
	label_desc.text = data["desc"]

	var best_scores = SaveManager.current_save["player_stats"]["best_scores"]
	var lvl_key = str(level_num)
	var total_quesos_str = data["cheeses"].split("/")[1] if "/" in data["cheeses"] else "?"

	if best_scores.has(lvl_key):
		var stats = best_scores[lvl_key]
		label_stats.text = (
			"Rango: " + str(stats.get("rank", "-"))
			+ "\nPasos: " + str(stats.get("steps", 0))
			+ "\nQuesos: " + str(stats.get("cheeses", 0)) + "/" + total_quesos_str
		)
	else:
		label_stats.text = "Rango: --\nPasos: --\nQuesos: 0/" + total_quesos_str


# Muestra la información del nivel al pasar el cursor si no hay un desplazamiento activo
func _preview_info(level_num: int) -> void:
	if not is_moving:
		_update_info_panel(level_num)


# Mueve el PathFollow2D de forma suave hasta el ratio del nivel seleccionado
func _select_level(level_num: int) -> void:
	if is_moving or current_target_level == level_num:
		return

	current_target_level = level_num
	_update_info_panel(level_num)

	var target_ratio: float = levels_info[level_num]["ratio"]
	is_moving = true
	btn_start_level.disabled = true

	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var travel_time = abs(path_follow.progress_ratio - target_ratio) * 2.5
	tween.tween_property(path_follow, "progress_ratio", target_ratio, travel_time)

	await tween.finished
	_update_bulbs_by_ratio()
	is_moving = false
	btn_start_level.disabled = false


# Posiciona al ratón en un nivel sin animación de tween
func _move_mouse_to_level_instant(level_num: int) -> void:
	current_target_level = level_num
	if levels_info.has(level_num) and path_follow != null:
		path_follow.progress_ratio = levels_info[level_num]["ratio"]
	_update_bulbs_by_ratio()


func _on_btn_start_level_pressed() -> void:
	GlobalState.is_random_mode = false
	if is_moving:
		return
	GlobalState.current_selected_level = current_target_level
	get_tree().change_scene_to_file(PLAYABLE_LEVEL_SCENE)


func _on_btn_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# Registra la textura apagada inicial de cada TextureButton y oculta su halo
func _setup_bulbs() -> void:
	for idx in range(level_nodes.size()):
		var level_num: int = idx + 1
		var node = level_nodes[idx]
		if node is TextureButton:
			_bulb_off_textures[level_num] = node.texture_normal

		if idx < glow_nodes.size() and glow_nodes[idx] != null:
			glow_nodes[idx].modulate.a = 0.0
			glow_nodes[idx].scale = Vector2.ONE


# Comprueba si progress_ratio coincide con algún nivel dentro de ratio_threshold
func _update_bulbs_by_ratio() -> void:
	if path_follow == null:
		return

	var current_ratio: float = path_follow.progress_ratio
	var matched_level: int = -1
	var closest_diff: float = ratio_threshold

	for lvl_num in levels_info.keys():
		var target_ratio: float = float(levels_info[lvl_num].get("ratio", -1.0))
		if target_ratio < 0.0:
			continue
		var diff: float = abs(current_ratio - target_ratio)
		if diff <= closest_diff:
			closest_diff = diff
			matched_level = lvl_num

	if matched_level != _active_bulb_level:
		_active_bulb_level = matched_level
		_trigger_bulb_state(_active_bulb_level)


# Apaga focos inactivos y ejecuta el parpadeo + halo exterior en el foco activo
func _trigger_bulb_state(active_level: int) -> void:
	if _flicker_tween != null and _flicker_tween.is_valid():
		_flicker_tween.kill()

	# Restaurar textura apagada y ocultar halo en los niveles no activos
	for idx in range(level_nodes.size()):
		var level_num: int = idx + 1
		var node = level_nodes[idx]
		if node is TextureButton and level_num != active_level:
			if _bulb_off_textures.has(level_num) and _bulb_off_textures[level_num] != null:
				node.texture_normal = _bulb_off_textures[level_num]

		if idx < glow_nodes.size() and glow_nodes[idx] != null and level_num != active_level:
			var hide_t := create_tween().set_parallel(true)
			hide_t.tween_property(glow_nodes[idx], "modulate:a", 0.0, 0.15)
			hide_t.tween_property(glow_nodes[idx], "scale", Vector2(0.85, 0.85), 0.15)

	if active_level <= 0 or active_level > level_nodes.size():
		return

	var target_btn := level_nodes[active_level - 1] as TextureButton
	if target_btn == null:
		return

	var off_tex: Texture2D = _bulb_off_textures.get(active_level)
	var on_tex: Texture2D = bulb_on_list[active_level - 1] if (active_level - 1) < bulb_on_list.size() else null
	var active_glow: CanvasItem = glow_nodes[active_level - 1] if (active_level - 1) < glow_nodes.size() else null

	if on_tex == null:
		return

	# Secuencia breve de parpadeo antes de estabilizarse encendido
	_flicker_tween = create_tween()
	var steps: Array[bool] = [true, false, true, false, true]
	for state_on in steps:
		_flicker_tween.tween_callback(func():
			target_btn.texture_normal = on_tex if state_on else (off_tex if off_tex != null else on_tex)
			if active_glow != null:
				active_glow.modulate.a = 0.85 if state_on else 0.15
				active_glow.scale = Vector2(1.12, 1.12) if state_on else Vector2(0.95, 0.95)
		)
		_flicker_tween.tween_interval(0.055)

	# Estado estable encendido con resplandor exterior cálido
	_flicker_tween.tween_callback(func():
		target_btn.texture_normal = on_tex
	)
	if active_glow != null:
		_flicker_tween.parallel().tween_property(active_glow, "modulate", Color(1.0, 0.88, 0.45, 0.75), 0.18)
		_flicker_tween.parallel().tween_property(active_glow, "scale", Vector2(1.22, 1.22), 0.18)

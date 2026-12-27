# res://scenes/levels/RandomMazeGenerator.gd
extends "res://scenes/levels/LevelMapData.gd"

@onready var tilemap: TileMapLayer = $TileMapLayer
@onready var dark_modulate: CanvasModulate = get_node_or_null("CanvasModulate")

# Dimensiones impares
@export var width: int = 15
@export var height: int = 15
@export var wall_source_id: int = 1
@export var floor_source_id: int = 2

@export var entrance_source_id: int = 3 # ID de tile de entrada
@export var goal_source_id: int = 4 # ID de tile de salida
@export var cheese_scene: PackedScene
@export var letter_scene: PackedScene

# Coordenadas en tu TileSet
@export var wall_atlas_coord: Vector2i = Vector2i(0, 0) # Celda de pared
@export var floor_atlas_coord: Vector2i = Vector2i(0, 0)

const ALPHABET: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

var rng := RandomNumberGenerator.new()
var floor_cells: Array[Vector2i] = [] # Celdas válidas para quesos y letras

func generate_seeded_maze(seed_value: int) -> void:
	rng.seed = seed_value
	
	if not GlobalState.current_allowed_keywords.is_empty():
		allowed_keywords = GlobalState.current_allowed_keywords.duplicate()
		
	if GlobalState.current_has_password:
		for kw in ["casilla_letra", "leer_letra", "siguiente_letra", "recolectar"]:
			if not allowed_keywords.has(kw):
				allowed_keywords.append(kw)
	
	# Leer configuración desde GlobalState
	width = GlobalState.current_maze_width
	height = GlobalState.current_maze_height
	is_dark_level = GlobalState.current_is_dark_mode
	target_password.clear()
	floor_cells.clear()
	
	if dark_modulate != null:
		dark_modulate.visible = is_dark_level
	
	_fill_with_walls()
	
	start_cell = Vector2i(1, 1)
	_carve_path(start_cell.x, start_cell.y)
	
	# Dibujar Entrada y Salida
	goal_cell = Vector2i(width - 2, height - 2)
	tilemap.set_cell(start_cell, entrance_source_id, Vector2i(0, 0))
	tilemap.set_cell(goal_cell, goal_source_id, Vector2i(0, 0))
	
	_spawn_collectibles()

func _fill_with_walls() -> void:
	for x in range(width):
		for y in range(height):
			tilemap.set_cell(Vector2i(x, y), wall_source_id, wall_atlas_coord)

func _carve_path(cx: int, cy: int) -> void:
	# Convertimos la celda actual en suelo
	tilemap.set_cell(Vector2i(cx, cy), floor_source_id, floor_atlas_coord)
	if not floor_cells.has(Vector2i(cx, cy)):
		floor_cells.append(Vector2i(cx, cy))
		
	# Posibles direcciones: Norte, Sur, Este, Oeste
	var directions = [Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0)]
	_shuffle_array_with_rng(directions)
	
	for dir in directions:
		var nx = cx + dir.x
		var ny = cy + dir.y
		var wall_pos = Vector2i(cx + dir.x / 2, cy + dir.y / 2)
		
		# Verificar límites del mapa
		if nx > 0 and nx < width - 1 and ny > 0 and ny < height - 1:
			# Si la celda vecina es una pared, excavamos hacia ella
			if tilemap.get_cell_source_id(Vector2i(nx, ny)) == wall_source_id:
				tilemap.set_cell(wall_pos, floor_source_id, floor_atlas_coord)
				if not floor_cells.has(wall_pos):
					floor_cells.append(wall_pos)
					
				_carve_path(nx, ny)

func _spawn_collectibles() -> void:
	var collectibles = get_node_or_null("Collectibles")
	if collectibles == null:
		collectibles = Node2D.new()
		collectibles.name = "Collectibles"
		add_child(collectibles)
	else:
		for child in collectibles.get_children():
			collectibles.remove_child(child)
			child.queue_free()
	
	# Alinear contenedor con el TileMapLayer
	collectibles.position = tilemap.position
	collectibles.scale = tilemap.scale
	
	floor_cells.erase(start_cell)
	floor_cells.erase(goal_cell)
	_shuffle_array_with_rng(floor_cells)
	
	var cell_index: int = 0
	
	# 1. Instanciar Quesos
	if GlobalState.current_cheese_count > 0 and cheese_scene != null:
		max_cheeses = min(GlobalState.current_cheese_count, floor_cells.size())
		for i in range(max_cheeses):
			var cheese: Collectible = cheese_scene.instantiate()
			var map_pos: Vector2i = floor_cells[cell_index]
			cell_index += 1
			
			cheese.is_cheese = true
			cheese.grid_pos = map_pos
			collectibles.add_child(cheese)
	else:
		max_cheeses = 0
		
	# 2. Instanciar Contraseña (5 letras aleatorias A-Z usando la misma escena)
	if GlobalState.current_has_password and cheese_scene != null:
		var letters_to_spawn: int = min(5, floor_cells.size() - cell_index)
		for i in range(letters_to_spawn):
			var random_char: String = ALPHABET[rng.randi() % ALPHABET.length()]
			target_password.append(random_char)
			
			var letter_node: Collectible = cheese_scene.instantiate()
			var map_pos: Vector2i = floor_cells[cell_index]
			cell_index += 1
			
			letter_node.is_cheese = false
			letter_node.char_val = random_char
			letter_node.grid_pos = map_pos
			collectibles.add_child(letter_node)
			
	print("--- RESUMEN COLLECTIBLES (total: ", collectibles.get_child_count(), ") ---")
	for c in collectibles.get_children():
		print("Nodo: ", c.name, " | is_cheese: ", c.is_cheese, " | char: '", c.char_val, "' | grid_pos: ", c.grid_pos)

# Mezcla de Fisher-Yates personalizada
func _shuffle_array_with_rng(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j = rng.randi() % (i + 1)
		var temp = arr[i]
		arr[i] = arr[j]
		arr[j] = temp

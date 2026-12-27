# res://scripts/MouseCharacter.gd
class_name MouseCharacter
extends Node2D

const TILE_SIZE: int = 32

var grid_pos: Vector2i = Vector2i(1, 1)
var current_dir_index: int = 1 # 0: Norte, 1: Este, 2: Sur, 3: Oeste
var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

# Variables de configuración del zoom
@onready var camera: Camera2D = $Camera2D
var zoom_min: float = 0.8
var zoom_max: float = 3.0
var zoom_step: float = 0.25
var current_target_zoom: float = 2.5

var active_tween: Tween = null

func _ready() -> void:
	camera.zoom = Vector2(current_target_zoom, current_target_zoom)
	update_world_position_instant()

func kill_active_tween() -> void:
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()
		active_tween = null

func set_speed_scale(speed_scale: float) -> void:
	var valid_speed: float = max(speed_scale, 0.1)
	if anim_sprite != null:
		anim_sprite.speed_scale = valid_speed
	if active_tween != null and active_tween.is_valid() and active_tween.is_running():
		active_tween.set_speed_scale(valid_speed)

func _apply_sprite_direction(dir_vec: Vector2i, moving: bool) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return

	# Eje horizontal (Este / Oeste)
	if abs(dir_vec.x) > abs(dir_vec.y):
		var anim_name: String = "east_west_animation" if moving else ("idle_x" if anim_sprite.sprite_frames.has_animation("idle_x") else "east_west_animation")
		if anim_sprite.animation != anim_name or not anim_sprite.is_playing():
			anim_sprite.play(anim_name)
		if not moving and not anim_sprite.sprite_frames.has_animation("idle_x"):
			anim_sprite.pause()
			anim_sprite.frame = 0

		anim_sprite.flip_h = dir_vec.x < 0
		anim_sprite.flip_v = false
		anim_sprite.rotation_degrees = 0.0

	# Eje vertical (Norte / Sur)
	else:
		var anim_name: String = "north_south_animation" if moving else ("idle_y" if anim_sprite.sprite_frames.has_animation("idle_y") else "north_south_animation")
		if anim_sprite.animation != anim_name or not anim_sprite.is_playing():
			anim_sprite.play(anim_name)
		if not moving and not anim_sprite.sprite_frames.has_animation("idle_y"):
			anim_sprite.pause()
			anim_sprite.frame = 0

		anim_sprite.flip_h = false
		# Ajusta flip_v si tu sprite walk_y mira hacia abajo y el ratón va hacia arriba (Vector2i.UP)
		anim_sprite.flip_v = dir_vec.y > 0
		anim_sprite.rotation_degrees = 0.0

func update_world_position_instant() -> void:
	kill_active_tween()
	rotation_degrees = 0.0
	position = Vector2(grid_pos * TILE_SIZE) + Vector2(TILE_SIZE / 2.0, TILE_SIZE / 2.0)
	_apply_sprite_direction(directions[current_dir_index], false)

func move_to_grid(target_grid_pos: Vector2i, speed_scale: float = 1.0) -> void:
	kill_active_tween()
	var prev_grid_pos: Vector2i = grid_pos
	grid_pos = target_grid_pos
	var move_dir: Vector2i = grid_pos - prev_grid_pos
	if move_dir == Vector2i.ZERO:
		move_dir = directions[current_dir_index]

	var target_world_pos: Vector2 = Vector2(grid_pos * TILE_SIZE) + Vector2(TILE_SIZE / 2.0, TILE_SIZE / 2.0)
	var valid_speed: float = max(speed_scale, 0.1)

	_apply_sprite_direction(move_dir, true)
	if anim_sprite != null:
		anim_sprite.speed_scale = valid_speed

	active_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	active_tween.set_speed_scale(valid_speed)
	active_tween.tween_property(self, "position", target_world_pos, 0.5)

	if active_tween != null and active_tween.is_valid():
		await active_tween.finished

	_apply_sprite_direction(move_dir, false)
	if anim_sprite != null:
		anim_sprite.speed_scale = 1.0

func turn(degrees_change: float, speed_scale: float = 1.0) -> void:
	kill_active_tween()
	if degrees_change > 0:
		current_dir_index = (current_dir_index + 1) % 4
	else:
		current_dir_index = (current_dir_index - 1 + 4) % 4

	_apply_sprite_direction(directions[current_dir_index], false)

	# Pequeña pausa visual proporcional al giro para mantener el ritmo del paso
	var wait_time: float = 0.25 / max(speed_scale, 0.1)
	active_tween = create_tween()
	active_tween.tween_interval(wait_time)
	if active_tween != null and active_tween.is_valid():
		await active_tween.finished

func get_facing_cell() -> Vector2i:
	return grid_pos + directions[current_dir_index]

func get_cell_in_direction(dir_offset: int) -> Vector2i:
	var target_index: int = (current_dir_index + dir_offset + 4) % 4
	return grid_pos + directions[target_index]

func reset_to_start(start_pos: Vector2i, dir_index: int = 1) -> void:
	grid_pos = start_pos
	current_dir_index = dir_index
	update_world_position_instant()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_aplicar_zoom(zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_aplicar_zoom(-zoom_step)

func _aplicar_zoom(cambio: float) -> void:
	current_target_zoom = clamp(current_target_zoom + cambio, zoom_min, zoom_max)
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "zoom", Vector2(current_target_zoom, current_target_zoom), 0.15)

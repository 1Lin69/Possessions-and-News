extends Node2D
class_name GameGrid

# Константы
const TILE_SIZE = 132
const GRID_SIZE = 20

# Сетка для хранения тайлов
var grid: Dictionary = {}
var current_tile: Tile = null
var valid_positions: Array[Vector2] = []
var center_offset: Vector2 = Vector2.ZERO

# Набор тайлов
var tile_set: Dictionary = {}

func _ready():
	# Рассчитываем центр экрана
	var screen_size = get_viewport().get_visible_rect().size
	center_offset = screen_size / 2
	
	initialize_tile_set()
	place_starting_tile()

func initialize_tile_set():
	# Загружаем TextureGenerator
	var texture_generator = load("res://TextureGenerator.gd")
	
	# Создаем тайлы с сгенерированными текстурами
	tile_set = {
		"field_4": {
			"sides": [0, 0, 0, 0],
			"texture": texture_generator.create_tile_texture("field_4", TILE_SIZE)
		},
		"road_straight": {
			"sides": [1, 0, 1, 0],
			"texture": texture_generator.create_tile_texture("road_straight", TILE_SIZE)
		},
		"road_turn": {
			"sides": [1, 1, 0, 0],
			"texture": texture_generator.create_tile_texture("road_turn", TILE_SIZE)
		},
		"city_side": {
			"sides": [2, 0, 0, 0],
			"texture": texture_generator.create_tile_texture("city_side", TILE_SIZE)
		},
		"city_corner": {
			"sides": [2, 2, 0, 0],
			"texture": texture_generator.create_tile_texture("city_corner", TILE_SIZE)
		},
		"road_cross": {
			"sides": [1, 1, 1, 1],
			"texture": texture_generator.create_tile_texture("road_cross", TILE_SIZE)
		},
		"city_road": {
			"sides": [2, 1, 0, 0],
			"texture": texture_generator.create_tile_texture("city_road", TILE_SIZE)
		},
		"field_road_turn": {
			"sides": [0, 1, 1, 0],
			"texture": texture_generator.create_tile_texture("field_road_turn", TILE_SIZE)
		},
		"city_full": {
			"sides": [2, 2, 2, 2],
			"texture": texture_generator.create_tile_texture("city_full", TILE_SIZE)
		}
	}

func create_colored_texture(color: Color) -> Texture2D:
	# Создаем простую одноцветную текстуру
	var image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(color)
	
	# Добавляем черную рамку
	for x in range(TILE_SIZE):
		image.set_pixel(x, 0, Color.BLACK)
		image.set_pixel(x, TILE_SIZE-1, Color.BLACK)
	for y in range(TILE_SIZE):
		image.set_pixel(0, y, Color.BLACK)
		image.set_pixel(TILE_SIZE-1, y, Color.BLACK)
	
	var texture = ImageTexture.create_from_image(image)
	return texture

func place_starting_tile():
	# Размещаем стартовый тайл в центре сетки (не экрана!)
	var center_grid = Vector2(0, 0)
	var start_tile = create_tile("field_4", tile_set["field_4"])
	add_child(start_tile)
	grid[center_grid] = start_tile
	start_tile.position = grid_to_world(center_grid)
	start_tile.set_placed()
	
	# Обновляем возможные позиции для размещения
	update_valid_positions()

func create_tile(id: String, tile_data: Dictionary) -> Tile:
	var tile_scene = preload("res://Tile.tscn")
	var tile = tile_scene.instantiate()
	tile.initialize(id, tile_data["sides"], tile_data["texture"])
	tile.tile_clicked.connect(_on_tile_clicked)
	return tile

func grid_to_world(grid_pos: Vector2) -> Vector2:
	return grid_pos * TILE_SIZE + center_offset

func world_to_grid(world_pos: Vector2) -> Vector2:
	# Преобразуем мировые координаты в координаты сетки
	var adjusted_pos = world_pos - center_offset
	return Vector2(
		floor(adjusted_pos.x / float(TILE_SIZE)),
		floor(adjusted_pos.y / float(TILE_SIZE))
	)

func update_valid_positions():
	valid_positions.clear()
	
	# Ищем все пустые клетки рядом с существующими тайлами
	for grid_pos in grid.keys():
		var directions = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
		
		for dir in directions:
			var neighbor_pos = grid_pos + dir
			
			# Если клетка пуста и не проверена
			if not grid.has(neighbor_pos) and not valid_positions.has(neighbor_pos):
				# Проверяем, что есть хотя бы один сосед
				var has_neighbor = false
				for check_dir in directions:
					if grid.has(neighbor_pos + check_dir):
						has_neighbor = true
						break
				
				if has_neighbor:
					valid_positions.append(neighbor_pos)
	
	# Визуализируем доступные позиции (для отладки)
	queue_redraw()

func can_place_tile(tile: Tile, grid_pos: Vector2) -> bool:
	if not valid_positions.has(grid_pos):
		return false
	
	# Проверяем все 4 стороны
	var directions = [
		Vector2.UP,    # 0: верх
		Vector2.RIGHT, # 1: право
		Vector2.DOWN,  # 2: низ
		Vector2.LEFT   # 3: лево
	]
	
	for i in range(4):
		var dir = directions[i]
		var neighbor_pos = grid_pos + dir
		
		# Если есть сосед
		if grid.has(neighbor_pos):
			var neighbor = grid[neighbor_pos]
			
			# Получаем типы сторон
			var tile_side = tile.get_side(i)
			# Сторона соседа напротив (i + 2) % 4
			var neighbor_side = neighbor.get_side((i + 2) % 4)
			
			# ДОПОЛНИТЕЛЬНАЯ ПРОВЕРКА: выводим типы для отладки
			if tile_side != neighbor_side:
				print("Несовместимость! Сторона ", i, ": тайл=", tile_side, ", сосед=", neighbor_side)
				return false
	
	return true

func place_tile(tile: Tile, grid_pos: Vector2) -> bool:
	if not can_place_tile(tile, grid_pos):
		return false
	
	# Размещаем тайл - НЕ добавляем как дочерний, он уже добавлен!
	grid[grid_pos] = tile
	tile.position = grid_to_world(grid_pos)
	tile.set_placed()
	
	# Обновляем возможные позиции
	update_valid_positions()
	
	return true


func _on_tile_clicked(tile: Tile):
	if tile == current_tile and not tile.is_placed:
		# Пытаемся разместить тайл
		var grid_pos = world_to_grid(tile.position)
		
		if place_tile(tile, grid_pos):
			current_tile = null
			# Сигнал для Main о том, что тайл размещен
			if get_parent() and get_parent().has_method("tile_placed"):
				get_parent().tile_placed()

func _draw():
	# Рисуем сетку (для отладки) - доступные позиции
	for pos in valid_positions:
		var world_pos = grid_to_world(pos)
		
		# Разные цвета для разных состояний
		var color = Color(0, 1, 0, 0.3)  # Зеленый - можно разместить
		
		# Если есть текущий тайл, проверяем можно ли его разместить здесь
		if current_tile and not current_tile.is_placed:
			if not can_place_tile(current_tile, pos):
				color = Color(1, 0, 0, 0.3)  # Красный - нельзя разместить
			else:
				color = Color(0, 1, 0, 0.5)  # Ярко-зеленый - можно разместить
		
		draw_rect(Rect2(world_pos - Vector2(TILE_SIZE/2.0, TILE_SIZE/2.0), 
					   Vector2(TILE_SIZE, TILE_SIZE)), 
				 color, false, 2.0)
	
	# Рисуем координаты сетки (для отладки)
	for grid_pos in grid.keys():
		var world_pos = grid_to_world(grid_pos)
		var text = str(grid_pos)
		draw_string(ThemeDB.fallback_font, world_pos - Vector2(20, 10), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 14)

func _process(_delta):
	if current_tile:
		draw_current_tile_preview()

# Добавьте эту функцию для отладки
func debug_placement_info(tile: Tile, grid_pos: Vector2):
	print("=== ОТЛАДКА РАЗМЕЩЕНИЯ ===")
	print("Позиция мыши: ", get_viewport().get_mouse_position())
	print("Координаты сетки: ", grid_pos)
	print("Допустимые позиции: ", valid_positions)
	print("Тайл в valid_positions: ", valid_positions.has(grid_pos))
	print("Можно разместить (can_place_tile): ", can_place_tile(tile, grid_pos))
	
	# Проверяем соседей
	var directions = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for i in range(4):
		var dir = directions[i]
		var neighbor_pos = grid_pos + dir
		if grid.has(neighbor_pos):
			var neighbor = grid[neighbor_pos]
			var tile_side = tile.get_side(i)
			var neighbor_side = neighbor.get_side((i + 2) % 4)
			print("Сосед ", dir, ": tile_side=", tile_side, " neighbor_side=", neighbor_side, " совместимы=", (tile_side == neighbor_side))

# В функции _on_tile_clicked добавьте отладку
func on_tile_clicked(tile: Tile):
	if tile == current_tile and not tile.is_placed:
		# Пытаемся разместить тайл
		var mouse_pos = get_viewport().get_mouse_position()
		var grid_pos = world_to_grid(mouse_pos)
		
		# Отладочная информация
		debug_placement_info(tile, grid_pos)
		
		if place_tile(tile, grid_pos):
			current_tile = null
			tile.set_highlight(false)
			# Сигнал для Main о том, что тайл размещен
			if get_parent() and get_parent().has_method("tile_placed"):
				get_parent().tile_placed()
		else:
			print("НЕ МОЖЕТ БЫТЬ РАЗМЕЩЕН!")

# Новая функция для привязки к ближайшей клетке
func snap_to_grid(world_pos: Vector2) -> Vector2:
	var grid_pos = world_to_grid(world_pos)
	return grid_to_world(grid_pos)

# Обновите draw_current_tile_preview
func draw_current_tile_preview():
	if current_tile and not current_tile.is_placed:
		var mouse_pos = get_viewport().get_mouse_position()
		var grid_pos = world_to_grid(mouse_pos)
		
		# Всегда привязываем к сетке, даже если позиция недопустима
		var snapped_pos = grid_to_world(grid_pos)
		current_tile.position = snapped_pos
		
		# Проверяем возможность размещения
		var can_place = valid_positions.has(grid_pos) and can_place_tile(current_tile, grid_pos)
		
		if can_place:
			current_tile.modulate = Color(1, 1, 1, 1)
			current_tile.set_highlight(true)
		else:
			current_tile.modulate = Color(1, 0.7, 0.7, 0.7)  # Красноватый и прозрачный
			current_tile.set_highlight(false)
		
		# Показываем координаты в отладке
		print("Мышь: ", mouse_pos, " -> Сетка: ", grid_pos, " -> Мир: ", snapped_pos, " Можно: ", can_place)
		
		queue_redraw()

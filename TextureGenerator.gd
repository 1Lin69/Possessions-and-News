extends Node
class_name TextureGenerator

# Цвета для различных типов местности
const FIELD_COLOR = Color.DARK_GREEN
const ROAD_COLOR = Color.SADDLE_BROWN
const CITY_COLOR = Color.SLATE_GRAY
const OUTLINE_COLOR = Color.BLACK
const GRID_COLOR = Color(0, 0, 0, 0.3)  # Полупрозрачная черная сетка

static func create_tile_texture(tile_type: String, tile_size: int = 132) -> ImageTexture:
	# Используем 132 пикселей (132/3=44 без остатка)
	var image = Image.create(tile_size, tile_size, false, Image.FORMAT_RGBA8)
	
	# Сначала заливаем все поле
	image.fill(FIELD_COLOR)
	
	# Размер одной ячейки сетки 3x3 (целочисленное деление)
	var cell_size = int(tile_size / 3.0)
	
	# Определяем, какие ячейки сетки 3x3 принадлежат какому типу местности
	# Каждая ячейка: 0=поле, 1=дорога, 2=город
	var grid_pattern = get_grid_pattern(tile_type)
	
	# Закрашиваем ячейки согласно паттерну
	for cell_y in range(3):
		for cell_x in range(3):
			var cell_type = grid_pattern[cell_y * 3 + cell_x]
			var color = FIELD_COLOR
			
			match cell_type:
				1: color = ROAD_COLOR
				2: color = CITY_COLOR
			
			# Закрашиваем ячейку
			draw_cell(image, cell_x, cell_y, cell_size, color)
	
	# Добавляем черную рамку
	add_outline(image, tile_size)
	
	# Добавляем сетку 3x3
	add_grid(image, tile_size, cell_size)
	
	return ImageTexture.create_from_image(image)

static func get_grid_pattern(tile_type: String) -> Array:
	# Паттерны для сетки 3x3 (9 элементов)
	# Индексы: [0][1][2]
	#          [3][4][5]
	#          [6][7][8]
	
	match tile_type:
		"field_4":  # Все поле
			return [0,0,0, 0,0,0, 0,0,0]
		
		"road_straight":  # Дорога сверху-вниз
			return [0,1,0, 0,1,0, 0,1,0]
		
		"road_turn":  # Поворот дороги (угол)
			return [0,1,0, 0,1,1, 0,0,0]
		
		"city_side":  # Город сверху
			return [2,2,2, 0,0,0, 0,0,0]
		
		"city_corner":  # Город в углу
			return [2,2,0, 2,0,0, 0,0,0]
		
		"road_cross":  # Перекресток
			return [0,1,0, 1,1,1, 0,1,0]
		
		"city_road":  # Город сверху, дорога справа
			return [2,2,2, 0,0,1, 0,0,1]
		
		"field_road_turn":  # Дорога справа-вниз (в поле)
			return [0,0,0, 0,1,1, 0,1,0]
		
		"city_full":  # Весь тайл - город
			return [2,2,2, 2,2,2, 2,2,2]
		
		_:  # По умолчанию
			return [0,0,0, 0,0,0, 0,0,0]

static func draw_cell(image: Image, cell_x: int, cell_y: int, cell_size: int, color: Color):
	var start_x = cell_x * cell_size
	var start_y = cell_y * cell_size
	
	# Закрашиваем ячейку, оставляя небольшой отступ для сетки
	var padding = 1  # Отступ для сетки
	
	for x in range(start_x + padding, start_x + cell_size - padding):
		for y in range(start_y + padding, start_y + cell_size - padding):
			if x < image.get_width() and y < image.get_height():
				image.set_pixel(x, y, color)

static func add_outline(image: Image, size: int):
	# Внешняя рамка
	for x in range(size):
		image.set_pixel(x, 0, OUTLINE_COLOR)
		image.set_pixel(x, size-1, OUTLINE_COLOR)
	for y in range(size):
		image.set_pixel(0, y, OUTLINE_COLOR)
		image.set_pixel(size-1, y, OUTLINE_COLOR)

static func add_grid(image: Image, size: int, cell_size: int):
	# Вертикальные линии сетки
	for i in range(1, 3):
		var x = i * cell_size
		for y in range(size):
			# Делаем линию тоньше и полупрозрачной
			if x < size:
				image.set_pixel(x, y, GRID_COLOR)
				if x+1 < size:
					image.set_pixel(x+1, y, GRID_COLOR)
	
	# Горизонтальные линии сетки
	for i in range(1, 3):
		var y = i * cell_size
		for x in range(size):
			if y < size:
				image.set_pixel(x, y, GRID_COLOR)
				if y+1 < size:
					image.set_pixel(x, y+1, GRID_COLOR)

# Простая функция для создания одноцветной текстуры
static func create_simple_texture(color: Color, size: Vector2 = Vector2(132.0, 132.0)) -> ImageTexture:  # ← ИСПРАВЛЕНО!
	var image = Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)

extends Node2D

@onready var game_grid: GameGrid = $GameGrid
@onready var draw_button: Button = $UI/DrawTileButton
@onready var status_label: Label = $UI/StatusLabel
@onready var auto_timer: Timer = $UI/AutoChangeTimer
@onready var camera: Camera2D = $Camera2D

var tile_deck: Array = []
var drawn_tile: Tile = null

func _ready():
	# Проверяем, что все узлы найдены
	if not game_grid:
		push_error("GameGrid не найден!")
	if not draw_button:
		push_error("DrawTileButton не найден!")
	if not status_label:
		push_error("StatusLabel не найден!")
	if not auto_timer:
		push_error("AutoChangeTimer не найден!")
	if not camera:
		push_error("Camera2D не найден!")
	
	# Подключаем сигналы только если они еще не подключены
	if not draw_button.is_connected("pressed", _on_draw_tile_button_pressed):
		draw_button.pressed.connect(_on_draw_tile_button_pressed)
	
	if not auto_timer.is_connected("timeout", _on_auto_change_timer_timeout):
		auto_timer.timeout.connect(_on_auto_change_timer_timeout)
	
	# Центрируем камеру на стартовом тайле
	camera.position = game_grid.center_offset
	
	initialize_deck()
	update_status()

func initialize_deck():
	# Создаем колоду тайлов
	for tile_id in game_grid.tile_set.keys():
		# Добавляем несколько копий каждого тайла
		for i in range(3):  # 3 копии каждого
			tile_deck.append(tile_id)
	
	# Перемешиваем колоду
	tile_deck.shuffle()
	
	print("Колода инициализирована. Карт: ", tile_deck.size())

func draw_random_tile():
	if tile_deck.is_empty():
		status_label.text = "Колода пуста!"
		return
	
	# Берем тайл из колоды
	var tile_id = tile_deck.pop_back()
	var tile_data = game_grid.tile_set[tile_id]
	
	# Создаем тайл
	drawn_tile = game_grid.create_tile(tile_id, tile_data)
	game_grid.add_child(drawn_tile)
	game_grid.current_tile = drawn_tile
	
	# Начинаем таймер для автоматической смены
	auto_timer.start(5.0)  # 5 секунд
	
	update_status()
	print("Вытянут тайл: ", tile_id)

func check_tile_fits() -> bool:
	if not drawn_tile:
		return false
	
	# Проверяем все доступные позиции
	for pos in game_grid.valid_positions:
		if game_grid.can_place_tile(drawn_tile, pos):
			return true
	
	return false

func change_tile():
	if drawn_tile:
		# Возвращаем старый тайл в колоду
		tile_deck.append(drawn_tile.tile_id)
		tile_deck.shuffle()
		
		# Удаляем старый тайл
		drawn_tile.queue_free()
		game_grid.current_tile = null
		drawn_tile = null
		
		# Берем новый
		draw_random_tile()

func _on_draw_tile_button_pressed():
	if not drawn_tile:
		draw_random_tile()
		draw_button.disabled = true
		draw_button.text = "Разместите тайл (ЛКМ)"

func _on_auto_change_timer_timeout():
	if drawn_tile and not check_tile_fits():
		status_label.text = "Тайл не подходит! Меняю..."
		change_tile()
	else:
		auto_timer.stop()

# Функция, которая будет вызываться из GameGrid когда тайл размещен
func tile_placed():
	drawn_tile = null
	draw_button.disabled = false
	draw_button.text = "Вытянуть тайл"
	auto_timer.stop()
	update_status()

func update_status():
	var status = ""
	status += "Тайлов в колоде: " + str(tile_deck.size()) + "\n"
	
	if drawn_tile:
		status += "Текущий тайл: " + drawn_tile.tile_id + "\n"
		status += "Вращение: " + str(drawn_tile.rotation_steps * 90) + "°\n"
		if check_tile_fits():
			status += "✓ Тайл можно разместить"
		else:
			status += "✗ Тайл не подходит никуда"
	else:
		status += "Готов к взятию тайла\n"
		status += "Нажмите кнопку 'Вытянуть тайл'"
	
	status_label.text = status

func _input(event):
	# Управление камерой
	if event is InputEventMouseButton:
		if event.is_pressed():
			# Зум колесиком мыши
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				camera.zoom *= 1.1
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				camera.zoom *= 0.9
			
			# Ограничиваем зум
			camera.zoom = camera.zoom.clamp(Vector2(0.3, 0.3), Vector2(3.0, 3.0))
	
	# Перемещение камеры зажатой средней кнопкой мыши
	if event is InputEventMouseMotion and event.button_mask == MOUSE_BUTTON_MASK_MIDDLE:
		camera.position -= event.relative * camera.zoom
	
	# Остальные обработчики клавиш
	if event is InputEventKey:
		if event.pressed:
			match event.keycode:
				KEY_R:
					# R - вращение тайла
					if drawn_tile:
						drawn_tile.rotate_clockwise()
						update_status()
				KEY_SPACE:
					# Пробел - принудительная смена тайла
					change_tile()
				KEY_ESCAPE:
					# ESC - отмена текущего тайла
					cancel_current_tile()
				KEY_C:
					# C - центрировать камеру
					camera.position = game_grid.center_offset
					camera.zoom = Vector2(1, 1)
				KEY_F:
					# F - проверить, подходит ли тайл
					if drawn_tile:
						var fits = check_tile_fits()
						status_label.text = "Тайл " + ("подходит" if fits else "не подходит")
						await get_tree().create_timer(1.0).timeout
						update_status()

func cancel_current_tile():
	if drawn_tile:
		drawn_tile.queue_free()
		game_grid.current_tile = null
		drawn_tile = null
		draw_button.disabled = false
		draw_button.text = "Вытянуть тайл"
		auto_timer.stop()
		update_status()

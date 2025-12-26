extends Node2D
class_name Tile

enum TerrainType { FIELD, ROAD, CITY }

# Стороны: [верх, право, низ, лево]
var sides: Array = [TerrainType.FIELD, TerrainType.FIELD, TerrainType.FIELD, TerrainType.FIELD]
var rotation_steps: int = 0
var tile_id: String = ""
var is_placed: bool = false

# Сигналы
signal tile_clicked(tile)
signal rotation_changed(degrees)

func _ready():
	# Включаем обработку ввода для Area2D
	$Area2D.input_pickable = true
	# Подключаем сигнал
	$Area2D.input_event.connect(_on_area_2d_input_event)

func initialize(id: String, side_types: Array, texture: Texture2D):
	tile_id = id
	sides = side_types
	$Sprite2D.texture = texture

func rotate_clockwise():
	if is_placed:
		return
		
	rotation_steps = (rotation_steps + 1) % 4
	# Сдвигаем массив: последний элемент становится первым
	var last = sides.pop_back()
	sides.push_front(last)
	
	# Вращаем спрайт
	$Sprite2D.rotation_degrees += 90
	emit_signal("rotation_changed", rotation_steps * 90)

func get_side(direction: int) -> int:
	# direction: 0-верх, 1-право, 2-низ, 3-лево
	return sides[direction]

func set_highlight(enabled: bool):
	if enabled:
		$Sprite2D.modulate = Color(1.2, 1.2, 1.2)  # Подсветка
	else:
		$Sprite2D.modulate = Color(1, 1, 1)

func set_placed():
	is_placed = true
	set_highlight(false)

func _on_area_2d_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			emit_signal("tile_clicked", self)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			rotate_clockwise()

class_name TileScatter
extends Control
## 화면에 흩어져 천천히 떠다니는 네 색 조각 (피그마 인트로, E71). 자리는 화면 크기 비율이라 어떤 비율에서도 퍼져 있다. 효과 줄이기면 멈춘다.

## 조각마다: 자리(화면 비율 0~1), 한 변(px), 기울기(도), 색 토큰.
const TILES: Array[Array] = [
	[0.742, 0.079, 26, 12, &"block_red"], [0.217, 0.141, 31, 28, &"block_blue"], [0.845, 0.219, 44, 45, &"block_green"], [0.111, 0.306, 55, -14, &"block_yellow"],
	[0.916, 0.39, 28, -12, &"block_yellow"], [0.155, 0.648, 28, 14, &"block_red"], [0.68, 0.724, 55, 45, &"block_green"], [0.256, 0.826, 26, 28, &"block_blue"],
]

## 떠다니는 주기(초)와 거리(px).
@export var drift_period: float = 5.0
@export var drift: float = 14.0

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(not OptionsStore.new().reduce_motion)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, drift_period)
	queue_redraw()


func _draw() -> void:
	for i: int in TILES.size():
		var tile: Array = TILES[i]
		var phase: float = _time / drift_period * TAU + float(i) * 1.7
		var spot: Vector2 = Vector2(tile[0], tile[1]) * size + Vector2(cos(phase) * 0.4, sin(phase)) * drift
		draw_set_transform(spot, deg_to_rad(float(tile[3]) + sin(phase) * 6.0))
		var side: float = tile[2]
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = get_theme_color(tile[4], DesignTokens.THEME_TYPE)
		box.set_corner_radius_all(roundi(side * 0.14))
		draw_style_box(box, Rect2(Vector2.ONE * -side / 2.0, Vector2.ONE * side))
	draw_set_transform(Vector2.ZERO)

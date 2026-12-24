class_name LoadingDots
extends Control
## 잠깐 기다리는 동안의 점 세 개 (상자 여는 중, 피그마 08번): 차례로 밝아진다.

@export var dot_radius: float = 10.5
@export var spacing: float = 39.0
@export var period: float = 0.9
@export_range(0.0, 1.0) var dim_alpha: float = 0.45

var _time: float = 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time = fmod(_time + delta, period)
		queue_redraw()


func _draw() -> void:
	var color: Color = get_theme_color(&"text_on_dark", DesignTokens.THEME_TYPE)
	for i: int in 3:
		var wave: float = 0.5 + 0.5 * cos((_time / period - i / 3.0) * TAU)
		color.a = lerpf(dim_alpha, 1.0, wave)
		draw_circle(size / 2.0 + Vector2((i - 1) * spacing, 0), dot_radius, color)

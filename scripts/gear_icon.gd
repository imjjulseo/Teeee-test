class_name GearIcon
extends Control
## 코드로 그린 톱니바퀴 (메인의 설정 버튼, E43). UiAssets.options_icon 이미지가 들어오면 UiImage가 이 그림을 숨긴다.
## 폰트에 톱니바퀴 글자가 없어(웹에서 네모) 글자 대신 그린다. 색은 디자인 토큰.

@export var teeth: int = 8
## 바깥 반지름에 대한 톱니 안쪽·가운데 구멍 비율.
@export var inner_ratio: float = 0.72
@export var hole_ratio: float = 0.32
@export var color_token: StringName = &"text_muted"


func _draw() -> void:
	var color: Color = get_theme_color(color_token, DesignTokens.THEME_TYPE)
	var center: Vector2 = size / 2.0
	var outer: float = minf(size.x, size.y) / 2.0
	var inner: float = outer * inner_ratio
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = teeth * 4
	for i: int in steps:
		var angle: float = TAU * float(i) / steps
		var radius: float = outer if (i % 4 == 1 or i % 4 == 2) else inner
		points.append(center + Vector2.from_angle(angle) * radius)
	draw_colored_polygon(points, color)
	draw_circle(center, outer * hole_ratio, get_theme_color(&"background", DesignTokens.THEME_TYPE))

class_name CheckMark
extends Control
## 체크 표시 하나 (받은 업적의 "수령 완료" 탭, E71). 폰트에 없는 그림 문자라 선으로 그린다. 색은 디자인 토큰.

@export var token: StringName = &"received_mark"
@export var line_width: float = 6.0


func _draw() -> void:
	var points: PackedVector2Array = PackedVector2Array([Vector2(0.12, 0.52), Vector2(0.4, 0.8), Vector2(0.88, 0.22)])
	for i: int in points.size():
		points[i] *= size
	draw_polyline(points, get_theme_color(token, DesignTokens.THEME_TYPE), line_width, true)

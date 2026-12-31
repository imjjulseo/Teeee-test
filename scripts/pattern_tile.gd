class_name PatternTile
extends Control
## 결과 종이 양옆의 옅은 무늬 칸 하나 (피그마 E71): 둥근 네모 위에 문양(네모 · 마름모). 자리 크기에 맞춰 그린다.

enum Mark { SQUARE, DIAMOND }

@export var mark: Mark = Mark.SQUARE
@export var corner_radius: int = 20
## 문양 크기 (칸에 대한 비율).
@export var mark_ratio: float = 0.42


func _init() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	_draw_box(Rect2(Vector2.ZERO, size), corner_radius, &"score_tile")
	var side: float = minf(size.x, size.y) * mark_ratio
	draw_set_transform(size / 2.0, PI / 4.0 if mark == Mark.DIAMOND else 0.0)
	_draw_box(Rect2(Vector2.ONE * -side / 2.0, Vector2.ONE * side), roundi(side * 0.09), &"score_tile_mark")
	draw_set_transform(Vector2.ZERO)


func _draw_box(rect: Rect2, radius: int, token: StringName) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = get_theme_color(token, DesignTokens.THEME_TYPE)
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)

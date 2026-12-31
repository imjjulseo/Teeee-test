class_name PuzzleMiniView
extends Control
## 퍼즐 판 모양 미리보기 (메뉴 > 퍼즐 카드): 모을 블록 칸·내 칸·나머지를 작은 칸으로 그린다. 가로는 다 보이고 세로는 모양이 있는 줄만 잘라 크게 보인다.
## 블록 이미지가 있으면 그 이미지로, 없으면 색 칸으로.

@export var target_texture: Texture2D
@export var player_texture: Texture2D
@export var target_color: Color = Color("ffbc18")
## 칸 사이 간격 (칸 크기에 대한 비율), 가장 큰 칸(px).
@export var gap_ratio: float = 0.07
@export var max_cell: float = 115.0

var _def: PuzzleDef


func _init() -> void:
	resized.connect(queue_redraw)


func show_def(def: PuzzleDef) -> void:
	_def = def
	queue_redraw()


## 블록과 내가 있는 줄만 담는 네모 (가로는 전부).
func _used_area() -> Rect2i:
	var area: Rect2i = Rect2i(_def.player_cell(), Vector2i.ONE)
	for cell: Vector2i in _def.target_cells():
		area = area.merge(Rect2i(cell, Vector2i.ONE))
	return Rect2i(0, area.position.y, _def.size(), area.size.y)


func _draw() -> void:
	if _def == null or _def.size() == 0:
		return
	var area: Rect2i = _used_area()
	var step: float = minf(minf(size.x / area.size.x, size.y / area.size.y), max_cell * (1.0 + gap_ratio))
	var side: float = step / (1.0 + gap_ratio)
	var origin: Vector2 = (size - Vector2(area.size) * step + Vector2.ONE * (step - side)) / 2.0
	for y: int in area.size.y:
		for x: int in area.size.x:
			var cell: Vector2i = area.position + Vector2i(x, y)
			_draw_cell(Rect2(origin + Vector2(x, y) * step, Vector2.ONE * side), _def.rows[cell.y][cell.x])


func _draw_cell(rect: Rect2, mark: String) -> void:
	var texture: Texture2D = target_texture if mark == PuzzleDef.TARGET else (player_texture if mark == PuzzleDef.PLAYER else null)
	if texture != null:
		draw_texture_rect(texture, rect, false)
		return
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(int(rect.size.x * 0.12))
	if mark == PuzzleDef.TARGET:
		box.bg_color = target_color
	else:  # 내 자리는 회색 빈칸, 나머지는 옅은 칸
		var name_of: String = "empty_cell" if mark == PuzzleDef.PLAYER else "puzzle_cell"
		box.bg_color = get_theme_color(name_of, DesignTokens.THEME_TYPE)
		box.border_color = get_theme_color(name_of + "_edge", DesignTokens.THEME_TYPE)
		box.set_border_width_all(maxi(int(rect.size.x * 0.03), 2))
	draw_style_box(box, rect)

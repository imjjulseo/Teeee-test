class_name StageBackdrop
extends Control
## 뽑기 상자 · 캐릭터 · 퍼즐 미리보기 뒤의 무대 (피그마 "뽑기 연출", E61): 위아래로 짙어지는 남색 판, 가운데 빛, 고리, 흩어진 색종이.
## 빛 · 고리 · 색종이 자리는 판 크기에 대한 비율이라 어떤 크기에서도 같은 그림이다. 색은 디자인 토큰(stage_*)과 블록 색.

@export var corner_radius: float = 36.0
@export var orbit_width: float = 5.0
## 빛과 고리 자리 (판 크기에 대한 비율).
@export var glow_rect: Rect2 = Rect2(0.1, 0.17, 0.8, 0.8)
@export var orbit_rect: Rect2 = Rect2(0.17, 0.25, 0.66, 0.65)
## 무대 그림 자리 (UiAssets의 이름, 피그마 Main6, E71). 비어 있지 않으면 빛과 고리 대신 이 그림을 판에 꽉 차게 잘라 그린다.
@export var assets: UiAssets
@export var slot: StringName = &""
## 색종이를 그린다.
@export var confetti: bool = true

## 색종이: 가운데 자리(비율 x, y), 한 변(px), 기울기(도), 색 토큰.
const CONFETTI: Array[Array] = [
	[0.136, 0.294, 47.0, -14.0, &"accent"], [0.216, 0.143, 29.0, 32.0, &"selected"],
	[0.844, 0.222, 38.0, 45.0, &"done_line"], [0.913, 0.408, 29.0, 30.0, &"stage_confetti"],
	[0.174, 0.693, 38.0, 24.0, &"accent"], [0.795, 0.730, 46.0, 9.0, &"selected"],
	[0.290, 0.840, 27.0, -8.0, &"done_line"], [0.730, 0.076, 22.0, 14.0, &"stage_confetti"],
]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var points: PackedVector2Array = _outline()
	if points.is_empty():
		return
	_draw_base(points)
	var art: Texture2D = _art()
	if art != null:
		_draw_art(points, art)
	else:
		_draw_round(glow_rect, _token(&"stage_glow"), 0.0)
		_draw_round(orbit_rect, _token(&"stage_orbit"), orbit_width)
	if not confetti:
		return
	for piece: Array in CONFETTI:
		var side: float = piece[2]
		draw_set_transform(Vector2(piece[0], piece[1]) * size, deg_to_rad(piece[3]))
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = _token(piece[4])
		box.set_corner_radius_all(int(side * 0.15))
		draw_style_box(box, Rect2(-side / 2.0, -side / 2.0, side, side))
	draw_set_transform(Vector2.ZERO)


## 모서리가 둥근 판의 꼭짓점.
func _outline() -> PackedVector2Array:
	var radius: float = minf(corner_radius, minf(size.x, size.y) / 2.0)
	var points: PackedVector2Array = PackedVector2Array()
	if radius <= 0.0:
		return points
	var centers: Array[Vector2] = [Vector2(size.x - radius, radius), size - Vector2.ONE * radius, Vector2(radius, size.y - radius), Vector2.ONE * radius]
	for corner: int in 4:
		for step: int in 9:
			points.append(centers[corner] + Vector2.from_angle((corner - 1) * PI / 2.0 + step / 8.0 * PI / 2.0) * radius)
	return points


## 바탕: 꼭짓점마다 높이에 맞는 색을 주면 위아래로 고르게 짙어진다.
func _draw_base(points: PackedVector2Array) -> void:
	var colors: PackedColorArray = PackedColorArray()
	var top: Color = _token(&"stage_top")
	var bottom: Color = _token(&"stage_bottom")
	for point: Vector2 in points:
		colors.append(top.lerp(bottom, point.y / size.y))
	draw_polygon(points, colors)


## 그림을 비율대로 늘려 판을 꽉 채우고 넘치는 부분은 자른다.
func _draw_art(points: PackedVector2Array, art: Texture2D) -> void:
	var source: Vector2 = art.get_size()
	var shown: Vector2 = source * maxf(size.x / source.x, size.y / source.y)
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		uvs.append((point - size / 2.0) / shown + Vector2.ONE / 2.0)
	draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, art)


## 무대 그림 (자리가 비었으면 null).
func _art() -> Texture2D:
	if assets == null or slot.is_empty():
		return null
	return assets.get(slot) as Texture2D


## 양 끝이 둥근 넓은 원 (채우거나, width > 0이면 테두리만).
func _draw_round(area: Rect2, color: Color, width: float) -> void:
	var rect: Rect2 = Rect2(area.position * size, area.size * size)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(int(minf(rect.size.x, rect.size.y) / 2.0))
	box.corner_detail = 24
	box.draw_center = width <= 0.0
	box.bg_color = color
	box.border_color = color
	box.set_border_width_all(int(width))
	draw_style_box(box, rect)


func _token(token: StringName) -> Color:
	return get_theme_color(token, DesignTokens.THEME_TYPE)

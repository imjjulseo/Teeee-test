class_name BoxArt
extends Control
## 뽑기 택배 상자 그림 (피그마 08, E71): 닫힌 상자, 가운데 잘린 틈, 양쪽으로 젖혀지는 뚜껑 두 장, 안쪽 빛. 상점의 상자와 여는 화면이 함께 쓴다.
## 880×1408로 짜고 자리 너비에 맞춰 그린다. 그림은 UiAssets(box · box_inside · box_glow · box_brand)이고 비어 있으면 종이 색 네모.

const DESIGN: Vector2 = Vector2(880, 1408)
## 뚜껑이 있는 높이 (그 아래는 상자 앞면), 안쪽 그림 자리.
const FLAP_HEIGHT: float = 1300.0
const INSIDE: Rect2 = Rect2(0, 0, 880, 1310)

@export var assets: UiAssets
## 이름표 안의 상표 자리 (게임 제목이 정해지면 box_brand 이미지만 바꾼다).
@export var brand_rect: Rect2 = Rect2(66, 158, 318, 146)
@export var slit_width: float = 6.0
## 빛이 다 커졌을 때의 지름 (px).
@export var glow_size: float = 900.0

## 잘린 길이 (아래에서부터 0~1).
var cut: float = 0.0:
	set(value):
		cut = value
		queue_redraw()
## 왼쪽 · 오른쪽 뚜껑이 젖혀진 각도 (도).
var flap_angles: Vector2 = Vector2.ZERO:
	set(value):
		flap_angles = value
		queue_redraw()
## 안쪽 빛의 크기와 진하기.
var glow_scale: float = 0.0:
	set(value):
		glow_scale = value
		queue_redraw()
var glow_alpha: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## 처음 모습 (닫힌 상자).
func reset() -> void:
	cut = 0.0
	flap_angles = Vector2.ZERO
	glow_alpha = 0.0
	glow_scale = 0.0


func _draw() -> void:
	var ratio: float = size.x / DESIGN.x
	_use(Transform2D(0.0, Vector2.ONE * ratio, 0.0, Vector2.ZERO))
	if flap_angles != Vector2.ZERO:
		_draw_inside()
	_draw_flap(ratio, 0.0, 0.0, flap_angles.x)
	_draw_flap(ratio, DESIGN.x, DESIGN.x / 2.0, flap_angles.y)
	_use(Transform2D(0.0, Vector2.ONE * ratio, 0.0, Vector2.ZERO))
	_draw_part(_art(&"box"), Rect2(0, FLAP_HEIGHT, DESIGN.x, DESIGN.y - FLAP_HEIGHT))
	if cut > 0.0 and flap_angles == Vector2.ZERO:
		var length: float = FLAP_HEIGHT * cut
		draw_rect(Rect2((DESIGN.x - slit_width) / 2.0, FLAP_HEIGHT - length, slit_width, length), _token(&"box_slit"))


func _draw_inside() -> void:
	var inside: Texture2D = _art(&"box_inside")
	if inside != null:
		draw_texture_rect(inside, INSIDE, false)
	else:
		draw_rect(INSIDE, _token(&"box_back"))
	var glow: Texture2D = _art(&"box_glow")
	if glow != null and glow_alpha > 0.0:
		var side: float = glow_size * glow_scale
		draw_texture_rect(glow, Rect2(INSIDE.get_center() - Vector2.ONE * side / 2.0, Vector2.ONE * side), false, Color(1, 1, 1, glow_alpha))


## 뚜껑 한 장: 바깥 모서리(edge)를 축으로 angle만큼 젖힌다. 직각을 넘으면 상자 밖에 안쪽 면이 보인다. from = 그림에서 이 뚜껑이 시작하는 x.
func _draw_flap(ratio: float, edge: float, from: float, angle: float) -> void:
	var turn: float = cos(deg_to_rad(angle))
	_use(Transform2D(Vector2(ratio * turn, 0), Vector2(0, ratio), Vector2(edge * ratio * (1.0 - turn), 0)))
	var area: Rect2 = Rect2(from, 0, DESIGN.x / 2.0, FLAP_HEIGHT)
	if turn < 0.0:
		draw_rect(area, _token(&"box_back"))
		draw_rect(area.grow(-6.0), _token(&"box_edge"), false, 12.0)
		return
	_draw_part(_art(&"box"), area)
	var brand: Texture2D = _art(&"box_brand")
	if brand != null and area.encloses(brand_rect):
		draw_texture_rect(brand, brand_rect, false)


## 상자 그림에서 area 부분만 그 자리에 그린다.
func _draw_part(box: Texture2D, area: Rect2) -> void:
	if box == null:
		draw_rect(area, _token(&"box_paper"))
		return
	var source: Vector2 = box.get_size() / DESIGN
	draw_texture_rect_region(box, area, Rect2(area.position * source, area.size * source))


func _use(matrix: Transform2D) -> void:
	draw_set_transform_matrix(matrix)


func _art(slot: StringName) -> Texture2D:
	return assets.get(slot) as Texture2D if assets != null else null


func _token(token: StringName) -> Color:
	return get_theme_color(token, DesignTokens.THEME_TYPE)

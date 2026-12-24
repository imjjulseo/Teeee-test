class_name CharacterBlockView
extends Control
## 캐릭터 타일 그림 하나 (홈, 캐릭터 정보, 상점 카드, 뽑기 결과, 올라오는 연출): 캐릭터 색 네모에 흰 아이콘 (피그마 "캐릭터 타일", E61).
## 아이콘(CharacterData.icon)이 없으면 이름 첫 글자, tile_art(기본 캐릭터의 파란 블록)나 portrait가 있으면 그 이미지. 얻기 전 히든 캐릭터는 "?"로 가린다.
## 수치는 180px 타일 기준이고 크기에 맞춰 함께 커진다.

const BASE: float = 180.0

@export var theme_data: BoardTheme
@export var veiled_color: Color = Color("404656")
## 글자 폰트, 아이콘·글자의 색 (바탕이 아주 밝으면 dark_letter).
@export var letter_font: Font
@export var dark_letter: Color = Color("222329")
@export var light_letter: Color = Color("ffffff")
## 타일 아래 바닥 그림자 (캐릭터 정보의 큰 타일, 피그마 11번). 칸 밖 아래로 그린다.
@export var ground_shadow: bool = false

var _data: CharacterData
var _veiled: bool = false


func _init() -> void:
	resized.connect(queue_redraw)


func show_character(data: CharacterData, veiled: bool = false) -> void:
	if data == null:
		return
	_data = data
	_veiled = veiled
	queue_redraw()


## 한 장 이미지로 그리는지 (캐릭터 이미지 또는 타일 이미지).
func shows_art() -> bool:
	return _art() != null


## 타일에 쓰는 글자 (아이콘이 있어도 그 캐릭터의 첫 글자, 테스트/디버그용).
func shown_letter() -> String:
	if _data == null:
		return ""
	return "?" if _veiled else _data.display_name.left(1)


func _art() -> Texture2D:
	if _data == null or _veiled:
		return null
	return _data.portrait if _data.portrait != null else _data.tile_art


func _draw() -> void:
	if _data == null:
		return
	var side: float = minf(size.x, size.y)
	draw_set_transform((size - Vector2.ONE * side) / 2.0, 0.0, Vector2.ONE * side / BASE)
	if ground_shadow:
		_draw_box(Rect2(-1, BASE + 5, BASE + 2, 26), 13, Color(0.078, 0.129, 0.25, 0.64))
	if _art() != null:
		draw_texture_rect(_art(), Rect2(0, 0, BASE, BASE), false)
		return
	var fill: Color = veiled_color if _veiled else _data.menu_color()
	_draw_box(Rect2(0, 0, BASE, BASE), 34, Color("1c1d2d"))
	_draw_box(Rect2(6, 6, 168, 168), 28, fill.lerp(Color("121b39"), 0.26))
	_draw_box(Rect2(6, 6, 168, 154), 27, fill)
	_draw_box(Rect2(22, 12, 136, 8), 4, Color(1, 1, 1, 0.34))
	var ink: Color = dark_letter if fill.get_luminance() > 0.72 else light_letter
	var shade: Color = Color(0.11, 0.114, 0.176, 0.24)
	if _data.icon != null and not _veiled:
		var spot: Rect2 = Rect2(35, 28, 110, 110)
		draw_texture_rect(_data.icon, Rect2(spot.position + Vector2(0, 5), spot.size), false, shade)
		draw_texture_rect(_data.icon, spot, false, ink)
	elif letter_font != null:
		var text: String = shown_letter()
		var baseline: Vector2 = Vector2(6, 84.0 + (letter_font.get_ascent(84) - letter_font.get_descent(84)) / 2.0)
		draw_string(letter_font, baseline + Vector2(0, 5), text, HORIZONTAL_ALIGNMENT_CENTER, 168, 84, shade)
		draw_string(letter_font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, 168, 84, ink)


func _draw_box(rect: Rect2, radius: int, color: Color) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.corner_detail = 10
	draw_style_box(box, rect)

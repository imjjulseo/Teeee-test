class_name AccentBar
extends Control
## 양 끝이 둥근 가로 막대: 바탕(토큰 track_token) 위에 fraction만큼 color로 채운다. 캐릭터 줄의 지속 효과 남은 시간.
## 효과가 없으면 rest()로 캐릭터 색의 짧은 장식 선이 된다 (디자인).

## 채우는 막대가 아무리 좁아져도 남기는 너비(px).
const MIN_WIDTH: float = 40.0

@export var track_token: StringName = &"plate_track"
## 채우는 동안 막대 두께(px)와 쉴 때 선의 크기(px).
@export var thickness: float = 12.0
@export var rest_size: Vector2 = Vector2(120, 7)

var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## 0~1, 쉬는 중이면 1.
var fraction: float = 1.0
var _resting: bool = true
var _box: StyleBoxFlat = StyleBoxFlat.new()


## 남은 비율을 보인다. 줄 끝까지 늘어난다.
func show_fraction(value: float) -> void:
	_resting = false
	fraction = clampf(value, 0.0, 1.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.x = MIN_WIDTH
	queue_redraw()


## 효과 없음: 짧은 장식 선.
func rest() -> void:
	_resting = true
	fraction = 1.0
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	custom_minimum_size.x = rest_size.x
	queue_redraw()


func is_resting() -> bool:
	return _resting


func _draw() -> void:
	if _resting:  # 등급 글자의 아래쪽에 맞춘다
		_draw_bar(Rect2(0.0, size.y - rest_size.y, rest_size.x, rest_size.y), color)
		return
	var top: float = (size.y - thickness) / 2.0
	_draw_bar(Rect2(0.0, top, size.x, thickness), get_theme_color(track_token, DesignTokens.THEME_TYPE))
	_draw_bar(Rect2(0.0, top, size.x * fraction, thickness), color)


func _draw_bar(rect: Rect2, fill: Color) -> void:
	_box.bg_color = fill
	_box.set_corner_radius_all(int(rect.size.y / 2.0))
	draw_style_box(_box, rect)

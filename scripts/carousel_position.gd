class_name CarouselPosition
extends Control
## 캐릭터 화면 위의 위치 표시 (E53): 전체 캐릭터를 점으로 늘어놓고 지금 보는 캐릭터를 크게 밝힌다.
## 점 줄을 누르거나 끌면 그 번호로 바로 간다 (jump_requested). CharacterCarousel.scrolled를 따라 그린다.

signal jump_requested(index: int)

## 점 반지름과 지금 점 반지름, 줄 양 끝 여백(px).
@export var dot_radius: float = 7.0
@export var current_radius: float = 9.0
@export var side_margin: float = 42.0

var _count: int = 0
var _position: float = 0.0
var _dragging: bool = false


## 판 수와 지금 위치(소수면 넘기는 중)를 받는다.
func show_position(position: float, count: int) -> void:
	_position = position
	_count = count
	visible = count > 1
	queue_redraw()


## 지금 가장 가까운 번호.
func current_index() -> int:
	return clampi(roundi(_position), 0, maxi(_count - 1, 0))


## 점 하나의 가운데 x.
func dot_x(i: int) -> float:
	var span: float = maxf(size.x - side_margin * 2.0, 1.0)
	return side_margin + span * (float(i) / float(maxi(_count - 1, 1)))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		if _dragging:
			_jump((event as InputEventMouseButton).position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_jump((event as InputEventMouseMotion).position.x)
		accept_event()


func _jump(x: float) -> void:
	var span: float = maxf(size.x - side_margin * 2.0, 1.0)
	var target: int = clampi(roundi((x - side_margin) / span * float(maxi(_count - 1, 0))), 0, maxi(_count - 1, 0))
	if target != current_index():
		jump_requested.emit(target)


func _draw() -> void:
	var on: Color = get_theme_color(&"text_on_dark", DesignTokens.THEME_TYPE)
	var off: Color = get_theme_color(&"stage_orbit", DesignTokens.THEME_TYPE)
	var y: float = size.y / 2.0
	for i: int in _count:
		draw_circle(Vector2(dot_x(i), y), dot_radius, off)
	if _count > 0:
		var x: float = side_margin + maxf(size.x - side_margin * 2.0, 1.0) * (_position / float(maxi(_count - 1, 1)))
		var half: Vector2 = Vector2(current_radius * 0.6, 0.0)  # 지금 위치는 옆으로 긴 알약
		draw_line(Vector2(x, y) - half, Vector2(x, y) + half, on, current_radius * 2.0)
		draw_circle(Vector2(x, y) - half, current_radius, on)
		draw_circle(Vector2(x, y) + half, current_radius, on)

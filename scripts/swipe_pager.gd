class_name SwipePager
extends Control
## 좌우로 넘기는 판의 공통 동작 (기획서 8.1장, E38·E42·E61): 캐릭터 화면(CharacterCarousel)과 퍼즐 선택(PuzzlePager)이 상속한다.
## 손가락을 끄는 대로 따라오고, 놓으면 한 번에 한 장만 넘어간다 (E42, 흔한 페이지 넘기기 방식 — Android ViewPager 기준):
## 튕기듯 밀었으면(속도 flick_min_speed 이상 + 거리 flick_min_distance 이상) 민 쪽으로 한 장, 아니면 절반 넘게 끌었을 때만 넘어간다.
## 판 안의 버튼 위에서 끌어도 넘어가고 버튼은 눌리지 않는다 (_input에서 먼저 본다). 판을 어디에 놓을지는 _place_pages가 정한다.

## 위치가 바뀌었다 (position = 소수 번호, 끄는 중이면 중간 값).
signal scrolled(position: float, count: int)

## 끌기로 치는 가로 거리(px).
@export var drag_threshold: float = 30.0
## 튕겨 넘기기로 치는 속도(px/초)와 끈 거리(px). ViewPager의 400dp/초 · 25dp를 1080 폭(1dp = 3px)으로 옮긴 값.
@export var flick_min_speed: float = 1200.0
@export var flick_min_distance: float = 75.0
## 손을 떼기 전 이 시간(초) 넘게 멈춰 있었으면 튕긴 것이 아니다.
@export var flick_max_pause: float = 0.1
## 판이 제자리로 가는 시간.
@export var snap_time: float = 0.22

## 지금 판 번호.
var index: int = 0
## 입력을 받는다 (안내가 떠 있으면 주인이 끈다).
var input_enabled: bool = true
var _count: int = 0
var _position: float = 0.0
var _tween: Tween
var _pressed: bool = false
var _dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _start_position: float = 0.0
var _last_x: float = 0.0
var _last_time: int = 0
var _velocity: float = 0.0


func _ready() -> void:
	clip_contents = true
	resized.connect(_place_pages)


## 판 수와 처음 보일 판을 정한다.
func begin(count: int, start_index: int = 0) -> void:
	_count = count
	index = clampi(start_index, 0, maxi(count - 1, 0))
	_position = float(index)
	_place_pages()
	scrolled.emit(_position, _count)


## 그 판으로 간다.
func go_to(target: int, animate: bool = true) -> void:
	var clamped: int = clampi(target, 0, maxi(_count - 1, 0))
	index = clamped
	if _tween != null:
		_tween.kill()
	if animate and is_inside_tree():
		_tween = create_tween()
		_tween.tween_method(_set_scroll, _position, float(index), snap_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_set_scroll(float(index))


func _on_left_pressed() -> void:
	go_to(index - 1)


func _on_right_pressed() -> void:
	go_to(index + 1)


func _input(event: InputEvent) -> void:
	if not input_enabled or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_on_button((event as InputEventMouseButton).pressed, (event as InputEventMouseButton).position)
	elif event is InputEventMouseMotion and _pressed:
		_on_motion((event as InputEventMouseMotion).position)


func _on_button(down: bool, pos: Vector2) -> void:
	if down:
		_pressed = _starts_drag(pos)
		_dragging = false
		_press_pos = pos
		_last_x = pos.x
		_last_time = Time.get_ticks_msec()
		_velocity = 0.0
		return
	if _dragging:
		_release()
	_pressed = false
	_dragging = false


func _on_motion(pos: Vector2) -> void:
	if not _dragging:
		var moved: Vector2 = pos - _press_pos
		if absf(moved.x) < drag_threshold or absf(moved.x) < absf(moved.y):
			return
		_dragging = true
		_start_position = _position
		if _tween != null:
			_tween.kill()
		propagate_notification(NOTIFICATION_SCROLL_BEGIN)  # 판 안의 눌린 버튼을 취소한다
	var now: int = Time.get_ticks_msec()
	var elapsed: float = maxf(float(now - _last_time) / 1000.0, 0.001)
	_velocity = lerpf(_velocity, (pos.x - _last_x) / elapsed, 0.5)
	_last_x = pos.x
	_last_time = now
	_set_scroll(clampf(_start_position - (pos.x - _press_pos.x) / maxf(size.x, 1.0), 0.0, float(maxi(_count - 1, 0))))
	get_viewport().set_input_as_handled()


## 손을 뗐다: 시작한 판에서 많아야 한 장.
func _release() -> void:
	var dragged: float = (_position - _start_position) * size.x  # 오른쪽 판 쪽으로 끌었으면 +
	var paused: bool = float(Time.get_ticks_msec() - _last_time) / 1000.0 > flick_max_pause
	var step: int = 0
	if not paused and absf(_velocity) >= flick_min_speed and absf(dragged) >= flick_min_distance:
		step = -1 if _velocity > 0.0 else 1  # 손가락이 오른쪽으로 가면 앞 판
	elif absf(_position - _start_position) > 0.5:
		step = 1 if dragged > 0.0 else -1
	go_to(roundi(_start_position) + step)


func _set_scroll(value: float) -> void:
	_position = value
	_place_pages()
	scrolled.emit(_position, _count)


## 위치 표시줄에서 번호를 골랐다: 바로 그 판으로.
func jump_to(target: int) -> void:
	go_to(target, false)


## 여기를 누르면 끌기가 시작되는지 (하위 클래스가 다른 조작 자리를 뺀다).
func _starts_drag(pos: Vector2) -> bool:
	return get_global_rect().has_point(pos)


## 지금 위치(_position)에 맞게 판을 놓는다 (하위 클래스가 덮어쓴다).
func _place_pages() -> void:
	pass

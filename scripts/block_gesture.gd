class_name BlockGesture
extends Control
## 아래 줄 가운데 캐릭터 블록(홈)의 입력 (E38·E43): 누르면 tapped, 위로 swipe_distance 넘게 끌었다가 손을 떼면 swiped_up (메인에서만 게임 시작).
## 끄는 동안 블록(자식 %Block)이 손가락을 따라 올라오고(max_lift까지), swipe_distance보다 덜 끌고 놓으면 제자리로 돌아온다. 무엇을 할지는 정하지 않고 signal로만 알린다.

signal tapped
signal swiped_up
## 위로 밀어야 하는 곳에서 덜 밀고 놓았다 (lifted = 조금이라도 끌었는지, false면 누르기만 했다).
signal fell_back(lifted: bool)

## 손을 뗄 때 이만큼 위로 끌려 있으면 게임 시작 (px, 1080 기준).
@export var swipe_distance: float = 120.0
## 블록이 손가락을 따라 올라갈 수 있는 가장 먼 거리 (px). 0이면 swipe_distance까지만. 메인이 시작 칸까지의 거리로 정한다 (E44).
var max_lift: float = 0.0
## 이만큼 움직이면 탭이 아니다.
@export var tap_slop: float = 24.0

## 누르기를 받는다 (잠긴 동안 false).
var tap_enabled: bool = true
## 위로 끌기를 받는다 (메인에서만).
var swipe_enabled: bool = false
var _pressed: bool = false
var _moved: bool = false
var _lift: float = 0.0
var _start: Vector2 = Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_on_button((event as InputEventMouseButton).pressed, (event as InputEventMouseButton).position)
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		_on_drag((event as InputEventMouseMotion).position)
		accept_event()


func _on_button(down: bool, pos: Vector2) -> void:
	if down:
		_pressed = true
		_moved = false
		_lift = 0.0
		_start = pos
		return
	if not _pressed:
		return
	_pressed = false
	if swipe_enabled and _lift >= swipe_distance:
		swiped_up.emit()  # 블록은 끌려 올라간 자리에 둔다 (주인이 시작 칸으로 옮긴다)
		return
	_lift_block(0.0)
	if not _moved and tap_enabled:
		tapped.emit()
	elif swipe_enabled:
		fell_back.emit(_lift > 0.0)


func _on_drag(pos: Vector2) -> void:
	var delta: Vector2 = pos - _start
	if delta.length() > tap_slop:
		_moved = true
	if not swipe_enabled:
		return
	_lift = clampf(-delta.y, 0.0, maxf(max_lift, swipe_distance))
	_lift_block(_lift)


func _lift_block(amount: float) -> void:
	(%Block as Control).position.y = _rest_y() - amount


## 블록의 쉬는 자리 (가운데).
func _rest_y() -> float:
	return (size.y - (%Block as Control).size.y) / 2.0

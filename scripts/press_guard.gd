class_name PressGuard
extends Control
## 창이 막 떴을 때 하던 손놀림으로 버튼이 눌리지 않게, 잠깐 누르기를 모두 받아 버리는 투명 막 (E75). 시간이 지나면 저절로 걷힌다.

var _left: float = 0.0


func _ready() -> void:
	lift()


## seconds초 동안 아래를 누를 수 없게 한다.
func hold(seconds: float) -> void:
	_left = seconds
	visible = seconds > 0.0
	set_process(visible)


func lift() -> void:
	_left = 0.0
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		lift()

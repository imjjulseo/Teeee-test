class_name RewardedAd
extends CanvasLayer
## 보상형 광고가 붙는 자리 (E66). 실제 광고 도구를 넣을 때 play 안을 바꾸고 finished만 같게 보낸다.
## 지금은 테스트 광고: 자리 그림을 띄우고 시간이 다 되면 보상 버튼이 켜진다. 먼저 닫으면 보상이 없다.

## 광고가 끝났다. rewarded = 끝까지 봤다.
signal finished(rewarded: bool)

var _left: float = 0.0

@onready var _count_label: Label = %CountLabel
@onready var _reward_button: Button = %RewardButton


func _ready() -> void:
	visible = false
	set_process(false)


func is_showing() -> bool:
	return visible


func play(seconds: float) -> void:
	_left = seconds
	visible = true
	set_process(true)
	_show_left()


func _process(delta: float) -> void:
	_left -= delta
	_show_left()
	if _left <= 0.0:
		set_process(false)


func _show_left() -> void:
	var done: bool = _left <= 0.0
	_count_label.text = "다 봤어요" if done else "%d초 남았어요" % ceili(_left)
	_reward_button.disabled = not done


func _close(rewarded: bool) -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	finished.emit(rewarded)


func _on_reward_button_pressed() -> void:
	_close(true)


func _on_close_button_pressed() -> void:
	_close(false)

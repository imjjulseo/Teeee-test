class_name ConfirmDialog
extends Control
## 정말 할지 묻는 창 (상점의 합성·구매·선택권 사용, E37 · 설정의 진행 초기화, E71). 무엇을 물을지는 부르는 쪽이 정하고, 받아들이면 accepted로만 알린다.

signal accepted
## 묻는 창에서 그만뒀다 (알리는 창은 보내지 않는다).
signal declined

## 알리기만 하는 창인지.
var _is_notice: bool = false

@onready var _message: Label = %Message
@onready var _detail: Label = %Detail
@onready var _accept_button: Button = %AcceptButton
@onready var _cancel_button: Button = %CancelButton
@onready var _card: Control = %Card


func _ready() -> void:
	visible = false


## detail = 질문 아래 작은 글 (비면 숨김), is_warning = 되돌릴 수 없는 일이면 받아들이는 버튼을 빨강으로.
func ask(message: String, accept_text: String, detail: String = "", is_warning: bool = false) -> void:
	_message.text = message
	_detail.text = detail
	_detail.visible = not detail.is_empty()
	_accept_button.theme_type_variation = &"WarnButton" if is_warning else &"HotButton"
	_accept_button.text = accept_text
	_cancel_button.visible = true
	_is_notice = false
	visible = true
	OverlayIn.play(_card, [$Dim as CanvasItem] as Array[CanvasItem])


## 묻지 않고 알리기만 한다 ("코인이 부족해요"): 확인 버튼 하나, accepted를 보내지 않는다.
func notice(message: String) -> void:
	ask(message, "확인")
	_cancel_button.visible = false
	_is_notice = true


## 보이는 질문 (테스트/디버그용).
func message() -> String:
	return _message.text


## 창이 걷히는 모습만 남기고 바로 닫는다.
func _close() -> void:
	OverlayIn.leave(_card, [$Dim as CanvasItem] as Array[CanvasItem])
	visible = false


func _on_accept_button_pressed() -> void:
	_close()
	if not _is_notice:
		accepted.emit()


func _on_cancel_button_pressed() -> void:
	_close()
	declined.emit()

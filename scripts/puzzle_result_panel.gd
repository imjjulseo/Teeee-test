class_name PuzzleResultPanel
extends Control
## 블록 모으기 결과 카드 (퍼즐 화면·튜토리얼): 별, 제목, 수·안내, 정답 보기 / 다음(강조) / 다시 도전 · 퍼즐 선택으로. 버튼은 signal로만 알린다.
## 퍼즐 화면(with_exit)은 다시 도전과 퍼즐 선택으로를 늘 보이고, 튜토리얼은 별 3개가 아닐 때만 다시 도전을 보인다.
## 다음 문구가 비어 있으면 "다음" 버튼 대신 화면 아무 곳이나 누르면 다음 (튜토리얼: 다른 설명 칸처럼 탭으로 넘김).

signal replay_pressed
signal retry_pressed
signal next_pressed
signal exit_pressed

@onready var _stars: StarRow = %ResultStars
@onready var _count: Label = %ResultCount
@onready var _note: Label = %ResultNote
@onready var _head: Label = %ResultHead
@onready var _detail: Label = %ResultDetail
@onready var _replay_button: Button = %ReplayButton
@onready var _retry_button: Button = %RetryButton
@onready var _next_button: Button = %NextButton
@onready var _exit_button: Button = %ExitButton
@onready var _tap_hint: Label = %TapHint


func _ready() -> void:
	visible = false


## note가 있으면 설명 아래 알약으로 (별점 보상).
func show_result(info: PuzzleRunner.ResultInfo, next_text: String, note: String = "", with_exit: bool = false) -> void:
	_stars.show_stars(info.stars)
	_count.text = "내 기록 %d수" % info.moves
	_head.text = info.head
	_detail.text = WordWrap.keep_words(info.detail)
	_note.text = note
	_note.visible = not note.is_empty()
	_replay_button.visible = info.show_replay
	_replay_button.text = info.replay_text
	_retry_button.visible = info.show_retry or with_exit
	_exit_button.visible = with_exit
	_next_button.text = next_text
	_next_button.visible = not next_text.is_empty()
	_tap_hint.visible = next_text.is_empty() and not with_exit
	visible = true
	_animate_in()


## 보이는 별점과 보상 줄 (테스트/디버그용).
func stars_text() -> String:
	return _stars.shown_text()


func note_text() -> String:
	return _note.text


## 화면을 누르면 다음인지 (다음 버튼이 없을 때).
func taps_to_continue() -> bool:
	return visible and not _next_button.visible and not _exit_button.visible


func _animate_in() -> void:
	OverlayIn.play(%Card as Control, [$Dim as CanvasItem] as Array[CanvasItem])


## 카드가 걷히는 모습만 남기고 바로 닫는다.
func _close() -> void:
	OverlayIn.leave(%Card as Control, [$Dim as CanvasItem] as Array[CanvasItem])
	visible = false


func _on_tap_area_input(event: InputEvent) -> void:
	if not taps_to_continue():
		return
	var pressed: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if pressed:
		get_viewport().set_input_as_handled()
		_on_next_button_pressed()


func _on_replay_button_pressed() -> void:
	_close()
	replay_pressed.emit()


func _on_retry_button_pressed() -> void:
	_close()
	retry_pressed.emit()


func _on_exit_button_pressed() -> void:
	_close()
	exit_pressed.emit()


func _on_next_button_pressed() -> void:
	_close()
	next_pressed.emit()

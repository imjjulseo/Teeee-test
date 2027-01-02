class_name FeedbackWindow
extends Control
## 의견 보내기 창 (설정 · 일시정지 · 결과 화면, docs/playtest_plan.md 7장): 종류를 고르면 묻는 말이 바뀌고, 글과 화면 그림(끌 수 있음)을 "의견" 탭으로 보낸다.
## 종류 · 묻는 말 · 글 길이는 SurveyBook. 쓰던 글은 닫아도 남아 있고 보내면 지워진다.

const TAB: String = "의견"
const PICTURE: String = "그림"

@export var book: SurveyBook

var _kind: int = -1

@onready var _form: Control = %Form
@onready var _thanks: Control = %Thanks
@onready var _prompt: Label = %Prompt
@onready var _text: TextEdit = %FeedbackText
@onready var _picture: Button = %PictureToggle
@onready var _send: Button = %SendButton
@onready var _kinds: Array[Node] = %Kinds.get_children()


func _ready() -> void:
	visible = false
	for i: int in _kinds.size():
		(_kinds[i] as Button).text = book.opinion_kinds[i]
		(_kinds[i] as Button).pressed.connect(_choose.bind(i))
	_choose(-1)


## 창을 연다. 설정과 일시정지는 화면 그림을 미리 찍어 두었고, 결과 화면은 open_here로 연다.
func open() -> void:
	_form.visible = true
	_thanks.visible = false
	_picture.visible = ScreenSnap.has_picture()
	_picture.set_pressed_no_signal(true)
	_show_picture_state()
	_refresh()
	visible = true
	OverlayIn.play(%Window as Control, [$Dim as CanvasItem] as Array[CanvasItem])


## 지금 보이는 화면을 찍고 연다.
func open_here() -> void:
	ScreenSnap.take(get_viewport())
	open()


func close() -> void:
	if visible:
		OverlayIn.leave(%Window as Control, [$Dim as CanvasItem] as Array[CanvasItem])
	visible = false


func _choose(index: int) -> void:
	_kind = index
	for i: int in _kinds.size():
		(_kinds[i] as Button).set_pressed_no_signal(i == index)
	_prompt.text = WordWrap.keep_words(book.opinion_prompts[index] if index >= 0 else "어떤 의견인지 골라 주세요")
	_refresh()


func _refresh() -> void:
	_send.disabled = _kind < 0 or _text.text.strip_edges().is_empty()


func _show_picture_state() -> void:
	_picture.text = "화면 그림도 보내기: %s" % ("켬" if _picture.button_pressed else "끔")


# --- feedback_window.tscn에서 연결 ----------------------------------------------

func _on_feedback_text_changed() -> void:
	_refresh()


func _on_picture_toggled(_on: bool) -> void:
	_show_picture_state()


func _on_send_button_pressed() -> void:
	var with_picture: bool = _picture.visible and _picture.button_pressed
	Records.add(TAB, {
		"종류": book.opinion_kinds[_kind],
		"글": _text.text.strip_edges().left(book.opinion_length),
		"화면": ScreenSnap.screen(),
		PICTURE: ScreenSnap.encoded() if with_picture else "",
	})
	Records.send_now()
	_text.text = ""
	_choose(-1)
	_form.visible = false
	_thanks.visible = true


func _on_close_button_pressed() -> void:
	close()

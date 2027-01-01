class_name SurveyWindow
extends Control
## 설문 창 (docs/playtest_plan.md 7장): 한 화면에 문항 하나. 그 사람의 기록 카드 → 질문 → 답(SurveyAnswerView 중 문항 종류에 맞는 것) → 넘어가기 / 다음.
## 무엇을 물을지는 SurveyRun이 정하고, 언제 여는지는 SurveyHost가 정한다. 첫 장(안내와 선물)이 있는 설문은 닫기 버튼이 없다.

## 마지막 문항까지 지나갔다.
signal finished
## 중간에 닫았다.
signal closed

## 질문에 붙는 정해진 그림의 가장 큰 크기.
@export var picture_room: Vector2 = Vector2(620, 400)

var run: SurveyRun
var _is_opening: bool = false
var _asked_at: float = 0.0
var _view: SurveyAnswerView

@onready var _progress: SegmentBar = %Progress
@onready var _lead: Label = %Lead
@onready var _card: SurveyFactCard = %FactCard
@onready var _picture: TextureRect = %Picture
@onready var _question: Label = %Question
@onready var _note: Label = %Note
@onready var _next: Button = %NextButton
@onready var _skip: Button = %SkipButton
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	visible = false


## 물을 문항이 있는 설문을 연다.
func open(p_run: SurveyRun) -> void:
	run = p_run
	_is_opening = run.survey.has_opening()
	(%Title as Label).text = run.survey.title
	(%CloseButton as Button).visible = not _is_opening
	visible = true
	if _is_opening:
		_show_opening()
	else:
		_show_question(true)
	OverlayIn.play(%Window as Control, [$Dim as CanvasItem] as Array[CanvasItem])


## 안내와 선물만 있는 첫 장.
func _show_opening() -> void:
	_show_parts(run.survey.lead, run.facts.card(run.survey.opening_fact), null, "", "")
	_progress.visible = false
	_skip.visible = false
	_next.text = "다음"
	_next.disabled = false
	_show_view(null)


func _show_question(is_first: bool) -> void:
	var question: SurveyQuestion = run.current()
	var is_spot: bool = question.kind == SurveyQuestion.Kind.SPOT
	_show_parts(run.survey.lead if is_first and not run.survey.has_opening() else "", run.card(), null if is_spot else question.picture, run.text(), _note_for(question))
	_progress.show_progress(run.progress().x - 1, run.progress().y)
	_skip.visible = true
	for view: Node in %Answers.get_children():
		if (view as SurveyAnswerView).handles(question.kind):
			_show_view(view as SurveyAnswerView)
	_asked_at = Records.now()
	_on_answer_changed()


func _show_parts(lead: String, info: SurveyCardInfo, picture: Texture2D, question: String, note: String) -> void:
	_lead.text = WordWrap.keep_words(lead)
	_lead.visible = not lead.is_empty()
	_card.show_card(info)
	_picture.texture = picture
	_picture.visible = picture != null
	if picture != null:
		var natural: Vector2 = picture.get_size()
		_picture.custom_minimum_size = natural * minf(2.0, minf(picture_room.x / natural.x, picture_room.y / natural.y))
	_question.text = WordWrap.keep_words(question)
	_question.visible = not question.is_empty()
	_note.text = note
	_note.visible = not note.is_empty()
	_scroll.scroll_vertical = 0


func _show_view(shown: SurveyAnswerView) -> void:
	_view = shown
	for view: Node in %Answers.get_children():
		(view as Control).visible = view == shown
	if shown != null:
		shown.open(run)


func _note_for(question: SurveyQuestion) -> String:
	match question.kind:
		SurveyQuestion.Kind.MANY:
			return "%d개까지 고를 수 있어요" % question.max_picks if question.max_picks > 0 else "여러 개를 고를 수 있어요"
		SurveyQuestion.Kind.SPOT:
			return "그림에서 한 곳을 눌러 보세요"
	return ""


## 지금 답을 고르는 자리 (테스트·스모크용).
func answer_view() -> SurveyAnswerView:
	return _view


# --- survey_window.tscn에서 연결 ------------------------------------------------

func _on_answer_changed() -> void:
	var given: SurveyAnswer = _view.answer()
	_next.disabled = given.is_empty()
	_next.text = run.survey.last_button if run.is_last(given) else "다음"


func _on_next_button_pressed() -> void:
	if _is_opening:
		_is_opening = false
		_go_on()
		return
	_pass(_view.answer())


func _on_skip_button_pressed() -> void:
	_pass(SurveyAnswer.new())


func _on_close_button_pressed() -> void:
	visible = false
	closed.emit()


func _pass(given: SurveyAnswer) -> void:
	run.answer(given, Records.now() - _asked_at)
	_go_on()


func _go_on() -> void:
	if run.current() != null:
		_show_question(false)
		return
	visible = false
	finished.emit()

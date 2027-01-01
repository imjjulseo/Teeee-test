extends RefCounted
## 설문 창을 실제 클릭으로 지나가는 손 (smoke_survey · 가상 테스터): 문항마다 어떤 답을 고를지 정하면 그 버튼이 보이게 스크롤하고 누른다.

var window: SurveyWindow
## 지나간 문항 이름 (차례대로).
var asked: PackedStringArray = PackedStringArray()
## 문항 이름 → 고를 보기 번호 · 점수 · 글 ("" 이면 넘어가기). 없으면 첫 보기 / 3점 / 정해진 글.
var answers: Dictionary = {}
var _smoke: SceneTree
var _clicks: Array[Control] = []
var _written: String = ""


func _init(smoke: SceneTree, p_window: SurveyWindow) -> void:
	_smoke = smoke
	window = p_window


func question() -> SurveyQuestion:
	return window.run.current() if window.visible else null


## 지금 문항의 답에 해당하는 버튼들을 차례로 누를 준비를 한다.
func plan() -> void:
	var now: SurveyQuestion = question()
	asked.append(now.id)
	_written = ""
	_clicks.clear()
	var wanted: Variant = answers.get(now.id, 0)
	if wanted is String and (wanted as String).is_empty():
		_clicks = [window.get_node("%SkipButton") as Control]
		return
	match now.kind:
		SurveyQuestion.Kind.ONE, SurveyQuestion.Kind.MANY:
			_plan_choices(now, wanted)
		SurveyQuestion.Kind.SCORE:
			_clicks = [_score_button(0, wanted if wanted is int and wanted > 0 else 3)]
		SurveyQuestion.Kind.RATE:
			for i: int in (window.answer_view() as SurveyScoreView).rows().size():
				_clicks.append(_score_button(i, wanted[i] if wanted is Array else 3))
		SurveyQuestion.Kind.CHARACTER:
			_clicks = [(window.answer_view() as SurveyCharacterView).faces()[wanted]]
		SurveyQuestion.Kind.SPOT:
			_clicks = [(window.answer_view() as SurveySpotView).button_of(wanted)]
		SurveyQuestion.Kind.TEXT:
			_written = wanted if wanted is String else "족보가 더 잘 보이면 좋겠어요"
	_clicks.append(window.get_node("%NextButton") as Control)


## 하나 누른다. 남은 것이 없으면 false.
func press_next() -> bool:
	if _clicks.is_empty():
		return false
	if not _written.is_empty():
		_write(_written)
		_written = ""
		return true
	var target: Control = _clicks.pop_front()
	_smoke.call("click_control", target)
	return true


## 다음에 누를 것이 스크롤 안에 있으면 보이게 한다 (한 프레임 먼저 부른다).
func reveal_next() -> void:
	var scroll: ScrollContainer = window.get_node("%Scroll") as ScrollContainer
	if not _clicks.is_empty() and scroll.is_ancestor_of(_clicks[0]):
		scroll.ensure_control_visible(_clicks[0])


func _plan_choices(now: SurveyQuestion, wanted: Variant) -> void:
	var view: SurveyChoiceView = window.answer_view() as SurveyChoiceView
	for index: int in wanted if wanted is Array else [wanted]:
		_clicks.append(view.button_of(index))
		if now.options[index].is_other:
			_written = "다른 까닭이 있어요"


func _score_button(row: int, score: int) -> Button:
	return ((window.answer_view() as SurveyScoreView).rows()[row] as SurveyScoreRow).button_of(score)


## "기타"의 줄이나 글 칸에 쓴다 (기타는 버튼을 누른 다음이라야 열린다).
func _write(text: String) -> void:
	var view: SurveyAnswerView = window.answer_view()
	if view is SurveyTextView:
		var box: TextEdit = view.get_node("%AnswerText") as TextEdit
		box.grab_focus()
		box.insert_text_at_caret(text)
		return
	var line: LineEdit = view.get_node("%OtherLine") as LineEdit
	if not line.visible:
		_smoke.call("click_control", _clicks.pop_front())
	line.text = text
	line.text_changed.emit(text)

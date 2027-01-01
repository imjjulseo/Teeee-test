class_name SurveyTextView
extends SurveyAnswerView
## 글로 답하기. 길이는 max_length까지.

@export var max_length: int = 500

@onready var _box: TextEdit = %AnswerText


func handles(kind: SurveyQuestion.Kind) -> bool:
	return kind == SurveyQuestion.Kind.TEXT


func open(p_run: SurveyRun) -> void:
	super.open(p_run)
	_box.text = ""


func answer() -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	given.written = _box.text.strip_edges().left(max_length)
	return given


func _on_answer_text_changed() -> void:
	changed.emit()

class_name SurveyScoreView
extends SurveyAnswerView
## 1~5점 매기기. 한 줄(SCORE)이거나 보기마다 한 줄(RATE).

@export var row_scene: PackedScene

var _score: int = 0
var _rates: Dictionary[int, int] = {}


func handles(kind: SurveyQuestion.Kind) -> bool:
	return kind == SurveyQuestion.Kind.SCORE or kind == SurveyQuestion.Kind.RATE


func open(p_run: SurveyRun) -> void:
	super.open(p_run)
	_score = 0
	_rates.clear()
	SurveyAnswerView.clear(self)
	var question: SurveyQuestion = run.current()
	if question.kind == SurveyQuestion.Kind.SCORE:
		_add_row("", question.low_label, question.high_label, func(score: int) -> void: _score = score)
		return
	for index: int in run.shown_options():
		_add_row(run.option_text(index), "", "", func(score: int) -> void: _rates[index] = score)


func answer() -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	given.score = _score
	given.rates = _rates.duplicate()
	return given


func _add_row(row_name: String, low: String, high: String, take: Callable) -> void:
	var row: SurveyScoreRow = row_scene.instantiate() as SurveyScoreRow
	add_child(row)
	row.setup(row_name, low, high)
	row.scored.connect(func(score: int) -> void:
		take.call(score)
		changed.emit())


## 줄 (테스트·스모크용).
func rows() -> Array[Node]:
	return get_children()

class_name SurveyChoiceView
extends SurveyAnswerView
## 보기에서 하나 또는 여러 개 고르기. 그림이 있는 보기는 위에 나란히, 글만 있는 보기는 아래에 한 줄씩. "기타"를 고르면 쓰는 칸이 열린다.

@export var choice_scene: PackedScene
@export var picture_height: float = 190.0
@export var row_height: float = 104.0

var _picks: PackedInt32Array = PackedInt32Array()
var _buttons: Dictionary[int, Button] = {}

@onready var _pictures: GridContainer = %Pictures
@onready var _rows: VBoxContainer = %Rows
@onready var _other: LineEdit = %OtherLine


func handles(kind: SurveyQuestion.Kind) -> bool:
	return kind == SurveyQuestion.Kind.ONE or kind == SurveyQuestion.Kind.MANY


func open(p_run: SurveyRun) -> void:
	super.open(p_run)
	_picks.clear()
	_buttons.clear()
	_other.text = ""
	SurveyAnswerView.clear(_pictures)
	SurveyAnswerView.clear(_rows)
	_pictures.columns = maxi(run.current().columns, 1)
	for index: int in run.shown_options():
		_add(index, run.current().options[index])
	_pictures.visible = _pictures.get_child_count() > 0
	_refresh()


func answer() -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	given.picks = _picks.duplicate()
	if _other.visible:
		given.written = _other.text.strip_edges()
	return given


## 보기를 누른다 (테스트·스모크도 버튼을 눌러 여기로 온다).
func _on_choice_toggled(on: bool, index: int) -> void:
	var question: SurveyQuestion = run.current()
	if not on:
		_picks.remove_at(_picks.find(index))
	elif question.kind == SurveyQuestion.Kind.ONE or question.options[index].is_exclusive:
		_picks = PackedInt32Array([index])
	else:
		for pick: int in _picks.duplicate():
			if question.options[pick].is_exclusive:
				_picks.remove_at(_picks.find(pick))
		if question.max_picks > 0 and _picks.size() >= question.max_picks:
			_picks.remove_at(_picks.size() - 1)  # 다 골랐으면 마지막에 고른 것과 바꾼다
		_picks.append(index)
	_refresh()
	if _other.visible and on and question.options[index].is_other:
		_other.grab_focus()
	changed.emit()


func _add(index: int, option: SurveyOption) -> void:
	var button: Button = choice_scene.instantiate() as Button
	button.text = WordWrap.keep_words(run.option_text(index))
	button.icon = option.picture
	button.custom_minimum_size.y = picture_height if option.picture != null else row_height
	button.toggled.connect(_on_choice_toggled.bind(index))
	_buttons[index] = button
	(_pictures if option.picture != null else _rows as Container).add_child(button)


func _refresh() -> void:
	var writes: bool = false
	for index: int in _buttons:
		_buttons[index].set_pressed_no_signal(_picks.has(index))
		writes = writes or (_picks.has(index) and run.current().options[index].is_other)
	_other.visible = writes


func _on_other_line_text_changed(_text: String) -> void:
	changed.emit()


## 보기 버튼 (테스트·스모크용).
func button_of(index: int) -> Button:
	return _buttons.get(index)

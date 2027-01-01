class_name SurveyScoreRow
extends VBoxContainer
## 1~5점 버튼 한 줄. 이름(보기마다 점수를 매길 때)과 양 끝의 말은 있을 때만 보인다.

signal scored(score: int)

@onready var _name: Label = %RowName
@onready var _ends: Control = %Ends
@onready var _buttons: Array[Node] = %Scores.get_children()


func _ready() -> void:
	for i: int in _buttons.size():
		(_buttons[i] as Button).pressed.connect(func() -> void: scored.emit(i + 1))


func setup(row_name: String, low: String, high: String) -> void:
	_name.text = row_name
	_name.visible = not row_name.is_empty()
	(%Low as Label).text = low
	(%High as Label).text = high
	_ends.visible = not (low + high).is_empty()
	for button: Node in _buttons:
		(button as Button).set_pressed_no_signal(false)


## n점 버튼 (테스트·스모크용).
func button_of(score: int) -> Button:
	return _buttons[score - 1] as Button

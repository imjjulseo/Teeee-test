class_name SurveySpotView
extends SurveyAnswerView
## 그림에서 한 곳 누르기. 자리(SurveyOption.area)가 있는 보기는 그림 위의 투명한 버튼, 없는 보기("전부 모르겠어요")는 아래 줄.

@export var spot_scene: PackedScene
@export var choice_scene: PackedScene
## 그림이 놓이는 가장 큰 크기 (비율은 그대로).
@export var picture_room: Vector2 = Vector2(860, 900)
@export var row_height: float = 104.0

var _pick: int = -1
var _buttons: Dictionary[int, Button] = {}

@onready var _picture: TextureRect = %SpotPicture
@onready var _rows: VBoxContainer = %SpotOptions


func handles(kind: SurveyQuestion.Kind) -> bool:
	return kind == SurveyQuestion.Kind.SPOT


func open(p_run: SurveyRun) -> void:
	super.open(p_run)
	_pick = -1
	_buttons.clear()
	SurveyAnswerView.clear(_picture)
	SurveyAnswerView.clear(_rows)
	var question: SurveyQuestion = run.current()
	_picture.texture = question.picture
	var natural: Vector2 = question.picture.get_size()
	_picture.custom_minimum_size = natural * minf(picture_room.x / natural.x, picture_room.y / natural.y)
	for index: int in run.shown_options():
		var area: Rect2 = question.options[index].area
		var button: Button = (spot_scene if area.has_area() else choice_scene).instantiate() as Button
		if area.has_area():
			_picture.add_child(button)
			button.anchor_left = area.position.x
			button.anchor_top = area.position.y
			button.anchor_right = area.end.x
			button.anchor_bottom = area.end.y
		else:
			_rows.add_child(button)
			button.text = WordWrap.keep_words(run.option_text(index))
			button.custom_minimum_size.y = row_height
		button.pressed.connect(_choose.bind(index))
		_buttons[index] = button


func answer() -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	if _pick >= 0:
		given.picks = PackedInt32Array([_pick])
	return given


func _choose(index: int) -> void:
	_pick = index
	for other: int in _buttons:
		_buttons[other].set_pressed_no_signal(other == index)
	changed.emit()


## 보기 버튼 (테스트·스모크용).
func button_of(index: int) -> Button:
	return _buttons.get(index)

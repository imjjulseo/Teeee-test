class_name SurveyCharacterView
extends SurveyAnswerView
## 캐릭터 그림에서 한 명 고르기. 후보는 SurveyFacts.pool, 그 아래에 "누가 나와도 좋아요" 같은 보기.

@export var face_scene: PackedScene
@export var choice_scene: PackedScene
@export var row_height: float = 104.0

var _character: CharacterData
var _pick: int = -1
var _faces: Dictionary[CharacterData, SurveyCharacterChoice] = {}
var _options: Dictionary[int, Button] = {}

@onready var _grid: GridContainer = %Faces
@onready var _rows: VBoxContainer = %Options


func handles(kind: SurveyQuestion.Kind) -> bool:
	return kind == SurveyQuestion.Kind.CHARACTER


func open(p_run: SurveyRun) -> void:
	super.open(p_run)
	_character = null
	_pick = -1
	_faces.clear()
	_options.clear()
	SurveyAnswerView.clear(_grid)
	SurveyAnswerView.clear(_rows)
	for data: CharacterData in run.facts.pool(run.current().pool):
		var face: SurveyCharacterChoice = face_scene.instantiate() as SurveyCharacterChoice
		_grid.add_child(face)
		face.show_character(data)
		face.pressed.connect(_choose.bind(data, -1))
		_faces[data] = face
	for index: int in run.shown_options():
		var row: Button = choice_scene.instantiate() as Button
		row.text = WordWrap.keep_words(run.option_text(index))
		row.custom_minimum_size.y = row_height
		_rows.add_child(row)
		row.pressed.connect(_choose.bind(null, index))
		_options[index] = row


func answer() -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	if _character != null:
		given.character_id = _character.id
		given.character_name = _character.display_name
	elif _pick >= 0:
		given.picks = PackedInt32Array([_pick])
	return given


func _choose(data: CharacterData, pick: int) -> void:
	_character = data
	_pick = pick
	for face: CharacterData in _faces:
		_faces[face].choose(face == data)
	for index: int in _options:
		_options[index].set_pressed_no_signal(index == pick)
	changed.emit()


## 캐릭터 버튼들 (테스트·스모크용).
func faces() -> Array[SurveyCharacterChoice]:
	return _faces.values()

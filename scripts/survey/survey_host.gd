class_name SurveyHost
extends Control
## 설문을 언제 열지 정하고 여는 자리 (인트로 = 시작 알림, 메인 = 첫인상 · 중간 · 마무리, docs/playtest_plan.md 7장).
## 기록을 모으는 빌드(Records.is_on())에서만 움직인다. 테스트 시작 선물(다이아)도 여기서 한 번 준다.

@export var book: SurveyBook
@export var roster: CharacterRoster
@export var gacha: GachaConfig
@export var puzzles: PuzzleBook

var _opened_at: float = 0.0

@onready var _window: SurveyWindow = %Window


func _ready() -> void:
	if Records.is_on():
		ProgressStore.new().take_test_gift(book.start_diamonds)


## 앱을 처음 열었으면 시작 알림을 연다.
func open_first() -> void:
	if Records.is_on():
		_open(_schedule().opening())


## 지금이 차례인 설문이 있으면 연다.
func open_due() -> void:
	if Records.is_on():
		_open(_schedule().due(Records.today(), Records.me().sessions))


func is_open() -> bool:
	return _window.visible


func _schedule() -> SurveySchedule:
	return SurveySchedule.new(book, Records.my_diary(), Records.my_surveys(), Records.sheet_notes())


func _open(survey: SurveySet) -> void:
	if survey == null or is_open():
		return
	var run: SurveyRun = SurveyRun.new(survey, _facts(), Records.sheet_notes(), Records.my_surveys())
	if run.current() == null and not survey.has_opening():
		Records.my_surveys().note_done(survey.name)
		return
	Records.my_surveys().note_ask(survey.name, Records.me().sessions)
	_opened_at = Records.now()
	_window.open(run)


func _facts() -> SurveyFacts:
	var progress: ProgressStore = ProgressStore.new()
	var collection: CharacterCollection = CharacterCollection.new(roster, progress, CharacterStore.new(), gacha)
	return SurveyFacts.new(book, Records.my_diary(), collection, PuzzleMenu.new(puzzles, PuzzleStore.new()), Records.today(), Records.me().pulls)


# --- survey_host.tscn에서 연결 --------------------------------------------------

func _on_window_finished() -> void:
	Records.my_surveys().note_done(_window.run.survey.name)
	_note_end("끝까지")


func _on_window_closed() -> void:
	_note_end("닫음")


func _note_end(how: String) -> void:
	Records.event("설문", _window.run.survey.name, Records.now() - _opened_at, _window.run.answered(), {"끝": how})
	Records.send_now()

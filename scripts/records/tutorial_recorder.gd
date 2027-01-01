class_name TutorialRecorder
extends Node
## 튜토리얼과 체험의 기록 (docs/playtest_plan.md 2장 · 4-3장): 단계마다 걸린 시간 · 이동 · 힌트, 건너뛴 자리, 막혀서 안내가 뜬 자리,
## 처음 쓰는 캐릭터에서 고른 것, 체험을 어디까지 했는지. main.tscn에서 이어진 signal만 듣는다.

const RULES: String = "규칙"

@export var director: TutorialDirector
## 단계 클래스 이름 → 시트에 적을 이름.
@export var step_names: Dictionary[String, String] = {}

var _info: RunInfo
## 지금 단계의 이름과 시작 시각, 그 단계의 이동 수와 가장 깊이 열린 힌트.
var _step: String = ""
var _step_since: float = 0.0
var _moves: int = 0
var _hint: int = 0
var _guides: int = 0
var _began_at: float = 0.0
## 체험을 연 시각 (체험이 아니면 음수)과 그 뒤 새 판을 시작했는지.
var _trial_since: float = -1.0
var _played_after: bool = false


func _exit_tree() -> void:
	_close_step("나감")


func _on_run_started(info: RunInfo) -> void:
	_info = info
	if info.kind == RunInfo.Kind.LESSON or info.kind == RunInfo.Kind.TUTORIAL:
		_close_step("다시 시작")
		_began_at = Records.now()
	if info.from_trial and info.kind == RunInfo.Kind.LESSON and _trial_since < 0.0:
		_trial_since = Records.now()
		Records.event("체험 시작", info.character_name(), -1.0, -1, {"어디서": "상점" if TrialRequest.back_to_shop else "캐릭터"})


func _process(_delta: float) -> void:
	if _step.is_empty() or director == null or director.runner() == null or director.runner().puzzle == null:
		return
	_hint = maxi(_hint, director.runner().puzzle.hint)


## 단계가 바뀌었다 (index = 0부터).
func _on_step_started(index: int, step: TutorialStep) -> void:
	_close_step("")
	var kind: String = (step.get_script() as Script).get_global_name()
	_step = "%s %02d %s" % [_tutorial_name(), index + 1, step_names.get(kind, kind)]
	_step_since = Records.now()
	_moves = 0
	_hint = 0
	_guides = 0


func _on_move_started(_result: Board.MoveResult) -> void:
	_moves += 1


## 막혀서 안내가 떴다.
func _on_stuck_guided() -> void:
	_guides += 1


## 규칙 튜토리얼이나 캐릭터 튜토리얼이 끝났다 (끝까지 또는 건너뛰기).
func _on_tutorial_finished() -> void:
	if _step.is_empty():
		return  # 첫 실전 판 안내가 끝난 것
	var skipped: bool = director.skipped
	var last: String = _step
	_close_step("건너뜀" if skipped else "")
	Records.event("튜토리얼 건너뜀" if skipped else "튜토리얼 끝", _tutorial_name(), Records.now() - _began_at, -1, {"마지막 단계": last})
	if Records.is_on() and _tutorial_name() == RULES:
		Records.my_diary().note_tutorial(Records.now() - _began_at, skipped)


func _close_step(how: String) -> void:
	if _step.is_empty():
		return
	Records.event("튜토리얼 단계", _step, Records.now() - _step_since, _moves, {
		"힌트": _hint, "막힘 안내": _guides, "끝": how if not how.is_empty() else "마침"})
	Records.send_now()  # 튜토리얼에서 그만두고 다시 오지 않는 사람의 기록도 남게
	_step = ""


func _tutorial_name() -> String:
	return _info.character_name() if _info != null and _info.kind == RunInfo.Kind.LESSON else RULES


## 처음 쓰는 캐릭터에서 튜토리얼을 할지 물었고, 고른 것.
func _on_offer_answered(wants_lesson: bool) -> void:
	Records.event("튜토리얼 물음", _info.character_name(), -1.0, -1, {"고른 것": "튜토리얼" if wants_lesson else "바로 시작"})


func _on_state_changed(state: GameFlow.GameState) -> void:
	if state == GameFlow.GameState.PLAYING and _info != null and _info.kind == RunInfo.Kind.TRIAL:
		_played_after = true


## 체험을 마치고 연 화면으로 돌아간다.
func _on_trial_left() -> void:
	if _trial_since < 0.0:
		return
	var reached: String = "새 판까지" if _played_after else "튜토리얼까지"
	if not _step.is_empty():
		reached = "튜토리얼 도중"
		_close_step("나감")
	elif director.skipped:
		reached = "건너뜀"
	Records.event("체험 끝", _info.character_name(), Records.now() - _trial_since, -1, {"어디까지": reached})
	_trial_since = -1.0
	_played_after = false

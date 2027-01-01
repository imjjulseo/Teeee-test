class_name RunReport
extends RefCounted
## 판 하나의 계산 값 모음 (docs/playtest_plan.md 1장 · 4-2장): 갈래마다 RunTrace 하나가 재고, 여기서 한 줄로 모은다.
## 게임 중에는 RunRecorder가, 지난 판을 되살려 새로 잴 때는 tools/replay_run.gd가 쓴다.

var _traces: Array[RunTrace] = [
	TimeTrace.new(), ScoreTrace.new(), MatchTrace.new(), RecipeTrace.new(), MoveTrace.new(), CoinTrace.new(), AbilityTrace.new(),
]
var _session: GameSession
var _sampled_until: float = 0.0


## 첫 이동 전에 부른다.
func watch(session: GameSession, config: RecordConfig) -> void:
	_session = session
	for trace: RunTrace in _traces:
		trace.watch(session, config)


## 판이 흐르는 프레임마다.
func sample() -> void:
	var passed: float = _session.stats.play_time - _sampled_until
	if passed <= 0.0:
		return
	_sampled_until = _session.stats.play_time
	for trace: RunTrace in _traces:
		trace.sample(passed)


func columns() -> Dictionary:
	sample()
	var row: Dictionary = {}
	for trace: RunTrace in _traces:
		trace.fill(row)
	return row

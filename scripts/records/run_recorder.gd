class_name RunRecorder
extends Node
## 판 기록 (docs/playtest_plan.md 0장 · 1장, E73): 판이 끝날 때마다 "판" 탭에 한 줄 (조작 전체 + 시드 + RunReport의 계산 값 +
## 판 밖에서 본 것: 스와이프 · 멈춤 · 부활 · 프레임). 실전과 체험의 새 판만 적고, 첫 이동을 하지 않은 판은 적지 않는다.
## 판을 바꾸지 않고 main.tscn에서 이어진 signal만 듣는다. 기록을 모으지 않는 빌드에서는 아무 일도 하지 않는다.

const KIND_NAMES: Dictionary[int, String] = {RunInfo.Kind.REAL: "실전", RunInfo.Kind.TRIAL: "체험"}
## 부활 창에서 고른 것을 시트에 적는 이름.
const REVIVE_CHOICES: Dictionary[int, String] = {RevivePanel.Choice.DIAMONDS: "다이아", RevivePanel.Choice.AD: "광고", RevivePanel.Choice.END: "끝내기"}
const FINISHED: String = "결과"
const LEFT: String = "나감"
const RESTARTED: String = "다시 시작"
const CUT_OFF: String = "끊김"
## 지난 판이 끝난 때 (Records.mark).
const RUN_END: String = "판 끝"
## 조작을 나눠 적는 칸 수.
const INPUT_CELLS: int = 3

var _info: RunInfo
var _report: RunReport
var _state: GameFlow.GameState = GameFlow.GameState.WAITING
var _since_last_run: float = -1.0
var _swipes: int = 0
var _taps: int = 0
var _short_swipes: int = 0
var _pauses: int = 0
var _paused_time: float = 0.0
var _revive_offers: int = 0
var _revive_choices: PackedStringArray = PackedStringArray()
var _score_at_revive: int = -1
var _frames: int = 0
var _frame_time: float = 0.0
var _hitches: int = 0


## 화면을 떠난다. 체험의 마지막 판은 RESULT를 알리기 전에 화면부터 바뀌므로, 시간이 다 된 판이면 끝까지 한 것이다.
func _exit_tree() -> void:
	var timed_out: bool = _info != null and _info.session.phase == GameSession.Phase.TIMED_OUT and _state == GameFlow.GameState.PLAYING
	_close(FINISHED if timed_out else CUT_OFF)


## 새 판이 깔렸다. 앞 판이 끝나지 않았으면 다시 시작한 것이다.
func _on_run_started(info: RunInfo) -> void:
	_close(RESTARTED)
	if not Records.is_on() or not info.is_free_play():
		return
	_info = info
	_report = RunReport.new()
	_report.watch(info.session, Records.settings())
	_state = GameFlow.GameState.WAITING
	_since_last_run = -1.0
	_swipes = 0
	_taps = 0
	_short_swipes = 0
	_pauses = 0
	_paused_time = 0.0
	_revive_offers = 0
	_revive_choices.clear()
	_score_at_revive = -1
	_frames = 0
	_frame_time = 0.0
	_hitches = 0


func _process(delta: float) -> void:
	if _info == null:
		return
	if _state == GameFlow.GameState.PAUSED:
		_paused_time += delta
	elif _state == GameFlow.GameState.PLAYING:
		_report.sample()
		_frames += 1
		_frame_time += delta
		_hitches += 1 if delta > Records.settings().hitch_seconds else 0


func _on_state_changed(state: GameFlow.GameState) -> void:
	if _info == null:
		return
	var before: GameFlow.GameState = _state
	_state = state
	Records.hold(state == GameFlow.GameState.PLAYING)
	match state:
		GameFlow.GameState.PLAYING:
			if before == GameFlow.GameState.WAITING:
				_begin()
			elif before == GameFlow.GameState.REVIVE:
				_score_at_revive = _info.session.score
		GameFlow.GameState.PAUSED:
			_note_pause()
		GameFlow.GameState.RESULT:
			_close(FINISHED)
		GameFlow.GameState.ABANDONED:
			_close(LEFT)


## 첫 이동: 여기부터 한 판으로 센다.
func _begin() -> void:
	_since_last_run = Records.since(RUN_END)
	if _info.kind == RunInfo.Kind.REAL:
		Records.me().games += 1


func _note_pause() -> void:
	_pauses += 1
	if not _has_started():
		return
	var session: GameSession = _info.session
	Records.event("일시정지", _info.character_name(), session.stats.play_time, _pauses, {
		"점수": session.score, "남은 시간": session.remaining_time(), "최고 기록까지": maxi(_info.best - session.score, 0)})
	Records.send_now()


func _has_started() -> bool:
	return _info.session.stats.moves + _info.session.stats.blocked_moves > 0


## 판을 닫고 한 줄을 적는다.
func _close(end: String) -> void:
	if _info == null:
		return
	Records.hold(false)
	if _has_started() and Records.is_on():
		_write(end)
	_info = null
	_report = null


func _write(end: String) -> void:
	var session: GameSession = _info.session
	if _info.kind == RunInfo.Kind.REAL:
		Records.me().play_seconds += session.stats.play_time
	var row: Dictionary = {
		"레벨": _info.level,
		"종류": KIND_NAMES[_info.kind],
		"끝": end,
		"캐릭터": _info.character_name(),
		"점수": session.score,
		"그전 최고 기록": _info.best,
		"그전 캐릭터 최고": _info.character_best,
		"지난 판 뒤 초": RunTrace.seconds(_since_last_run),
	}
	row.merge(_report.columns())
	row.merge(_outside_columns())
	row.merge(_replay_columns())
	Records.add(Records.RUNS, row)
	if _info.kind == RunInfo.Kind.REAL and end == FINISHED:
		_note_in_diary(row)
	Records.mark(RUN_END)
	Records.send_now()


## 설문이 나중에 보여 줄 수 있게 일지에도 적는다.
func _note_in_diary(row: Dictionary) -> void:
	var run: PlayDiary.Run = PlayDiary.Run.new()
	run.day = Records.today()
	run.character = _info.character.id if _info.character != null else ProgressStore.BASIC_ID
	run.score = _info.session.score
	run.seconds = _info.session.stats.play_time
	run.reversed = int(row.get(MoveTrace.REVERSED, 0))
	Records.my_diary().note_run(run)


## 세션 밖에서 본 것: 손가락 · 멈춤 · 부활 · 프레임.
func _outside_columns() -> Dictionary:
	return {
		"스와이프": _swipes,
		"옆 칸 누르기": _taps,
		"짧아서 무시된 밀기": _short_swipes,
		"멈춘 수": _pauses,
		"멈춘 초": RunTrace.seconds(_paused_time),
		"부활 제안": _revive_offers,
		"부활에서 고른 것": " / ".join(_revive_choices),
		"부활 뒤 점수": _info.session.score - _score_at_revive if _score_at_revive >= 0 else "",
		"평균 프레임": roundi(_frames / _frame_time) if _frame_time > 0.0 else "",
		"끊긴 프레임": _hitches,
	}


## 판을 되살리는 데 필요한 것 (tools/replay_run.gd). 시드는 숫자로 읽혀 끝자리가 바뀌지 않게 글자를 붙인다.
func _replay_columns() -> Dictionary:
	var session: GameSession = _info.session
	var columns: Dictionary = {
		"캐릭터 id": String(_info.character.id) if _info.character != null else "",
		"보드 단계": _info.board_stage,
		"색 수": session.get_config().color_count,
		"제한시간": session.get_config().game_duration,
		"시드": "s%d" % session.base_seed,
		"조작 수": session.inputs.entries.size(),
	}
	var text: String = session.inputs.encode()
	var size: int = Records.settings().cell_chars
	for i: int in INPUT_CELLS:
		columns["조작 %d" % (i + 1)] = text.substr(i * size, size)
	return columns


# --- main.tscn에서 연결 ---------------------------------------------------------

func _on_swiped() -> void:
	_swipes += 1


func _on_swipe_fell_short() -> void:
	_short_swipes += 1


func _on_cell_tapped(cell: Vector2i) -> void:
	if _info != null and Board.direction_from(_info.session.board.player_pos, cell) != Vector2i.ZERO:
		_taps += 1


func _on_revive_offered(_score: int, _cost: int, _diamonds: int, _seconds: float, _ads_ready: bool) -> void:
	_revive_offers += 1
	_revive_choices.append("시간 지남")  # 아무것도 고르지 않으면 이대로 남는다


func _on_revive_chosen(choice: RevivePanel.Choice) -> void:
	if not _revive_choices.is_empty():
		_revive_choices[_revive_choices.size() - 1] = REVIVE_CHOICES[choice]

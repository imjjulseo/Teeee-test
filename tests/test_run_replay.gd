extends "res://tests/framework/test_case.gd"
## 조작 기록 (E73): 시드와 조작 목록만으로 판이 그대로 되살아나는지, 글자로 줄였다 펴도 같은지.

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## 봇이 노는 시간 (길게 45초로도 확인했다, 2027-01-01. 자주 도는 테스트라 짧게).
const PLAY_SECONDS: float = 12.0

var _replay: RunReplay = RunReplay.new()


func test_input_log_survives_encoding() -> void:
	var inputs: InputLog = InputLog.new()
	inputs.add(InputLog.Kind.MOVE, 0.0, Vector2i.LEFT, 0)
	inputs.add(InputLog.Kind.HOLD, 0.0, Vector2i.DOWN, 1)
	inputs.add(InputLog.Kind.RELEASE, 1.234567)
	inputs.add(InputLog.Kind.LONG_PRESS, 1.234567)
	inputs.add(InputLog.Kind.MOVE, 75.5, Vector2i.RIGHT, 1)
	inputs.add(InputLog.Kind.REVIVE, 60.000001)
	var text: String = inputs.encode()
	assert_eq(text.substr(0, 4), "C0N0", "one capital letter per input, then the gap in base 36")
	var back: InputLog = InputLog.decode(text.substr(0, text.rfind("V")))
	assert_eq(back.entries.size(), 5)
	assert_eq([back.entries[1].kind, back.entries[1].dir, back.entries[1].hand], [InputLog.Kind.HOLD, Vector2i.DOWN, 1])
	assert_eq(back.entries[2].at, 1234567, "microseconds survive")
	assert_eq([back.entries[4].dir, back.entries[4].hand, back.entries[4].at], [Vector2i.RIGHT, 1, 75500000])


## 모든 캐릭터: 들쭉날쭉한 프레임으로 논 판을 기록만으로 60fps로 되살리면 점수 · 매치 · 판의 색까지 같다.
func test_every_character_replays_to_the_same_board() -> void:
	var inputs: int = 0
	var matches: int = 0
	for i: int in _replay.roster.characters.size():
		var character: CharacterData = _replay.roster.characters[i]
		var row: Dictionary = _row_of(character, 1000 + i)
		var session: GameSession = _replay.session_of(row)
		_play(session, 7 * i + 1)
		row["판 길이 초"] = session.stats.play_time
		row["조작 1"] = session.inputs.encode()
		inputs += session.inputs.entries.size()
		var again: GameSession = _replay.run(row)
		assert_eq(_summary(again), _summary(session), character.display_name)
		matches += session.stats.matches
	assert_true(inputs > 32 * 40, "%d inputs" % inputs)
	assert_true(matches > 32 * 2, "the bot really played: %d matches" % matches)


## 부활한 판은 0초에 닿은 순간에 이어 간다.
func test_a_revived_run_replays() -> void:
	var row: Dictionary = _row_of(_replay.roster.characters[0], 77)
	row["제한시간"] = 6.0
	var session: GameSession = _replay.session_of(row)
	session.request_move(Vector2i.UP)
	while session.is_running():
		session.advance(0.031)
	session.revive(session.get_config().revive_time)
	session.request_move(Vector2i.LEFT)
	while session.is_running():
		session.advance(0.017)
	row["끝"] = RunRecorder.FINISHED
	row["조작 1"] = session.inputs.encode()
	assert_eq(_summary(_replay.run(row)), _summary(session))


## 지난 판에서 다시 잰 값이 그때 잰 값과 같다.
func test_replay_measures_the_same_values() -> void:
	var row: Dictionary = _row_of(_replay.roster.find(&"clock"), 4242)
	var session: GameSession = _replay.session_of(row)
	var report: RunReport = RunReport.new()
	report.watch(session, _replay.record_config)
	_play(session, 5, report)
	row["조작 1"] = session.inputs.encode()
	var measured: Dictionary = report.columns()
	row["판 길이 초"] = session.stats.play_time
	var again: Dictionary = _replay.columns_of(row)
	assert_eq(again.keys(), measured.keys())
	for key: String in measured:
		if key != "10초 아래로 버틴 초":  # 프레임으로 재는 값은 조금 다를 수 있다
			assert_eq(str(again[key]), str(measured[key]), key)


func _row_of(character: CharacterData, board_seed: int) -> Dictionary:
	return {"시드": "s%d" % board_seed, "캐릭터 id": String(character.id), "보드 단계": 3, "색 수": 4, "제한시간": 60.0, "끝": RunRecorder.LEFT}


## 매치를 찾아 움직이는 봇: 가끔 엉뚱하게 움직이고, 누르고 있기와 꾹 누르기도 한다.
func _play(session: GameSession, bot_seed: int, report: RunReport = null) -> void:
	var bot: RandomNumberGenerator = RandomNumberGenerator.new()
	bot.seed = bot_seed
	var path: Array[Vector2i] = []
	var wait: float = 0.0
	while session.phase != GameSession.Phase.TIMED_OUT and session.stats.play_time < PLAY_SECONDS:
		var frame: float = bot.randf_range(0.004, 0.05)
		wait -= frame
		if wait <= 0.0:
			wait = bot.randf_range(0.08, 0.2)
			_act(session, bot, path)
		session.advance(frame)
		if report != null:
			report.sample()


func _act(session: GameSession, bot: RandomNumberGenerator, path: Array[Vector2i]) -> void:
	var roll: float = bot.randf()
	if roll < 0.04:
		session.hold_direction(DIRECTIONS[bot.randi_range(0, 3)], 0)
	elif roll < 0.1:
		session.release_hold()
	elif roll < 0.12:
		session.long_press()
	else:
		if path.is_empty() and bot.randf() < 0.8:
			var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, 4, 500)
			if plan != null:
				path.assign(plan.path)
		var dir: Vector2i = path.pop_front() if not path.is_empty() else DIRECTIONS[bot.randi_range(0, 3)]
		session.request_move(dir, bot.randi_range(0, 1) if session.board.player_count() > 1 else 0)


func _summary(session: GameSession) -> String:
	var colors: String = ""
	for pos: Vector2i in session.board.all_positions():
		colors += str(session.board.get_color(pos))
	return "점수 %d 매치 %d 이동 %d 족보 %d 발동 %d 코인 %d 초 %.4f 판 %s" % [session.score, session.stats.matches, session.stats.moves,
		session.stats.recipes_completed, session.stats.ability_triggers, session.collected_coins(), session.stats.play_time, colors]

extends "res://tests/smoke/smoke_base.gd"
## 테스트 기록 (E73): 실제 화면을 지나며 쌓은 줄이 받는 쪽(record_server.gd)에 그대로 닿는지. 모드:
## - run    : 실전 한 판 → "판" · "레벨" · "장부" 줄, 그 줄만으로 되살린 판의 점수가 같다, 결과 화면에서 누른 버튼
## - menus  : 홈(가운데 캐릭터 · 덜 밀기) → 캐릭터(넘기기 · 누르기 · 장착) → 상점(충전 탭 · 준비 중 묶음 · 뽑기) → 홈. 첫 보내기는 실패시켜 다시 보내는지
## - ends   : 판 도중 다시 시작 → 나가기: "다시 시작"과 "나감" 줄, 일시정지 사건
## - lesson : 캐릭터 화면의 체험 → 건너뛰기 → 체험 시작 / 튜토리얼 단계 / 체험 끝, 다시 체험 → 튜토리얼 뒤 새 판 → "체험" 줄

const RecordServer = preload("res://tests/smoke/record_server.gd")
const FOLDER: String = "user://smoke_records"
const MOVE_GAP: float = 0.12

var _server: RecordServer = RecordServer.new()
var _service: Records
var _wait: float = 0.0
var _path: Array[Vector2i] = []
var _score: int = 0
var _swiped: bool = false
var _checked_on: bool = false
var _pos: Vector2 = Vector2.ZERO
var _user_queue_before: PackedByteArray = PackedByteArray()


func _setup() -> void:
	_user_queue_before = _read_bytes(Records.DEFAULT_FOLDER.path_join(RecordQueue.FILE_NAME))
	expect(_server.start(), "local receiving server")
	_clear_folder()
	var progress: ProgressStore = ProgressStore.new()
	progress.unlock(&"clock")
	match mode:
		"run":
			config.game_duration = 4.0
			config.initial_seed = 7
			CharacterStore.new().select(&"clock")
		"menus":
			progress.add_currency(500, 0)
			_server.refuse_next = 1
		"lesson":
			config.game_duration = 1.5
		"ends":
			auto_resume = false
		_:
			fail("unknown mode " + mode)
	Records.url_override = _server.url()
	Records.folder_override = FOLDER
	_service = root.get_node("RecordService") as Records
	_service.config.send_interval = 0.5
	_service.config.retry_start = 0.5
	change_scene_to_file({"run": "res://scenes/main.tscn", "ends": "res://scenes/main.tscn", "menus": "res://scenes/main_menu.tscn"}.get(mode, "res://scenes/character_select.tscn"))


func _tick() -> void:
	_server.poll()
	if not _checked_on:
		_checked_on = true
		expect(Records.is_on(), "records are on with an address")
	match mode:
		"run":
			_tick_run()
		"menus":
			_tick_menus()
		"ends":
			_tick_ends()
		"lesson":
			_tick_lesson()


# --- 받은 줄 --------------------------------------------------------------------

func _rows(tab: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in _server.rows:
		if entry["tab"] == tab:
			found.append(entry["row"])
	return found


func _events(kind: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in _rows(Records.EVENTS):
		if row["사건"] == kind:
			found.append(row)
	return found


## 그 사건의 대상을 차례로 "가 / 나 / 다".
func _targets(kind: String) -> String:
	var found: PackedStringArray = PackedStringArray()
	for row: Dictionary in _events(kind):
		found.append(row["대상"])
	return " / ".join(found)


## 줄 번호가 1부터 빠짐없이 한 번씩.
func _numbers_are_complete() -> bool:
	for i: int in _server.rows.size():
		if int(_server.rows[i]["row"]["줄"]) != i + 1:
			return false
	return not _server.rows.is_empty()


func _finish_records() -> void:
	expect(_numbers_are_complete(), "every row arrived once, in order (%d rows, %d posts)" % [_server.rows.size(), _server.posts])
	var kinds: Dictionary = {}
	for row: Dictionary in _rows(Records.EVENTS):
		kinds["%s/%s %s %s %s" % [row["화면"], row["사건"], row["대상"], row["걸린 초"], row["자세히"]]] = true
	print("  rows " + str(kinds.keys()).left(3500))
	expect(_rows(Records.LEDGER).all(func(row: Dictionary) -> bool: return row["이유"] != WalletLedger.NO_REASON), "every change of the wallet has a reason")
	_service.free()
	_server.stop()
	Records.url_override = ""
	Records.folder_override = ""
	_clear_folder()
	expect(_read_bytes(Records.DEFAULT_FOLDER.path_join(RecordQueue.FILE_NAME)) == _user_queue_before, "the user's own records were not touched")
	finish()


func _clear_folder() -> void:
	for file_name: String in [RecordQueue.FILE_NAME, RecordIdentity.FILE_NAME]:
		_remove(FOLDER.path_join(file_name))


# --- run ----------------------------------------------------------------------

func _tick_run() -> void:
	match step:
		0:
			if playing(0.4):
				touch(Vector2(300.0, 1500.0), true)  # 너무 짧은 밀기
				drag(Vector2(325.0, 1500.0))
				touch(Vector2(325.0, 1500.0), false)
				next_step()
		1:
			if flow().state == S.RESULT:
				_score = session().score
				next_step()
			elif flow().state == S.PLAYING or flow().state == S.WAITING:
				_play()
		2:
			if step_time > 1.2 and not _rows(Records.RUNS).is_empty():
				_check_run(_rows(Records.RUNS)[0])
				click_control(node("ResultPanel/%MainMenuButton"))
				next_step()
		3:
			if in_scene("MainMenu", 1.5) and not _events("결과 화면").is_empty() and _targets("화면") == "게임":
				expect(_targets("결과 화면") == "홈으로", "the button pressed on the result screen")
				var reasons: Array = _rows(Records.LEDGER).map(func(row: Dictionary) -> String: return row["이유"])
				expect(reasons == [WalletLedger.RUN, WalletLedger.TEST_GIFT], "coins of the run, then the gift for testers: %s" % [reasons])
				_finish_records()


func _play() -> void:
	_wait -= root.get_process_delta_time()
	if _wait > 0.0:
		return
	_wait = MOVE_GAP
	if not _swiped and session().stats.moves > 3:
		_swiped = true
		touch(Vector2(800.0, 1500.0), true)
		drag(Vector2(880.0, 1500.0))
		touch(Vector2(880.0, 1500.0), false)
		_path.clear()
		return
	if _path.is_empty():
		var plan: MatchPlanner.Plan = MatchPlanner.best(session().board, 5, 3000)
		if plan != null:
			_path.assign(plan.path)
	flow().request_move(_path.pop_front() if not _path.is_empty() else Vector2i.LEFT)


func _check_run(row: Dictionary) -> void:
	expect(_rows(Records.RUNS).size() == 1, "one row for one game")
	expect([row["종류"], row["끝"], row["캐릭터"], int(row["점수"])] == ["실전", "결과", "전자레인지", _score], "real game, finished, character, score %d" % _score)
	expect(int(row["판 번호"]) == 1 and int(row["접속"]) == 1, "first game of the first session")
	expect(int(row["스와이프"]) == 1 and int(row["짧아서 무시된 밀기"]) == 1, "one swipe, one that fell short (%s, %s)" % [row["스와이프"], row["짧아서 무시된 밀기"]])
	expect(int(row["매치"]) > 0 and int(row["이동"]) > 3, "%s matches in %s moves" % [row["매치"], row["이동"]])
	var replayed: GameSession = RunReplay.new().run(row)
	expect(replayed.score == _score and replayed.stats.matches == int(row["매치"]) and absf(replayed.stats.play_time - float(row["판 길이 초"])) < 0.01,
		"the row alone rebuilds the game (%d points, %d matches, %.2f s)" % [replayed.score, replayed.stats.matches, replayed.stats.play_time])
	print("  columns %d: %s" % [row.size(), str(row).left(2600)])


# --- ends ---------------------------------------------------------------------

func _tick_ends() -> void:
	match step:
		0, 2:
			if playing(0.5):
				if session().stats.moves < 4:
					_play()
				else:
					press_key(KEY_ESCAPE)
					next_step()
		1:
			if step_time > 0.6:
				click_control(node("PauseOverlay/%RestartButton"))
				next_step()
		3:
			if step_time > 0.6:
				click_control(node("PauseOverlay/%MainMenuButton"))
				next_step()
		4:
			if in_scene("MainMenu", 1.5) and _rows(Records.RUNS).size() == 2:
				var runs: Array[Dictionary] = _rows(Records.RUNS)
				expect(runs[0]["끝"] == "다시 시작" and runs[1]["끝"] == "나감", "how they ended (%s, %s)" % [runs[0]["끝"], runs[1]["끝"]])
				expect(int(runs[0]["판 번호"]) == 1 and int(runs[1]["판 번호"]) == 2, "two games")
				expect(int(runs[1]["멈춘 수"]) == 1 and float(runs[1]["멈춘 초"]) > 0.3 and float(runs[1]["지난 판 뒤 초"]) > 0.0, "paused once, time since the last game")
				expect(_events("일시정지").size() == 2 and "남은 시간=" in _events("일시정지")[0]["자세히"], "pause events")
				_finish_records()


# --- menus --------------------------------------------------------------------

func _tick_menus() -> void:
	match step:
		0:
			if in_scene("MainMenu", 0.6):
				click_control(node("%StartSlot"))
				click_control(node("%BottomNav/%BlockGesture"))
				_pos = (node("%BottomNav/%BlockGesture") as Control).get_global_rect().get_center()
				touch(_pos, true)
				next_step()
		1:
			if step_time > 0.05:
				drag(_pos + Vector2.UP * 40.0)
				touch(_pos + Vector2.UP * 40.0, false)
				next_step()
		2:
			if step_time > 0.5:
				click_control(node("%BottomNav/%CharactersButton"))
				next_step()
		3:
			if in_scene("CharacterSelect", 1.3):  # 첫 캐릭터에서 멈춤
				(_carousel()).go_to(1)
				next_step()
		4:
			if step_time > 0.6:
				click_control(_carousel().current_page().get_node("%ShowButton"))
				next_step()
		5:
			if step_time > 0.8:
				_carousel().go_to(2)
				next_step()
		6:
			if step_time > 0.5:
				click_control(node("%BottomNav/%ShopButton"))
				next_step()
		7:
			if in_scene("Shop", 0.6):
				click_control(node("%ChargeTab"))
				next_step()
		8:
			if step_time > 0.5:
				click_control(_diamond_card().price_button())
				next_step()
		9:
			if step_time > 0.4:
				click_control(node("%GachaTab"))
				next_step()
		10:
			if step_time > 0.4:
				click_control(node("%DeliveryBox"))
				next_step()
		11:
			if step_time > 0.6:
				push_cutter()
				next_step()
		12:
			if step_time > 3.0 and not (node("%Reveal/%OkButton") as Button).disabled:
				click_control(node("%Reveal/%OkButton"))
				next_step()
		13:
			if step_time > 0.5:
				click_control(node("%PullButton"))  # 코인이 모자라다
				next_step()
		14:
			if step_time > 0.5:
				change_scene_to_file("res://scenes/main_menu.tscn")
				next_step()
		15:
			if in_scene("MainMenu", 1.5):
				_check_menus()


func _carousel() -> CharacterCarousel:
	return (current_scene as CharacterSelect).carousel()


func _diamond_card() -> CurrencyCard:
	return node("%ChargePage/%DiamondGrid").get_child(0) as CurrencyCard


func _check_menus() -> void:
	expect(_events("접속").size() == 1, "one session")
	expect(_events("가운데 캐릭터 누름").size() == 1 and _events("홈 버튼 누르기만").size() == 1 and _events("홈 버튼 덜 밂").size() == 1, "taps and half swipes on the home screen")
	expect(_targets("화면") == "홈 / 캐릭터 / 상점", "screens in order (%s)" % _targets("화면"))
	var looks: Array[Dictionary] = _events("캐릭터 봄")
	expect(looks.size() >= 2 and looks.any(func(row: Dictionary) -> bool: return int(row["수"]) == 1), "characters looked at, one of them touched")
	expect(looks.all(func(row: Dictionary) -> bool: return row["화면"] == "캐릭터"), "looks belong to the character screen")
	expect(_targets("상점 탭") == "뽑기 / 충전 / 뽑기", "shop tabs (%s)" % _targets("상점 탭"))
	expect(_events("묶음 누름").size() == 1 and _targets("묶음 누름").begins_with("다이아"), "a pack that is not for sale yet")
	expect(_events("뽑기").size() == 1 and _events("캐릭터 얻음").size() + _rows(Records.LEDGER).size() >= 2, "one pull")
	expect(_rows(Records.LEDGER).any(func(row: Dictionary) -> bool: return row["이유"] == WalletLedger.PULL and int(row["얼마"]) == -500), "500 coins spent in the ledger")
	expect(_targets("부족 알림") == "뽑기", "not enough coins")
	expect(_server.posts >= 2, "the first post failed and was sent again")
	_finish_records()


# --- lesson -------------------------------------------------------------------

func _tick_lesson() -> void:
	match step:
		0:
			if in_scene("CharacterSelect", 0.8):
				_carousel().go_to(2, false)
				next_step()
		1:
			if step_time > 0.3:
				click_control(_carousel().current_page().get_node("%LessonButton"))
				next_step()
		2:
			if in_scene("Main", 1.0):
				click_control((node("SpotlightOverlay") as SpotlightOverlay).next_control())
				next_step()
		3:
			if step_time > 0.6:
				click_control(node("SpotlightOverlay/%SkipButton"))
				next_step()
		4:
			if in_scene("CharacterSelect", 1.5):
				expect(_events("체험 시작").size() == 1 and "어디서=캐릭터" in _events("체험 시작")[0]["자세히"], "trial opened from the character screen")
				expect(_events("튜토리얼 단계").size() == 2, "two steps before skipping (%s)" % _targets("튜토리얼 단계"))
				expect(_events("튜토리얼 건너뜀").size() == 1, "skipped")
				expect(_events("체험 끝").size() == 1 and "건너뜀" in _events("체험 끝")[0]["자세히"], "how far the trial went (%s)" % [_events("체험 끝")])
				expect(_rows(Records.RUNS).is_empty(), "no game row for a tutorial board")
				click_control(_carousel().current_page().get_node("%LessonButton"))
				next_step()
		5:
			if in_scene("Main", 1.0):
				(node("Tutorial") as TutorialDirector).step_index = 999  # 마지막 단계까지 한 것으로
				(node("Tutorial") as TutorialDirector).finish_step()
				next_step()
		6:
			if current_scene.name == "CharacterSelect":
				next_step()
			elif flow() != null and controller.is_trial() and not controller.is_lesson():
				_play()
		7:
			if step_time > 1.5:
				expect(_rows(Records.RUNS).size() == 1 and _rows(Records.RUNS)[0]["종류"] == "체험" and _rows(Records.RUNS)[0]["끝"] == "결과", "the game after the tutorial is a trial game")
				expect("새 판까지" in _events("체험 끝")[1]["자세히"], "the trial went on to a new game (%s)" % _events("체험 끝")[1]["자세히"])
				expect(int(_rows(Records.RUNS)[0]["판 번호"]) == 0, "trial games are not counted")
				_finish_records()

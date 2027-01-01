extends "res://tests/smoke/smoke_base.gd"
## 설문 (E74): 정해진 때에 뜨는지, 모든 종류의 문항을 눌러 답할 수 있는지, 답이 받는 쪽에 그대로 닿는지. 모드:
## - start : 처음 여는 앱 → 시작 알림(닫기 없음, 다이아 100개) → 두 문항 → 인트로를 눌러 홈으로, 홈에서는 뜨지 않음
## - first / mid / last : 일지를 채워 두고 홈을 연다 → 첫인상 / 중간 / 마무리를 이어지는 질문까지 끝낸다. 문항마다 그림을 찍는다
## - close : 닫기 → 같은 접속에는 다시 뜨지 않음 → 다음 접속에 남은 문항부터 → 또 닫으면 끝
## - keyboard : 글을 쓰는 문항에서 키보드가 올라와도 쓰는 칸과 버튼이 보인다

const RecordServer = preload("res://tests/smoke/record_server.gd")
const Walker = preload("res://tests/smoke/survey_walker.gd")
## 노치와 아래 내비게이션 줄이 있는 폰 (왼쪽, 위, 오른쪽, 아래).
const NOTCH: Vector4 = Vector4(0, 135, 0, 60)
const FOLDER: String = "user://smoke_survey"
const TODAY: String = "2027-01-12"

var _server: RecordServer = RecordServer.new()
var _service: Records
var _walker: Walker
var _revealed: bool = false
var _moment: float = 0.0
var _diary: PlayDiary


func _setup() -> void:
	expect(_server.start(), "local receiving server")
	_clear_folder()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	Records.url_override = _server.url()
	Records.folder_override = FOLDER
	Records.today_override = TODAY
	_service = root.get_node("RecordService") as Records
	_service.config.send_interval = 0.4
	if mode in ["last", "keyboard"]:
		SafeArea.debug_insets = NOTCH
	if mode == "start":
		SaveData.reset_progress()
		change_scene_to_file("res://scenes/intro.tscn")
		return
	var progress: ProgressStore = ProgressStore.new()
	progress.coins = 320
	for id: StringName in [&"gardener", &"clock", &"fever", &"twins", &"navigator"]:
		progress.unlock(id)
	CharacterStore.new().select(&"gardener")
	BestScoreStore.new().submit(8420)
	_fill_diary()
	if mode in ["last", "keyboard"]:
		SheetNotes.new(FOLDER).update({"ok": true, "settings": {SheetNotes.LAST_DAY: TODAY}, "questions": {}})
	if mode == "mid":
		SurveyLog.new(FOLDER).note_done("첫인상")
	change_scene_to_file("res://scenes/main_menu.tscn")


func _fill_diary() -> void:
	_diary = PlayDiary.new(FOLDER)
	_diary.note_tutorial(250.0, false)
	var counts: Dictionary = {"first": [0, 0, 3], "close": [0, 0, 3], "mid": [9, 7, 4], "last": [9, 8, 1], "keyboard": [9, 8, 1]}
	var players: Array[StringName] = [&"basic", &"clock", &"gardener", &"gardener"]
	var made: int = 0
	for day: int in 3:
		var date: String = SurveyFacts.shift_day(TODAY, day - 3 if mode != "first" else day - 2)
		if counts[mode][day] > 0:
			_diary.note_day(date)
		for i: int in counts[mode][day]:
			var run: PlayDiary.Run = PlayDiary.Run.new()
			run.day = date
			run.character = players[mini(made, 3)]
			run.score = 3000 + made * 300
			run.seconds = 95.0 + made
			run.reversed = 6
			_diary.note_run(run)
			made += 1
	if mode != "first":
		for i: int in 12:
			_diary.note_puzzle(_service_puzzle())
		_diary.note_diamonds(WalletLedger.REVIVE)


func _service_puzzle() -> String:
	return (load("res://resources/puzzles.tres") as PuzzleBook).menu_boards()[2].id


func _tick() -> void:
	_server.poll()
	match mode:
		"start":
			_tick_start()
		"first", "mid", "last":
			_tick_whole()
		"close":
			_tick_close()
		"keyboard":
			_tick_keyboard()
		_:
			fail("unknown mode " + mode)
			finish()


func _host() -> SurveyHost:
	return current_scene.get_node("%SurveyHost") as SurveyHost


func _window() -> SurveyWindow:
	return _host().get_node("%Window") as SurveyWindow


# --- 공통: 문항 하나씩 지나가기 ----------------------------------------------------

## 창이 닫힐 때까지 문항마다 (그림 → 답 → 다음). 끝나면 true.
func _walk(shot_prefix: String) -> bool:
	_moment += 1.0
	if int(_moment) % 4 != 0:  # 누른 것이 그려질 틈
		if int(_moment) % 4 == 2:
			_walker.reveal_next()
		return false
	if _walker.press_next():
		step_time = 0.0
		return false
	if _walker.question() == null:
		return true
	if not _revealed:
		_revealed = true
		_expect_fits()
		shot("%s_%02d" % [shot_prefix, _walker.asked.size() + 1])
		return false
	_revealed = false
	_walker.plan()
	return false


## 창이 화면 안에 있고, 버튼이 가려지지 않는다.
func _expect_fits() -> void:
	var notch: Vector4 = SafeArea.debug_insets
	var screen: Rect2 = root.get_visible_rect().grow_individual(-notch.x, -notch.y, -notch.z, -notch.w)
	var frame: Rect2 = (_window().get_node("%Window") as Control).get_global_rect()
	if not screen.encloses(frame):
		fail("the window leaves the screen at %s (%s)" % [_walker.question().id, frame])
	var wide: float = (_window().get_node("%Scroll") as Control).size.x
	var content: float = (_window().get_node("%Scroll").get_child(0) as Control).get_combined_minimum_size().x
	if content > wide + 1.0:
		fail("%s is wider than the window (%d > %d)" % [_walker.question().id, content, wide])


func _survey_rows() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in _server.rows:
		if entry["tab"] == SurveyRun.TAB:
			found.append(entry["row"])
	return found


func _print_rows() -> void:
	for row: Dictionary in _survey_rows():
		print("  row %s | %s | %s | %s | %s | %s | %s" % [row["문항"], row["질문"], row["답"], row["점수"], row["쓴 글"], row["넘어감"], row["보여 준 기록"]])


func _finish_survey() -> void:
	_service.free()
	_server.stop()
	Records.url_override = ""
	Records.folder_override = ""
	Records.today_override = ""
	KeyboardRoom.debug_height = 0.0
	_clear_folder()
	finish()


func _clear_folder() -> void:
	for file_name: String in [RecordQueue.FILE_NAME, RecordIdentity.FILE_NAME, PlayDiary.FILE_NAME, SurveyLog.FILE_NAME, SheetNotes.FILE_NAME]:
		_remove(FOLDER.path_join(file_name))


# --- start --------------------------------------------------------------------

func _tick_start() -> void:
	match step:
		0:
			if in_scene("Intro") and step_time > 0.8:
				expect(_host().is_open(), "the start notice opens over the intro")
				expect(not (_window().get_node("%CloseButton") as Control).visible, "it cannot be closed")
				expect(ProgressStore.new().diamonds == 100, "100 diamonds")
				expect(not TutorialStore.new().done, "the gift does not skip the tutorial")
				shot("survey_start_01")
				click_control(_window().get_node("%NextButton"))
				_walker = Walker.new(self, _window())
				_walker.answers = {"시작 2": ""}
				next_step()
		1:
			if _walk("survey_start_q"):
				expect(" / ".join(_walker.asked) == "시작 1 / 시작 2", "both questions: " + " / ".join(_walker.asked))
				next_step()
		2:
			if step_time > 0.3:
				click_control(current_scene.get_node("TapArea"))
				next_step()
		3:
			if in_scene("MainMenu") and step_time > 1.2 and _survey_rows().size() >= 2:
				expect(not _host().is_open(), "nothing else opens at home")
				_print_rows()
				expect(_survey_rows()[0]["답"] == "거의 매일" and _survey_rows()[1]["넘어감"] == "예", "answers and skips are sent")
				expect(ProgressStore.new().diamonds == 100, "the gift comes once")
				_finish_survey()


# --- first / mid / last -------------------------------------------------------

func _tick_whole() -> void:
	match step:
		0:
			if in_scene("MainMenu") and step_time > 0.8:
				var names: Dictionary = {"first": "첫인상", "mid": "중간", "last": "마무리"}
				expect(_host().is_open(), "the survey opens at home")
				if not _host().is_open():
					_finish_survey()
					return
				expect(_window().run.survey.name == names[mode], "it is %s: %s" % [names[mode], _window().run.survey.name])
				_walker = Walker.new(self, _window())
				_walker.answers = _answers()
				next_step()
		1:
			if _walk("survey_" + mode):
				print("  asked " + " / ".join(_walker.asked))
				next_step()
		2:
			if step_time > 1.0:
				_print_rows()
				var followed: int = Array(_walker.asked).filter(func(id: String) -> bool: return id.contains("-") or id.right(1).unicode_at(0) > 0x39).size()
				expect(_survey_rows().size() >= _walker.asked.size(), "every answer arrived (%d rows)" % _survey_rows().size())
				expect(followed >= 3, "three follow-up questions: %d" % followed)
				expect(SurveyLog.new(FOLDER).is_done(_window().run.survey.name), "it is over")
				_finish_survey()


func _answers() -> Dictionary:
	match mode:
		"first":
			return {"첫인상 1": 2, "첫인상 2": 0, "첫인상 3": 1}
		"mid":
			return {"중간 1": 6, "중간 2": 0, "중간 3": 3, "중간 4": 2, "중간 6": 3}
		"last":
			return {"마무리 1": [1, 0], "마무리 3": [5, 2, 3, 4, 1], "마무리 4": [0, 1], "마무리 7": 0}
	return {}


# --- close --------------------------------------------------------------------

func _tick_close() -> void:
	match step:
		0:
			if in_scene("MainMenu") and step_time > 0.8:
				expect(_host().is_open() and _window().run.survey.name == "첫인상", "the first survey opens")
				_walker = Walker.new(self, _window())
				_walker.plan()
				next_step()
		1:
			_moment += 1.0
			if int(_moment) % 4 == 0 and not _walker.press_next():
				expect(_window().run.current().id != "첫인상 1", "one answered")
				click_control(_window().get_node("%CloseButton"))
				next_step()
		2:
			if step_time > 0.3:
				expect(not _host().is_open(), "closed")
				change_scene_to_file("res://scenes/main_menu.tscn")
				next_step()
		3:
			if in_scene("MainMenu") and step_time > 0.8:
				expect(not _host().is_open(), "not again in the same session")
				Records.me().begin_session(TODAY)
				change_scene_to_file("res://scenes/main_menu.tscn")
				next_step()
		4:
			if in_scene("MainMenu") and step_time > 0.8:
				expect(_host().is_open() and _window().run.current().id == "첫인상 2", "next session it goes on from the second question")
				click_control(_window().get_node("%CloseButton"))
				Records.me().begin_session(TODAY)
				change_scene_to_file("res://scenes/main_menu.tscn")
				next_step()
		5:
			if in_scene("MainMenu") and step_time > 0.8:
				expect(not _host().is_open() or _window().run.survey.name != "첫인상", "twice is enough")
				_finish_survey()


# --- keyboard -----------------------------------------------------------------

func _tick_keyboard() -> void:
	match step:
		0:
			if in_scene("MainMenu") and step_time > 0.8:
				_walker = Walker.new(self, _window())
				for i: int in range(1, 8):
					for letter: String in ["", "가", "나"]:
						_walker.answers["마무리 %d%s" % [i, letter]] = ""
				next_step()
		1:
			if _walker.question() != null and _walker.question().kind == SurveyQuestion.Kind.TEXT:
				(_window().answer_view().get_node("%AnswerText") as Control).grab_focus()
				KeyboardRoom.debug_height = 860.0
				next_step()
			else:
				_walk("survey_keyboard_skip")
		2:
			if step_time > 0.5:
				var top_of_keys: float = root.get_visible_rect().size.y - 860.0
				var send: Rect2 = (_window().get_node("%NextButton") as Control).get_global_rect()
				expect(send.end.y <= top_of_keys, "the buttons stay above the keyboard (%d <= %d)" % [send.end.y, top_of_keys])
				shot("survey_keyboard")
				KeyboardRoom.debug_height = 0.0
				next_step()
		3:
			if step_time > 0.4:
				var window: Rect2 = (_window().get_node("%Window") as Control).get_global_rect()
				expect(absf(window.get_center().y - root.get_visible_rect().get_center().y) < 80.0, "and it comes back to the middle")
				_finish_survey()

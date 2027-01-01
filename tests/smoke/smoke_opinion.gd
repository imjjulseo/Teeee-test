extends "res://tests/smoke/smoke_base.gd"
## 의견 보내기 (E74): 버튼 → 종류 → 글 → 보내기. 받은 줄에 종류 · 글 · 화면과, 그 화면이 담긴 그림이 들어 있는지. 모드:
## - options : 홈 → 톱니바퀴 → 설정의 버튼 (그림은 홈 화면). 테스터용 앱이라 디버그가 없고 테스터 번호가 보인다
## - pause   : 판 도중 멈춤 → 버튼 (그림은 가리기 전의 판), 그림을 끄고 한 번 더 → 그림 없음
## - result  : 결과 화면의 버튼 (그림은 결과 화면)
## - team    : 팀원용 앱은 디버그가 보이고, "설문 바로 열기"의 중간을 누르면 홈에서 그 설문이 열린다
## - off     : 받는 주소가 없는 앱에는 버튼이 없다

const RecordServer = preload("res://tests/smoke/record_server.gd")
const NOTCH: Vector4 = Vector4(0, 135, 0, 60)
const FOLDER: String = "user://smoke_opinion"

var _server: RecordServer = RecordServer.new()
var _service: Records
var _next: String = ""


func _setup() -> void:
	expect(_server.start(), "local receiving server")
	_clear_folder()
	_service = root.get_node("RecordService") as Records
	if mode != "off":
		Records.url_override = _server.url()
		Records.folder_override = FOLDER
		Records.group_override = Records.TESTER_GROUP if mode != "team" else "팀원"
		_service.config.send_interval = 0.4
	auto_resume = false
	if mode in ["pause", "result"]:
		SafeArea.debug_insets = NOTCH
	if mode == "result":
		config.game_duration = 1.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	SurveyLog.new(FOLDER).note_done("시작")
	change_scene_to_file("res://scenes/main_menu.tscn" if mode in ["options", "off", "team"] else "res://scenes/main.tscn")


func _tick() -> void:
	_server.poll()
	match mode:
		"options", "off", "team":
			_tick_options()
		"pause":
			_tick_pause()
		"result":
			_tick_result()
		_:
			fail("unknown mode " + mode)
			finish()


func _opinions() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in _server.rows:
		if entry["tab"] == FeedbackWindow.TAB:
			found.append(entry["row"])
	return found


## 창을 채우고 보낸다.
func _fill(window: FeedbackWindow, kind: int, text: String) -> void:
	expect((window.get_node("%SendButton") as Button).disabled, "nothing to send yet")
	click_control(window.get_node("%Kinds").get_child(kind) as Control)
	var box: TextEdit = window.get_node("%FeedbackText") as TextEdit
	box.grab_focus()
	box.insert_text_at_caret(text)


func _press_send(window: FeedbackWindow) -> void:
	expect(not (window.get_node("%SendButton") as Button).disabled, "a kind and a text are enough")
	click_control(window.get_node("%SendButton") as Control)


func _check(row: Dictionary, kind: String, screen: String, has_picture: bool) -> void:
	expect(row["종류"] == kind and row["화면"] == screen, "%s from %s: %s / %s" % [kind, screen, row["종류"], row["화면"]])
	var text: String = row[FeedbackWindow.PICTURE]
	expect(text.is_empty() != has_picture, "picture: %d letters" % text.length())
	if not has_picture:
		return
	expect(text.length() < 200000, "small enough for the sheet")
	var image: Image = Image.new()
	expect(image.load_jpg_from_buffer(Marshalls.base64_to_raw(text)) == OK and image.get_width() == ScreenSnap.WIDTH, "a readable JPEG %dx%d" % [image.get_width(), image.get_height()])
	image.save_png("%s/opinion_sent_%s.png" % [SHOT_DIR, mode])


func _done() -> void:
	_server.stop()
	if mode != "off":
		_service.free()
	Records.url_override = ""
	Records.folder_override = ""
	Records.group_override = ""
	KeyboardRoom.debug_height = 0.0
	ScreenSnap.forget()
	_clear_folder()
	finish()


func _clear_folder() -> void:
	for file_name: String in [RecordQueue.FILE_NAME, RecordIdentity.FILE_NAME, PlayDiary.FILE_NAME, SurveyLog.FILE_NAME, SheetNotes.FILE_NAME]:
		_remove(FOLDER.path_join(file_name))


func _tick_options() -> void:
	match step:
		0:
			if in_scene("MainMenu") and step_time > 0.6:
				click_control(current_scene.get_node("%TopBar").get_node("%OptionsButton") as Control)
				next_step()
		1:
			if in_scene("OptionsMenu") and step_time > 0.8:
				var button: Button = current_scene.get_node("%FeedbackButton") as Button
				var debug: Control = current_scene.get_node("%DebugPanel") as Control
				if mode == "off":
					expect(not button.visible and debug.visible and not (current_scene.get_node("%TesterLabel") as Control).visible, "no feedback button, the debug panel stays")
					_done()
					return
				if mode == "team":
					var middle: Control = debug.get_node("%SurveyMiddleButton") as Control
					if not middle.is_visible_in_tree():
						click_control(debug.get_node("%DebugToggle") as Control)
						step_time = 0.0
						return
					(current_scene.find_child("Scroll", true, false) as ScrollContainer).ensure_control_visible(middle)
					next_step()
					step = 20
					return
				expect(not debug.visible, "testers do not see the debug panel")
				expect((current_scene.get_node("%TesterLabel") as Label).text.contains(Records.me().tester), "the tester's number is shown")
				shot("opinion_options")
				click_control(button)
				next_step()
		20:
			if step_time > 0.3:
				shot("opinion_team_debug")
				click_control(current_scene.get_node("%DebugPanel").get_node("%SurveyMiddleButton") as Control)
				next_step()
		21:
			if in_scene("MainMenu") and step_time > 0.8:
				var host: SurveyHost = current_scene.get_node("%SurveyHost") as SurveyHost
				expect(host.is_open(), "the survey opens at home right away")
				expect((host.get_node("%Window") as SurveyWindow).run.survey.name == "중간", "the one that was pressed")
				shot("opinion_team_survey")
				_done()
		2:
			if step_time > 0.7:
				shot("opinion_form")
				_fill(current_scene.get_node("%FeedbackWindow") as FeedbackWindow, 1, "상점 글자가 작아요")
				next_step()
		3:
			if step_time > 0.2 and KeyboardRoom.debug_height == 0.0:  # 누른 것이 먼저 닿은 뒤에 자리가 바뀌게
				KeyboardRoom.debug_height = 800.0
			elif step_time > 0.7:
				shot("opinion_keyboard")
				var send: Control = current_scene.get_node("%FeedbackWindow").get_node("%SendButton") as Control
				(current_scene.get_node("%FeedbackWindow").get_node("%Scroll") as ScrollContainer).ensure_control_visible(send)
				next_step()
		4:
			if step_time > 0.2:
				var send: Control = current_scene.get_node("%FeedbackWindow").get_node("%SendButton") as Control
				expect(send.get_global_rect().end.y <= root.get_visible_rect().size.y - 800.0, "it can be sent with the keyboard open")
				_press_send(current_scene.get_node("%FeedbackWindow") as FeedbackWindow)
				next_step()
		5:
			if step_time > 0.2:
				KeyboardRoom.debug_height = 0.0
			if step_time > 1.0 and not _opinions().is_empty():
				shot("opinion_thanks")
				_check(_opinions()[0], "불편해요", "홈", true)
				expect(_opinions()[0]["글"] == "상점 글자가 작아요", "the text")
				click_control(current_scene.get_node("%FeedbackWindow").get_node("%DoneButton") as Control)
				next_step()
		6:
			if step_time > 0.2:
				expect(not (current_scene.get_node("%FeedbackWindow") as Control).visible, "closed")
				_done()


func _tick_pause() -> void:
	var overlay: PauseOverlay = node("/root/Main/PauseOverlay") as PauseOverlay if in_scene("Main", 0.0) else null
	match step:
		0:
			if playing(0.8):
				click_control(node("/root/Main/Hud").get_node("%PauseButton") as Control)
				next_step()
		1:
			if step_time > 0.8:
				shot("opinion_pause")
				click_control(overlay.get_node("%FeedbackButton") as Control)
				next_step()
		2, 4:
			if step_time > 0.7:
				var window: FeedbackWindow = overlay.get_node("%FeedbackWindow") as FeedbackWindow
				var safe: Rect2 = root.get_visible_rect().grow_individual(-NOTCH.x, -NOTCH.y, -NOTCH.z, -NOTCH.w)
				var frame: Rect2 = (window.get_node("%Window") as Control).get_global_rect()
				expect(safe.encloses(frame), "the window stays between the notch and the bar %s" % frame)
				_fill(window, 0 if step == 2 else 3, "족보가 안 바뀌어요")
				if step == 4:
					click_control(window.get_node("%PictureToggle") as Control)
				next_step()
		3, 5:
			if step_time > 0.2:
				_press_send(overlay.get_node("%FeedbackWindow") as FeedbackWindow)
				if step == 3:
					_next = "again"
				next_step()
				step = 10 if _next == "again" else 11
				_next = ""
		10:
			if step_time > 0.8 and _opinions().size() == 1:
				_check(_opinions()[0], "버그", "게임", true)
				click_control(overlay.get_node("%FeedbackWindow").get_node("%DoneButton") as Control)
				step = 12
				step_time = 0.0
		12:
			if step_time > 0.3:
				click_control(overlay.get_node("%FeedbackButton") as Control)
				step = 4
				step_time = 0.0
		11:
			if step_time > 0.8 and _opinions().size() == 2:
				_check(_opinions()[1], "좋아요", "게임", false)
				click_control(overlay.get_node("%FeedbackWindow").get_node("%DoneButton") as Control)
				step = 13
				step_time = 0.0
		13:
			if step_time > 0.3:
				click_control(overlay.get_node("%ResumeButton") as Control)
				step = 14
				step_time = 0.0
		14:
			if step_time > 0.3:
				expect(flow().state != S.PAUSED and not overlay.visible, "back to the game")
				_done()


func _tick_result() -> void:
	match step:
		0:
			if playing(0.5):
				session().request_move(Vector2i.UP)
				next_step()
		1:
			if flow().state == S.RESULT and step_time > 3.5:
				shot("opinion_result")
				click_control(node("/root/Main/ResultPanel").get_node("%FeedbackButton") as Control)
				next_step()
		2:
			if step_time > 0.7:
				_fill(node("/root/Main/ResultPanel").get_node("%FeedbackWindow") as FeedbackWindow, 2, "친구랑 겨루고 싶어요")
				next_step()
		3:
			if step_time > 0.2:
				_press_send(node("/root/Main/ResultPanel").get_node("%FeedbackWindow") as FeedbackWindow)
				next_step()
		4:
			if step_time > 0.8 and not _opinions().is_empty():
				_check(_opinions()[0], "있으면 좋겠어요", "게임", true)
				_done()

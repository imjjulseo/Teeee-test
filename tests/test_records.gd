extends "res://tests/framework/test_case.gd"
## 테스트 기록 (E73): 쌓아 두기, 테스터 번호, 보낼 때와 답 읽기, 꺼져 있을 때 아무 일도 하지 않는 것.

const FOLDER: String = "user://test_records"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	_clean()


func after_each() -> void:
	_clean()


func _clean() -> void:
	for file_name: String in [RecordQueue.FILE_NAME, RecordIdentity.FILE_NAME]:
		var path: String = FOLDER.path_join(file_name)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# --- 쌓아 두기 ------------------------------------------------------------------

func test_queue_survives_a_restart_and_drops_only_what_was_received() -> void:
	var queue: RecordQueue = RecordQueue.new(FOLDER, 100)
	for i: int in 5:
		queue.push({"tab": "판", "row": {"줄": i, "글": "줄바꿈\n과 \"따옴표\""}})
	var sent: PackedStringArray = queue.peek(3, 100000)
	assert_eq(sent.size(), 3)
	queue.drop(sent.size())
	var reopened: RecordQueue = RecordQueue.new(FOLDER, 100)
	assert_eq(reopened.size(), 2, "the rest is still on disk")
	var next: Dictionary = JSON.parse_string(reopened.peek(1, 100000)[0])
	assert_eq(int(next["row"]["줄"]), 3)
	assert_eq(next["row"]["글"], "줄바꿈\n과 \"따옴표\"")


func test_queue_ignores_a_half_written_line() -> void:
	RecordQueue.new(FOLDER, 100).push({"row": 1})
	var file: FileAccess = FileAccess.open(FOLDER.path_join(RecordQueue.FILE_NAME), FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("{\"row\": 2, \"te")
	file.close()
	assert_eq(RecordQueue.new(FOLDER, 100).size(), 1)


func test_queue_splits_by_rows_and_characters() -> void:
	var queue: RecordQueue = RecordQueue.new(FOLDER, 100)
	for i: int in 4:
		queue.push({"row": "가".repeat(50)})
	assert_eq(queue.peek(2, 100000).size(), 2, "row limit")
	assert_eq(queue.peek(100, 150).size(), 2, "character limit")
	assert_eq(queue.peek(100, 1).size(), 1, "always at least one row")


## 넘치면 오래된 줄부터 버리고, 그동안 보내던 줄을 두 번 지우지 않는다.
func test_full_queue_forgets_the_oldest_rows() -> void:
	var queue: RecordQueue = RecordQueue.new(FOLDER, 20)
	for i: int in 20:
		queue.push({"n": i})
	var sending: int = queue.peek(5, 100000).size()
	queue.push({"n": 20})
	assert_eq(queue.size(), 18, "a tenth is cut at once")
	queue.drop(sending)
	assert_eq(int((JSON.parse_string(queue.peek(1, 1000)[0]) as Dictionary)["n"]), 5, "0 to 4 were sent, nothing else is lost")


# --- 테스터 번호와 센 수 -----------------------------------------------------------

func test_identity_keeps_its_number_and_counts() -> void:
	var me: RecordIdentity = RecordIdentity.new(FOLDER)
	assert_eq(me.tester.length(), 7, "T- and five letters: %s" % me.tester)
	me.begin_session("2027-01-31")
	me.games = 3
	assert_eq([me.next_row(), me.next_row()], [1, 2])
	var again: RecordIdentity = RecordIdentity.new(FOLDER)
	assert_eq([again.tester, again.rows, again.games, again.days], [me.tester, 2, 3, 1])
	again.begin_session("2027-01-31")
	assert_eq([again.sessions, again.days, again.day_streak], [2, 1, 1], "same day")
	again.begin_session("2027-02-01")
	assert_eq([again.days, again.day_streak], [2, 2], "next day, across a month")
	again.begin_session("2027-02-04")
	assert_eq([again.days, again.day_streak], [3, 1], "the streak broke")


# --- 보내기 --------------------------------------------------------------------

func test_body_is_one_json_of_rows() -> void:
	var body: Variant = JSON.parse_string(RecordSender.body_of(PackedStringArray(["{\"tab\":\"판\"}", "{\"tab\":\"장부\"}"])))
	assert_eq((body["rows"] as Array).size(), 2)
	assert_eq(body["rows"][1]["tab"], "장부")


func test_answers() -> void:
	var O: Dictionary = RecordSender.Outcome
	assert_eq(RecordSender.outcome_of(200, "{\"ok\":true}"), O["ACCEPTED"])
	assert_eq(RecordSender.outcome_of(200, "{\"ok\":false,\"bad\":true}"), O["REFUSED"])
	assert_eq(RecordSender.outcome_of(200, "{\"ok\":false}"), O["UNREACHABLE"], "busy: try again later")
	assert_eq(RecordSender.outcome_of(200, "<html>로그인</html>"), O["UNREACHABLE"], "a page, not an answer")
	assert_eq(RecordSender.outcome_of(500, "{\"ok\":true}"), O["UNREACHABLE"])


func test_redirects_never_leave_https() -> void:
	assert_eq(RecordSender.redirect_target(PackedStringArray(["X: 1", "Location: https://a.example/b?c=1"]), true), "https://a.example/b?c=1")
	assert_eq(RecordSender.redirect_target(PackedStringArray(["location: http://a.example/"]), true), "")
	assert_eq(RecordSender.redirect_target(PackedStringArray(["X: 1"]), true), "")


# --- 꺼져 있을 때 ----------------------------------------------------------------

## 받는 주소가 없는 빌드(개발 · 웹 배포 · 이 테스트)는 아무것도 적지 않는다.
func test_records_are_off_without_an_address() -> void:
	assert_eq(Records.destination(), "", "no address in the repository")
	assert_false(ProjectSettings.has_setting(Records.URL_SETTING), "the address is only added while building")
	assert_false(Records.is_on())
	Records.event("아무 일", "대상", 1.0, 1, {"값": 1})
	Records.enter("탭", "하나")
	Records.leave("탭")
	Records.send_now()
	assert_eq(Records.me(), null)
	assert_false(FileAccess.file_exists(Records.DEFAULT_FOLDER.path_join(RecordQueue.FILE_NAME)))


func test_every_screen_has_a_name() -> void:
	var config: RecordConfig = load("res://resources/records.tres")
	for scene: String in ["intro", "main_menu", "main", "shop", "character_select", "achievements", "puzzle_menu", "puzzle_play", "level_rewards", "options"]:
		assert_true(ResourceLoader.exists("res://scenes/%s.tscn" % scene), scene)
		assert_ne(config.screen_name("res://scenes/%s.tscn" % scene), scene, "%s has a readable name" % scene)


func test_every_tutorial_step_has_a_name() -> void:
	var main: PackedScene = load("res://scenes/main.tscn")
	var state: SceneState = main.get_state()
	var names: Dictionary = {}
	for i: int in state.get_node_count():
		if state.get_node_name(i) == &"TutorialRecorder":
			for p: int in state.get_node_property_count(i):
				if state.get_node_property_name(i, p) == &"step_names":
					names = state.get_node_property_value(i, p)
	for info: Dictionary in ProjectSettings.get_global_class_list():
		if info["base"] == &"TutorialStep":
			assert_true(names.has(String(info["class"])), "%s needs a name in main.tscn" % info["class"])


# --- 장부 ---------------------------------------------------------------------

func test_ledger_reads_every_currency() -> void:
	var store: ProgressStore = ProgressStore.new(FOLDER.path_join("none.cfg"))
	var balances: Dictionary[String, int] = WalletLedger.balances(store)
	assert_eq([balances["코인"], balances["다이아"], balances["희귀 선택권"], balances["신화 선택권"]], [0, 0, 0, 0])

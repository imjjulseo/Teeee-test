class_name Records
extends Node
## 테스트 기록의 창구 (docs/playtest_plan.md, E73). 어디서든 Records.event(…) 같은 정적 함수로 적으면 줄마다 공통 칸
## (테스터 · 빌드 · 시각 · 접속 · 판 번호 · 레벨 …)을 붙여 RecordQueue에 쌓고, RecordSender가 모아서 시트로 보낸다.
## - 씬이 바뀌어도 남아야 해서 오토로드(records.tscn)로 둔다. 쓰는 쪽은 오토로드 이름이 아니라 이 클래스의 정적 함수만 부른다.
## - 받는 주소가 없으면(개발 · 웹 배포 · 테스트) 꺼져 있다: 정적 함수는 아무 일도 하지 않고 파일도 만들지 않는다.
## - 그 사람의 일지(PlayDiary)와 팀이 시트에 적은 것(SheetNotes)도 여기서 연다: 설문(scripts/survey/)이 읽는다.
## - 화면 이동과 접속(켬 · 뒤로 · 돌아옴)은 여기서 직접 적는다. 판은 RunRecorder, 튜토리얼은 TutorialRecorder, 재화는 WalletLedger.

## 시트의 탭.
const RUNS: String = "판"
const LEVELS: String = "레벨"
const LEDGER: String = "장부"
const EVENTS: String = "사건"

## 프로젝트 설정 이름 (빌드할 때 넣는다): 받는 주소, 테스트 묶음(테스터 / 팀원 / 개발).
const URL_SETTING: String = "records/url"
const GROUP_SETTING: String = "records/group"
const TESTER_GROUP: String = "테스터"
const DEFAULT_FOLDER: String = "user://records"

## 비어 있지 않으면 프로젝트 설정 대신 쓴다 (테스트·스모크용, 러너가 되돌리지 않은 값을 실패로 센다).
static var url_override: String = ""
static var folder_override: String = ""
static var today_override: String = ""
static var group_override: String = ""
static var _current: Records


## 화면 안의 자리에 머무는 중.
class Stay:
	extends RefCounted

	var name: String
	var since: float = Records.now()

	func _init(p_name: String) -> void:
		name = p_name


@export var config: RecordConfig
@export var progression: ProgressionConfig

var identity: RecordIdentity
var queue: RecordQueue
var diary: PlayDiary
var survey_log: SurveyLog
var notes: SheetNotes
var _level: int = 1
## 지금 씬 · 화면 이름 · 연 시각(초), 그 안의 자리, 이름 붙인 때.
var _scene: Node
var _screen: String = ""
var _screen_since: float = 0.0
var _stays: Dictionary[String, Stay] = {}
var _marks: Dictionary[String, float] = {}
## 앱이 뒤로 간 시각 (앞에 있으면 음수).
var _away_since: float = -1.0
## 켜 둔 시간을 마지막으로 더한 시각.
var _counted_until: float = 0.0
var _wait: float = 0.0
var _held: bool = false
## 다음에 보낼 가장 많은 줄 수 (거절당하면 반으로 줄인다)와 한 줄을 거절당한 횟수.
var _batch_limit: int = 0
var _refusals: int = 0

@onready var _sender: RecordSender = %Sender
@onready var _timer: Timer = %SendTimer
@onready var _reader: SheetReader = %Reader


## 받는 주소가 있을 때만 켠다.
func _ready() -> void:
	if Records.destination().is_empty():
		return
	var folder: String = folder_override if not folder_override.is_empty() else DEFAULT_FOLDER
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	identity = RecordIdentity.new(folder)
	queue = RecordQueue.new(folder, config.queue_max_rows)
	diary = PlayDiary.new(folder)
	survey_log = SurveyLog.new(folder)
	notes = SheetNotes.new(folder)
	_batch_limit = config.batch_rows
	_sender.setup(config.request_timeout)
	_reader.setup(config.request_timeout)
	_level = ProgressStore.new().level
	_counted_until = Records.now()
	_current = self
	get_tree().scene_changed.connect(_sync_screen)
	_begin_session()


func _exit_tree() -> void:
	if _current == self:
		_current = null


# --- 적기 (어디서든) ------------------------------------------------------------

## 기록을 모으는 빌드인지.
static func is_on() -> bool:
	return _current != null


## 사건 한 줄. target = 무엇에 대한 것인지(캐릭터 id, 퍼즐 id, 버튼), seconds · count가 음수면 비워 둔다, detail = 더 적을 것.
static func event(kind: String, target: String = "", seconds: float = -1.0, count: int = -1, detail: Dictionary = {}) -> void:
	if _current == null:
		return
	_current._sync_screen()
	_current._store_event(kind, target, seconds, count, detail)


## 다른 탭에 한 줄 (공통 칸은 여기서 붙인다).
static func add(tab: String, columns: Dictionary) -> void:
	if _current != null:
		_current._store(tab, columns)


## 화면 안의 자리(탭 · 설명창)에 들어갔다. 같은 area의 앞자리에 머문 시간은 이때 적는다. 화면을 떠나면 저절로 끝난다.
static func enter(area: String, name: String) -> void:
	if _current == null:
		return
	_current._sync_screen()
	var stay: Stay = _current._stays.get(area)
	if stay != null and stay.name == name:
		return
	Records.leave(area)
	_current._stays[area] = Stay.new(name)


static func leave(area: String) -> void:
	if _current == null or not _current._stays.has(area):
		return
	var stay: Stay = _current._stays[area]
	_current._stays.erase(area)
	Records.event(area, stay.name, Records.now() - stay.since)


## 이름 붙인 때를 적어 두고, 그 뒤로 지난 초를 묻는다 (적은 적이 없으면 음수). 씬이 바뀌어도 남는다.
static func mark(name: String) -> void:
	if _current != null:
		_current._marks[name] = Records.now()


static func since(name: String) -> float:
	return Records.now() - _current._marks[name] if _current != null and _current._marks.has(name) else -1.0


## 지금 화면의 이름.
static func screen() -> String:
	if _current == null:
		return ""
	_current._sync_screen()
	return _current._screen


## 지금까지 센 수 (꺼져 있으면 null).
static func me() -> RecordIdentity:
	return _current.identity if _current != null else null


## 그 사람의 일지, 설문을 어디까지 물었는지, 팀이 시트에 적은 것 (모두 꺼져 있으면 null).
static func my_diary() -> PlayDiary:
	return _current.diary if _current != null else null


static func my_surveys() -> SurveyLog:
	return _current.survey_log if _current != null else null


static func sheet_notes() -> SheetNotes:
	return _current.notes if _current != null else null


## 오늘 ("YYYY-MM-DD").
static func today() -> String:
	return today_override if not today_override.is_empty() else Time.get_date_string_from_system()


## 테스트 묶음 (테스터 / 팀원 / 개발).
static func group() -> String:
	return group_override if not group_override.is_empty() else str(ProjectSettings.get_setting(GROUP_SETTING, "개발"))


## 판을 하는 동안은 보내지 않는다: 보내기를 시작하는 프레임이 끊겨 보일 수 있다. 쌓기는 그대로 한다.
static func hold(playing: bool) -> void:
	if _current != null:
		_current._held = playing


## 지금 계정 레벨 (공통 칸).
static func note_level(level: int) -> void:
	if _current != null:
		_current._level = level


## 모인 것을 바로 보낸다 (판 끝, 일시정지, 튜토리얼 단계마다).
static func send_now() -> void:
	if _current != null:
		_current._send()


## 재는 데 쓰는 수치 (꺼져 있으면 기본값).
static func settings() -> RecordConfig:
	return _current.config if _current != null else RecordConfig.new()


static func destination() -> String:
	return url_override if not url_override.is_empty() else str(ProjectSettings.get_setting(URL_SETTING, ""))


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## {"별": 3, "힌트": 1} → "별=3, 힌트=1"
static func text_of(detail: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key: Variant in detail:
		var value: Variant = detail[key]
		parts.append("%s=%s" % [key, snappedf(value, 0.01) if value is float else value])
	return ", ".join(parts)


# --- 쌓기와 보내기 --------------------------------------------------------------

func _store_event(kind: String, target: String, seconds: float, count: int, detail: Dictionary) -> void:
	_store(EVENTS, {
		"화면": _screen,
		"사건": kind,
		"대상": target,
		"걸린 초": snappedf(seconds, 0.01) if seconds >= 0.0 else "",
		"수": count if count >= 0 else "",
		"자세히": Records.text_of(detail),
	})


func _store(tab: String, columns: Dictionary) -> void:
	_count_app_time()
	var row: Dictionary = _common()
	row.merge(columns, true)
	queue.push({"tab": tab, "row": row})
	if queue.size() >= config.batch_rows:
		_send()


## 모든 줄에 붙는 칸.
func _common() -> Dictionary:
	return {
		"테스터": identity.tester,
		"줄": identity.next_row(),
		"묶음": Records.group(),
		"빌드": str(ProjectSettings.get_setting("application/config/version", "")),
		"환경": OS.get_name(),
		"기기": OS.get_model_name(),
		"시각": Time.get_datetime_string_from_system(false, true),
		"유닉스": int(Time.get_unix_time_from_system()),
		"접속": identity.sessions,
		"판 번호": identity.games,
		"레벨": _level,
	}


func _send() -> void:
	if _held or _sender.is_busy() or queue.is_empty():
		return
	_timer.stop()
	_sender.send(Records.destination(), queue.peek(_batch_limit, config.batch_chars))


func _on_sender_finished(outcome: RecordSender.Outcome, count: int) -> void:
	match outcome:
		RecordSender.Outcome.ACCEPTED:
			queue.drop(count)
			_refusals = 0
			_batch_limit = mini(_batch_limit * 2, config.batch_rows)
			_wait = 0.0
			_rest(config.send_interval)
			_send()
			return
		RecordSender.Outcome.REFUSED:
			_narrow_down(count)
	_wait = clampf(_wait * 2.0, config.retry_start, config.retry_max)
	_rest(_wait)


## 쓸 수 없는 줄이 섞여 있다: 묶음을 반씩 줄여 그 줄만 남기고, 그래도 거절하면 그 한 줄을 버린다.
func _narrow_down(count: int) -> void:
	if count > 1:
		_batch_limit = maxi(count / 2, 1)
		return
	_refusals += 1
	if _refusals >= config.refuse_limit:
		push_warning("Records: dropped a row the sheet refused %d times" % _refusals)
		queue.drop(1)
		_refusals = 0


func _on_reader_answered(answer: Variant) -> void:
	notes.update(answer)


func _rest(seconds: float) -> void:
	if is_inside_tree():
		_timer.start(seconds)


func _on_send_timer_timeout() -> void:
	if queue.is_empty() or _held:
		_rest(config.send_interval)
	else:
		_send()


# --- 접속과 화면 ----------------------------------------------------------------

func _notification(what: int) -> void:
	if _current != self:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_go_away()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_come_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			Records.event("앱 닫음")


func _begin_session() -> void:
	identity.begin_session(Records.today())
	diary.note_day(Records.today())
	_reader.read(Records.destination())
	var options: OptionsStore = OptionsStore.new()
	var progress: ProgressStore = ProgressStore.new()
	Records.event("접속", "", -1.0, identity.sessions, {
		"몇째 날": identity.days,
		"이어서 온 날": identity.day_streak,
		"운영체제": "%s %s" % [OS.get_name(), OS.get_version()],
		"화면 크기": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"소리": options.master_volume,
		"효과 줄이기": options.reduce_motion,
		"코인": progress.coins,
		"다이아": progress.diamonds,
		"안 받은 레벨 보상": progress.claimable_levels().size(),
		"경험치 2배 충전": progress.boost_charges(progression, ExpBoost.now()),
	})
	var achievements: AchievementStore = AchievementStore.new()
	if not achievements.progress.is_empty():
		Records.event("업적 진행", "", -1.0, achievements.done.size(), achievements.progress)
	_timer.start(1.0)  # 지난번에 못 보낸 것이 있으면 먼저


func _go_away() -> void:
	if _away_since >= 0.0:
		return
	Records.event("앱 뒤로")
	_away_since = Records.now()
	_send()


func _come_back() -> void:
	if _away_since < 0.0:
		return
	var away: float = Records.now() - _away_since
	_away_since = -1.0
	_counted_until = Records.now()
	_screen_since += away  # 자리를 비운 시간은 머문 시간이 아니다
	for area: String in _stays:
		_stays[area].since += away
	if away >= config.session_gap:
		_begin_session()
	else:
		Records.event("앱 돌아옴", "", away)


## 켜 둔 시간을 지금까지로 맞춘다 (뒤로 가 있는 동안은 세지 않는다).
func _count_app_time() -> void:
	if _away_since >= 0.0:
		return
	identity.app_seconds += Records.now() - _counted_until
	_counted_until = Records.now()


## 씬이 바뀌었으면 앞 화면에 머문 시간을 적는다. 새 화면의 _ready가 사건을 적는 것이 scene_changed보다 먼저라 적을 때마다 맞춘다.
func _sync_screen() -> void:
	var scene: Node = get_tree().current_scene if is_inside_tree() else null
	if scene == null or scene == _scene:
		return
	_scene = scene
	var before: String = _screen
	var next: String = config.screen_name(scene.scene_file_path)
	for area: String in _stays.keys():
		Records.leave(area)
	if not before.is_empty():
		_store_event("화면", before, Records.now() - _screen_since, -1, {"다음": next})
	_screen = next
	_screen_since = Records.now()

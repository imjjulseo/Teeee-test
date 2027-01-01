class_name RecordIdentity
extends RefCounted
## 테스트 기록의 주인 (docs/playtest_plan.md 8장): 무작위 테스터 번호와 지금까지 센 수(줄 · 접속 · 판 · 시간 · 뽑기 · 접속한 날).
## 이름이나 연락처는 담지 않는다. 진행 초기화를 해도 같은 사람이라 저장 파일(SaveData)이 아니라 기록 폴더에 둔다.

const FILE_NAME: String = "me.cfg"
const SECTION: String = "me"
## 서로 헷갈리는 글자(0 · O · 1 · I)를 뺀다.
const LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LETTER_COUNT: int = 5
## 숫자로 읽히지 않게 앞에 붙인다.
const PREFIX: String = "T-"

var path: String
var tester: String = ""
## 지금까지 적은 줄 수. 받는 쪽이 이미 받은 줄을 다시 쓰지 않는 데 쓴다.
var rows: int = 0
var sessions: int = 0
## 첫 이동까지 한 실전 판 수.
var games: int = 0
## 판을 한 시간과 앱을 켜 둔 시간(초).
var play_seconds: float = 0.0
var app_seconds: float = 0.0
var pulls: int = 0
## 접속한 날 수, 이어서 접속한 날 수, 마지막으로 접속한 날("YYYY-MM-DD").
var days: int = 0
var day_streak: int = 0
var last_day: String = ""


func _init(folder: String) -> void:
	path = folder.path_join(FILE_NAME)
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) == OK:
		tester = str(file.get_value(SECTION, "tester", ""))
		rows = int(file.get_value(SECTION, "rows", 0))
		sessions = int(file.get_value(SECTION, "sessions", 0))
		games = int(file.get_value(SECTION, "games", 0))
		play_seconds = float(file.get_value(SECTION, "play_seconds", 0.0))
		app_seconds = float(file.get_value(SECTION, "app_seconds", 0.0))
		pulls = int(file.get_value(SECTION, "pulls", 0))
		days = int(file.get_value(SECTION, "days", 0))
		day_streak = int(file.get_value(SECTION, "day_streak", 0))
		last_day = str(file.get_value(SECTION, "last_day", ""))
	if tester.is_empty():
		tester = RecordIdentity.new_tester()


## 새 접속. today = "YYYY-MM-DD".
func begin_session(today: String) -> void:
	sessions += 1
	if today == last_day:
		return
	days += 1
	day_streak = day_streak + 1 if RecordIdentity.is_next_day(last_day, today) else 1
	last_day = today


## 다음 줄 번호 (저장까지 한다: 줄 하나를 적을 때마다 부른다).
func next_row() -> int:
	rows += 1
	save()
	return rows


func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	for key: String in ["tester", "rows", "sessions", "games", "play_seconds", "app_seconds", "pulls", "days", "day_streak", "last_day"]:
		file.set_value(SECTION, key, get(key))
	var err: Error = file.save(path)
	if err != OK:
		push_warning("RecordIdentity: failed to save %s (error %d)" % [path, err])


static func new_tester() -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var id: String = PREFIX
	for _i: int in LETTER_COUNT:
		id += LETTERS[rng.randi_range(0, LETTERS.length() - 1)]
	return id


## day가 before 바로 다음 날인지 ("YYYY-MM-DD").
static func is_next_day(before: String, day: String) -> bool:
	if before.is_empty():
		return false
	var gap: int = Time.get_unix_time_from_datetime_string(day) - Time.get_unix_time_from_datetime_string(before)
	return gap == 86400

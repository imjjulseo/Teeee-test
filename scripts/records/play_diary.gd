class_name PlayDiary
extends RefCounted
## 그 사람이 지금까지 한 일을 짧게 적어 둔 일지 (docs/playtest_plan.md 7장): 설문이 "보여 주는 기록"과 뜨는 때를 여기서 읽는다.
## 시트로 보낸 기록은 폰에 남지 않으므로 따로 둔다. 진행 초기화를 해도 같은 사람이라 기록 폴더에 있다.

const FILE_NAME: String = "diary.json"
const MAX_RUNS: int = 1000


## 결과까지 간 실전 판 하나.
class Run:
	extends RefCounted

	var day: String = ""
	var character: StringName = &""
	var score: int = 0
	var seconds: float = 0.0
	var reversed: int = 0

	func to_row() -> Array:
		return [day, String(character), score, snappedf(seconds, 0.1), reversed]

	static func from_row(row: Array) -> Run:
		var run: Run = Run.new()
		run.day = str(row[0])
		run.character = StringName(str(row[1]))
		run.score = int(row[2])
		run.seconds = float(row[3])
		run.reversed = int(row[4])
		return run


var path: String
var runs: Array[Run] = []
## 접속한 날("YYYY-MM-DD")들.
var days: PackedStringArray = PackedStringArray()
## 규칙 튜토리얼에 걸린 시간(초, 아직이면 음수)과 건너뛰었는지.
var tutorial_seconds: float = -1.0
var tutorial_skipped: bool = false
## 퍼즐 id → 해 본 수, 다이아를 쓴 이유 → 수.
var puzzle_tries: Dictionary[String, int] = {}
var diamond_uses: Dictionary[String, int] = {}


func _init(folder: String) -> void:
	path = folder.path_join(FILE_NAME)
	if not FileAccess.file_exists(path):
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not saved is Dictionary:
		push_warning("PlayDiary: %s is not readable, starting over" % path)
		return
	var page: Dictionary = saved
	for row: Array in page.get("runs", []):
		runs.append(Run.from_row(row))
	days = PackedStringArray(page.get("days", []))
	tutorial_seconds = float(page.get("tutorial_seconds", -1.0))
	tutorial_skipped = bool(page.get("tutorial_skipped", false))
	_read_counts(page.get("puzzle_tries", {}), puzzle_tries)
	_read_counts(page.get("diamond_uses", {}), diamond_uses)


func note_day(day: String) -> void:
	if not days.has(day):
		days.append(day)
		save()


func note_run(run: Run) -> void:
	runs.append(run)
	if runs.size() > MAX_RUNS:
		runs.pop_front()
	save()


## 규칙 튜토리얼을 마쳤거나 건너뛰었다 (다시 본 것은 세지 않는다).
func note_tutorial(seconds: float, skipped: bool) -> void:
	if tutorial_seconds >= 0.0:
		return
	tutorial_seconds = seconds
	tutorial_skipped = skipped
	save()


func note_puzzle(puzzle_id: String) -> void:
	puzzle_tries[puzzle_id] = puzzle_tries.get(puzzle_id, 0) + 1
	save()


func note_diamonds(reason: String) -> void:
	diamond_uses[reason] = diamond_uses.get(reason, 0) + 1
	save()


func runs_on(day: String) -> int:
	return runs.filter(func(run: Run) -> bool: return run.day == day).size()


func best_run() -> Run:
	var best: Run = null
	for run: Run in runs:
		if best == null or run.score > best.score:
			best = run
	return best


func save() -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("PlayDiary: cannot write %s (error %d)" % [path, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify({
		"runs": runs.map(func(run: Run) -> Array: return run.to_row()), "days": days,
		"tutorial_seconds": tutorial_seconds, "tutorial_skipped": tutorial_skipped,
		"puzzle_tries": puzzle_tries, "diamond_uses": diamond_uses}))


func _read_counts(from: Dictionary, into: Dictionary[String, int]) -> void:
	for key: Variant in from:
		into[str(key)] = int(from[key])

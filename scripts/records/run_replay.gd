class_name RunReplay
extends RefCounted
## 판 기록 한 줄로 그 판을 그대로 되살린다 (docs/playtest_plan.md 0장, E73). 나중에 재고 싶은 값이 생기면 RunTrace에 칸을 더하고
## 지난 판을 여기로 다시 돌린다 (tools/replay_run.gd). 규칙과 수치가 그때와 같아야 하므로 기록의 "빌드"와 같은 코드로 돌린다.

const FRAME: float = 1.0 / 30.0

var config: GameConfig = load("res://resources/game_config.tres")
var progression: ProgressionConfig = load("res://resources/progression.tres")
var achievements: AchievementBook = load("res://resources/achievements.tres")
var roster: CharacterRoster = load("res://resources/character_roster.tres")
var record_config: RecordConfig = load("res://resources/records.tres")


## row = "판" 탭의 한 줄 (칸 이름 → 값). 끝까지 되살린 세션, 기록이 모자라면 null.
func run(row: Dictionary, report: RunReport = null) -> GameSession:
	if not str(row.get("시드", "")).begins_with("s"):
		return null
	var session: GameSession = session_of(row)
	if report != null:
		report.watch(session, record_config)
	var finished: bool = row.get("끝", "") == RunRecorder.FINISHED
	var on_frame: Callable = func(_delta: float) -> void: report.sample()
	InputLog.decode(RunReplay.inputs_of(row)).replay(session, INF if finished else float(row["판 길이 초"]), FRAME,
		on_frame if report != null else Callable())
	if finished:
		session.finish()
	return session


## 되살린 판에서 다시 잰 값.
func columns_of(row: Dictionary) -> Dictionary:
	var report: RunReport = RunReport.new()
	return report.columns() if run(row, report) != null else {}


## 그 판과 같은 시드 · 캐릭터 · 보드 단계로 깐 새 판.
func session_of(row: Dictionary) -> GameSession:
	var stage: int = int(row["보드 단계"])
	var staged: GameConfig = progression.stages[stage - 1].apply_to(config) if stage >= 1 and stage <= progression.stages.size() else config
	staged = staged.duplicate() as GameConfig
	staged.color_count = int(row["색 수"])
	staged.game_duration = float(row["제한시간"])
	var id: StringName = StringName(str(row["캐릭터 id"]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = str(row["시드"]).substr(1).to_int()
	var session: GameSession = GameSession.new(staged, rng, null, roster.find(id) if id != &"" else null)
	session.metrics.habit.reverse_gap = achievements.reverse_gap
	session.metrics.skill.clutch_seconds = achievements.clutch_seconds
	return session


static func inputs_of(row: Dictionary) -> String:
	var text: String = ""
	for i: int in RunRecorder.INPUT_CELLS:
		text += str(row.get("조작 %d" % (i + 1), ""))
	return text

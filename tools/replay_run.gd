extends SceneTree
## 지난 판을 조작 기록으로 되살려 값을 다시 잰다 (docs/playtest_plan.md 0장, E73).
## 시트의 "판" 탭을 CSV로 내려받아: godot --headless --path . -s tools/replay_run.gd -- <판.csv> [결과.csv]
## 나중에 떠오른 값은 scripts/records/traces/의 RunTrace에 칸을 더하고 이 도구를 돌리면 지난 판에도 생긴다.
## 규칙이나 수치가 그때와 다르면 판이 달라진다. 점수가 기록과 다른 줄은 "되살림" 칸에 "다름"으로 적으니, 그 줄의 "빌드"로 돌아가 돌린다.

const SAME: String = "같음"
const DIFFERENT: String = "다름"
const MISSING: String = "기록 모자람"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var file: FileAccess = FileAccess.open(args[0], FileAccess.READ) if not args.is_empty() else null
	if file == null:
		printerr("usage: -s tools/replay_run.gd -- <runs.csv> [out.csv]")
		quit(1)
		return
	var results: Array[Dictionary] = _replay_all(file)
	_write(results, args[1] if args.size() > 1 else args[0].get_basename() + "_되살림.csv")
	var same: int = results.filter(func(row: Dictionary) -> bool: return row["되살림"] == SAME).size()
	print("replayed %d runs: %d same, %d different" % [results.size(), same, results.size() - same])
	quit()


func _replay_all(file: FileAccess) -> Array[Dictionary]:
	var replay: RunReplay = RunReplay.new()
	var header: PackedStringArray = file.get_csv_line()
	var results: Array[Dictionary] = []
	while not file.eof_reached():
		var cells: PackedStringArray = file.get_csv_line()
		if cells.size() < header.size():
			continue
		var row: Dictionary = {}
		for i: int in header.size():
			row[header[i]] = cells[i]
		results.append(_replay_one(replay, row))
	return results


func _replay_one(replay: RunReplay, row: Dictionary) -> Dictionary:
	var result: Dictionary = {"테스터": row["테스터"], "줄": row["줄"], "빌드": row["빌드"], "캐릭터": row["캐릭터"], "점수": row["점수"], "되살림": MISSING}
	var report: RunReport = RunReport.new()
	var session: GameSession = replay.run(row, report)
	if session != null:
		result["되살림"] = SAME if session.score == int(row["점수"]) else DIFFERENT
		result.merge(report.columns())
	return result


func _write(results: Array[Dictionary], path: String) -> void:
	var names: Array = []
	for row: Dictionary in results:
		for name: String in row:
			if not names.has(name):
				names.append(name)
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		printerr("cannot write %s" % path)
		return
	out.store_csv_line(PackedStringArray(names))
	for row: Dictionary in results:
		out.store_csv_line(PackedStringArray(names.map(func(name: String) -> String: return str(row.get(name, "")))))
	print("wrote %s" % path)

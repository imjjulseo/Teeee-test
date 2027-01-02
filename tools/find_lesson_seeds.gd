extends SceneTree
## 캐릭터 튜토리얼 시작 판(seed) 찾기 · 점검 (기획서 8.8장, E76).
## 발동해 보기에서 밝혀 주는 블록 4개가 그 색을 매치하는 가장 짧은 길이어야 한다 — 더 짧은 길이나 같은 길이의 다른 길이 있으면 안내가 틀려 보인다.
## 점검: godot --headless --path . -s tools/find_lesson_seeds.gd
## 찾기: godot --headless --path . -s tools/find_lesson_seeds.gd -- find [캐릭터 id ...] [from=1] [to=3000]
## 찾은 값은 resources/character_tutorials.tres의 start_seed에 적는다 (test_lesson_boards.gd가 지킨다).


const Check: GDScript = preload("res://tools/lesson_board_check.gd")


func _initialize() -> void:
	var checker: Check = Check.new()
	var ids: Array[StringName] = []
	var from: int = 1
	var to: int = 3000
	var find: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "find":
			find = true
		elif arg.begins_with("from="):
			from = int(arg.trim_prefix("from="))
		elif arg.begins_with("to="):
			to = int(arg.trim_prefix("to="))
		else:
			ids.append(StringName(arg))
	if ids.is_empty():
		for tutorial: CharacterTutorial in checker.book.tutorials:
			ids.append(tutorial.character_id)
	for id: StringName in ids:
		if find:
			print("%s seed=%d" % [id, _find(checker, id, from, to)])
		else:
			for report: Check.Report in checker.check(id, checker.seed_of(id)):
				print(report)
	quit()


## from부터 to까지 처음으로 모든 판 단계에서 괜찮은 seed (없으면 -1).
func _find(checker: Check, id: StringName, from: int, to: int) -> int:
	for seed_value: int in range(from, to + 1):
		if checker.check(id, seed_value, true).all(func(report: Check.Report) -> bool: return report.is_good()):
			return seed_value
	return -1

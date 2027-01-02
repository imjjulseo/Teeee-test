extends "res://tests/framework/test_case.gd"
## 캐릭터 튜토리얼 시작 판 (기획서 8.8장, E76): 밝혀 주는 블록이 가장 짧은 길이고, 따라가는 동안 딴 매치가 나지 않는다.
## 실패하면 `godot --headless --path . -s tools/find_lesson_seeds.gd -- find <id>`로 seed를 다시 찾는다 (판 만들기 규칙이나 족보가 바뀌었을 때).

const Check: GDScript = preload("res://tools/lesson_board_check.gd")


func test_every_lesson_points_at_the_shortest_way() -> void:
	var checker: Check = Check.new()
	for tutorial: CharacterTutorial in checker.book.tutorials:
		for report: Check.Report in checker.check(tutorial.character_id, checker.seed_of(tutorial.character_id)):
			assert_true(report.is_good(), str(report))


func test_hold_puzzle_uses_the_shortest_match_on_the_board() -> void:
	var checker: Check = Check.new()
	for seed_value: int in [3, 88, 1128]:
		var director: TutorialDirector = TutorialDirector.new()
		var session: GameSession = checker.make_session(&"gambler", seed_value, checker.config, director)
		var nexts: Array[int] = director.recipe_nexts()
		var best: MatchPlanner.Plan = MatchPlanner.best(session.board, 8, 20000, func(plan: MatchPlanner.Plan) -> bool: return nexts.has(plan.color))
		if best != null:
			var target: int = director.board_target(nexts)
			var stamp: BlockPuzzle.Stamp = director.board_stamp(checker.book.trigger_puzzle, target)
			assert_eq(target, best.color, "seed %d: the color that matches first" % seed_value)
			var puzzle: BlockPuzzle = BlockPuzzle.new(session.board, stamp.def, target, stamp.origin, load("res://resources/puzzles.tres") as PuzzleBook,
					session.get_config().color_count, RandomNumberGenerator.new(), false, true)
			assert_eq(puzzle.min_moves, best.path.size(), "seed %d: shown blocks = shortest way" % seed_value)
		director.free()

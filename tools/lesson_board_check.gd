extends RefCounted
## 캐릭터 튜토리얼 시작 판 점검 (기획서 8.8장, E76). 게임과 똑같이 판을 만들고(GameSession + TutorialDirector.prepare_lesson_board)
## 발동해 보기가 밝히는 블록 4개가 그 색을 매치하는 "하나뿐인 가장 짧은 길"인지 본다. 판은 계정 레벨의 보드 단계마다 달라서(3색 · 4색) 모두 본다.
## tools/find_lesson_seeds.gd와 tests/test_lesson_boards.gd가 함께 쓴다.

## 이 수 안에 다른 색이 매치되면 안내를 따라가다 딴 매치가 먼저 난다.
const OTHER_COLOR_MOVES: int = 3
## 첫 연습에서 찾아야 할 매치가 이보다 멀면 처음 하는 사람에게 어렵다.
const PRACTICE_MOVES: int = 5

class Report:
	var id: StringName
	var seed_value: int = 0
	var colors: int = 0
	## 밝힌 블록 4개를 모으는 최소 수 (발동해 보기가 없으면 0).
	var shown_moves: int = 0
	## 그 색을 매치하는 가장 짧은 수 (어느 블록이든).
	var best_moves: int = 0
	## 가장 짧은 길이 밝힌 블록 4개를 쓰는 것뿐인지.
	var only_way: bool = true
	## OTHER_COLOR_MOVES수 안에 나는 다른 색 매치 수.
	var others: int = 0
	## 첫 조작이 매치가 아니거나(벽 통과 · 배달 · 빠져나가기) 정해 준 블록을 모으는 것이라, 그 전에 딴 매치가 나면 안 된다.
	var needs_quiet: bool = false
	## 발동해 보기까지 따라간 뒤 첫 연습이 바라는 매치까지의 수 (-1 = 찾는 매치가 없는 연습, 0 = 길이 없음).
	var practice_moves: int = -1

	func is_good() -> bool:
		return shown_moves == best_moves and only_way and (others == 0 or not needs_quiet) \
				and (practice_moves < 0 or practice_moves in range(1, PRACTICE_MOVES + 1))

	func _to_string() -> String:
		return "%s %s seed=%d colors=%d shown=%d best=%d only=%s others=%d practice=%d%s" % ["ok  " if is_good() else "BAD ", id, seed_value, colors, shown_moves, best_moves, only_way, others, practice_moves, "" if needs_quiet else " (free)"]

var book: CharacterTutorialBook = load("res://resources/character_tutorials.tres") as CharacterTutorialBook
var roster: CharacterRoster = load("res://resources/character_roster.tres") as CharacterRoster
var config: GameConfig = load("res://resources/game_config.tres") as GameConfig
var progression: ProgressionConfig = load("res://resources/progression.tres") as ProgressionConfig
## 찾은 길: [색, 수, 쓴 블록(처음 칸 번호, 정렬)].
var _found: Array[Array] = []
var _size: int = 0


func seed_of(id: StringName) -> int:
	var tutorial: CharacterTutorial = book.find(id)
	return tutorial.start_seed if tutorial.start_seed != 0 else book.start_seed


## 보드 단계마다(색 수가 같으면 한 번) 그 seed의 시작 판을 점검한다. stop_early면 하나가 나쁠 때 거기서 멈춘다 (찾을 때).
func check(id: StringName, seed_value: int, stop_early: bool = false) -> Array[Report]:
	var reports: Array[Report] = []
	var done: Dictionary[int, bool] = {}
	for stage: BoardStage in progression.stages:
		var colors: int = maxi(stage.color_count, roster.find(id).colors_needed())
		if done.has(colors):
			continue
		done[colors] = true
		var staged: GameConfig = stage.apply_to(config)
		staged.color_count = colors
		reports.append(_check_board(id, seed_value, staged))
		if stop_early and not reports.back().is_good():
			break
	return reports


## 게임과 같은 순서로 튜토리얼 시작 판을 만든다.
func make_session(id: StringName, seed_value: int, staged: GameConfig, director: TutorialDirector) -> GameSession:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var session: GameSession = GameSession.new(staged, rng, null, roster.find(id))
	director.lessons = book
	director.prepare_lesson_board(session, book.find(id))
	return session


func _check_board(id: StringName, seed_value: int, staged: GameConfig) -> Report:
	var director: TutorialDirector = TutorialDirector.new()
	var session: GameSession = make_session(id, seed_value, staged, director)
	var report: Report = Report.new()
	report.id = id
	report.seed_value = seed_value
	report.colors = staged.color_count
	var lessons: Array[CharacterLessonStep] = book.find(id).lessons
	report.needs_quiet = roster.find(id).has_recipe() or not lessons.is_empty() and lessons[0].hint == CharacterLessonStep.Hint.NONE and lessons[0].hold_puzzle == null
	var shown: PackedInt32Array = PackedInt32Array()
	var way: Array[Vector2i] = []
	var target: int = Board.NO_COLOR
	_size = session.board.size
	var stamp: BlockPuzzle.Stamp = director.prepared_stamp()
	if stamp != null:
		var recipe: RecipeSet.Recipe = session.ability_recipe
		target = recipe.colors[recipe.length() - 1]
		for cell: Vector2i in stamp.def.target_cells():
			var pos: Vector2i = stamp.origin + cell
			shown.append(pos.y * _size + pos.x)
		shown.sort()
		var puzzle: BlockPuzzle = BlockPuzzle.new(session.board, stamp.def, target, stamp.origin, load("res://resources/puzzles.tres") as PuzzleBook,
				staged.color_count, RandomNumberGenerator.new(), false, true)
		report.shown_moves = puzzle.min_moves
		way = puzzle.solution.path.duplicate()
	_measure(session.board, target, director.practice_color() if stamp != null else Board.NO_COLOR, shown, report)
	if not lessons.is_empty() and report.best_moves == report.shown_moves:
		report.practice_moves = _practice_moves(director, session, way, lessons[0])
	director.free()
	return report


## 밝힌 길을 따라가 능력을 발동시킨 뒤, 첫 연습이 바라는 매치(힌트 조건)까지의 수.
func _practice_moves(director: TutorialDirector, session: GameSession, way: Array[Vector2i], lesson: CharacterLessonStep) -> int:
	if lesson.hint == CharacterLessonStep.Hint.NONE and lesson.hold_puzzle == null:
		return -1
	if not way.is_empty():
		session.prime_ability_condition()
		for dir: Vector2i in way:
			session.request_move(dir, 0)
	if lesson.cards_near:
		director.fill_cards_near()
	if lesson.prime:
		session.prime_ability_condition()
	var filter: Callable = lesson.hint_filter(director)
	if lesson.hold_puzzle != null and not lesson.twin_cards:
		var nexts: Array[int] = director.recipe_nexts()
		filter = func(plan: MatchPlanner.Plan) -> bool: return nexts.has(plan.color)
	var style: Callable = session.ability.canonical_color if session.ability != null else Callable()
	var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, 8, 20000, filter, style)
	return plan.path.size() if plan != null else 0


## 깊이 우선으로 둬 본다: 밝힌 길이만큼(없으면 OTHER_COLOR_MOVES만큼). 다른 색 매치가 나도 계속 간다. later = 발동 뒤에 쓸 연습 블록 색 (일부러 가까이 깔아 둔 것이라 세지 않는다).
func _measure(board: Board, target: int, later: int, shown: PackedInt32Array, report: Report) -> void:
	var colors: PackedInt32Array = PackedInt32Array()
	var blocks: PackedInt32Array = PackedInt32Array()
	for pos: Vector2i in board.all_positions():
		colors.append(board.get_color(pos) if board.get_cell_type(pos) == Board.CellType.COLOR_BLOCK else -1)
		blocks.append(blocks.size())
	_found.clear()
	_walk(colors, blocks, board.player_pos.x, board.player_pos.y, 0, -1, maxi(report.shown_moves, OTHER_COLOR_MOVES))
	report.best_moves = report.shown_moves
	for found: Array in _found:
		if found[0] == target:
			report.best_moves = mini(report.best_moves, found[1])
			if found[1] <= report.shown_moves and found[2] != shown:
				report.only_way = false
		elif found[1] <= OTHER_COLOR_MOVES and found[0] != later:
			report.others += 1


func _walk(colors: PackedInt32Array, blocks: PackedInt32Array, x: int, y: int, moves: int, last: int, limit: int) -> void:
	if moves >= limit:
		return
	var at: int = y * _size + x
	for k: int in 4:
		if last >= 0 and Board.DIRECTIONS[k] == -Board.DIRECTIONS[last]:
			continue
		var tx: int = x + Board.DIRECTIONS[k].x
		var ty: int = y + Board.DIRECTIONS[k].y
		if tx < 0 or ty < 0 or tx >= _size or ty >= _size:
			continue
		var to: int = ty * _size + tx
		var color: int = colors[to]
		var block: int = blocks[to]
		colors[at] = color
		blocks[at] = block
		colors[to] = -1
		blocks[to] = -1
		if tx > 0 and ty > 0 and tx < _size - 1 and ty < _size - 1:
			var c: int = colors[to - 1]
			if c >= 0 and c == colors[to + 1] and c == colors[to - _size] and c == colors[to + _size]:
				var used: PackedInt32Array = PackedInt32Array([blocks[to - 1], blocks[to + 1], blocks[to - _size], blocks[to + _size]])
				used.sort()
				_found.append([c, moves + 1, used])
		_walk(colors, blocks, tx, ty, moves + 1, k, limit)
		colors[to] = color
		blocks[to] = block
		colors[at] = -1
		blocks[at] = -1

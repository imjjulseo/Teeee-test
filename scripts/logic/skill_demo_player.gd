class_name SkillDemoPlayer
extends RefCounted
## 능력 미리보기를 혼자 두는 손 (E65): 본게임 규칙 그대로의 작은 판(GameSession)을 만들고, 대본(SkillDemo)대로 두다가
## 대본이 끝나면 매치할 길을 찾아 능력 효과가 끝날 때까지 이어서 둔다. 화면은 모른다 (SkillPreview가 세션을 채널에 잇는다).

const MOVES: Dictionary[String, Vector2i] = {
	"U": Vector2i.UP, "D": Vector2i.DOWN, "L": Vector2i.LEFT, "R": Vector2i.RIGHT,
	"^": Vector2i.UP, "v": Vector2i.DOWN, "<": Vector2i.LEFT, ">": Vector2i.RIGHT,
	"u": Vector2i.UP, "d": Vector2i.DOWN, "l": Vector2i.LEFT, "r": Vector2i.RIGHT,
}

var session: GameSession

var _book: SkillDemoBook
var _demo: SkillDemo
var _next: int = 0
var _wait: float = 0.0
var _elapsed: float = 0.0
var _holding: bool = false
## 이어서 두는 중에 따라가는 길.
var _path: Array[Vector2i] = []
var _last_step: Vector2i = Vector2i.ZERO
var _rng: RandomNumberGenerator
var _done: bool = false


func _init(character: CharacterData, book: SkillDemoBook, base_config: GameConfig) -> void:
	_book = book
	_demo = book.find(character.id)
	_wait = book.intro_time
	var config: GameConfig = _small_config(base_config)
	_rng = RandomNumberGenerator.new()
	_rng.seed = _demo.rng_seed
	var board: Board = Board.generate(config, GameRng.derive(_demo.rng_seed, GameRng.Stream.BOARD))
	board.teleport_player(_start_cell())
	session = GameSession.new(config, _rng, board, character)
	var trigger: int = character.condition_colors[-1] if character.has_recipe() else _demo.trigger_color
	_paint(trigger, config)
	for key: StringName in _demo.tweaks:
		session.ability.set(key, _demo.tweaks[key])
	if not _demo.recipe.is_empty():
		var colors: PackedInt32Array = PackedInt32Array()
		for letter: String in _demo.recipe:
			colors.append(SkillDemo.color_of(letter, trigger, config.color_count))
		session.recipes.set_recipe_colors(0, colors)
	session.prime_ability_condition()


func advance(delta: float) -> void:
	if _done:
		return
	session.advance(delta)
	_elapsed += delta
	_wait -= delta
	if _wait > 0.0 or session.is_input_locked():
		return
	if _holding:
		session.release_hold()
		_holding = false
	if _next < _demo.moves.length():
		_wait = _play(_demo.moves[_next])
		_next += 1
	elif _is_over():
		_done = true
	elif _demo.free_play:
		_wait = _step_freely()


## 다 보여 줬다.
func is_done() -> bool:
	return _done


## 대본 한 글자. 다음 글자까지 기다릴 시간.
func _play(token: String) -> float:
	if token == ".":
		return _book.pause_time
	if token == "*":
		session.long_press()
		return _book.pause_time
	var hand: int = 1 if "^v<>".contains(token) else 0
	session.request_move(MOVES[token], hand)
	if not "udlr".contains(token):
		return _book.step_time
	session.hold_direction(MOVES[token], hand)
	_holding = true
	return _book.hold_time


func _is_over() -> bool:
	if _elapsed >= _book.max_time:
		return true
	var busy: bool = session.ability != null and session.ability.lesson_busy()
	return _elapsed >= _book.min_time and not busy


## 가장 가까운 매치로 가는 길을 한 수씩. 길이 없으면 아무 쪽으로 한 칸 (움직이다 보면 길이 생긴다).
func _step_freely() -> float:
	if _path.is_empty():
		var canonical: Callable = session.ability.canonical_color if session.ability != null else Callable()
		var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, _book.plan_depth, _book.plan_nodes, Callable(), canonical)
		if plan != null:
			_path = plan.path
		else:
			_path.append(_any_step())
	_last_step = _path.pop_front()
	session.request_move(_last_step)
	return _book.step_time


## 판 안쪽으로 가는 아무 방향. 바로 앞 수를 되돌리지 않는다.
func _any_step() -> Vector2i:
	var options: Array[Vector2i] = []
	for dir: Vector2i in Board.DIRECTIONS:
		if dir != -_last_step and session.board.is_inside(session.board.player_pos + dir):
			options.append(dir)
	return options[_rng.randi_range(0, options.size() - 1)]


func _small_config(base_config: GameConfig) -> GameConfig:
	var config: GameConfig = base_config.duplicate() as GameConfig
	config.board_size = _book.board_size
	config.refill_total_start = _book.refill_time
	config.refill_total_end = _book.refill_time
	config.coin_chance = 0.0
	return config


func _start_cell() -> Vector2i:
	for y: int in _demo.rows.size():
		var x: int = _demo.rows[y].find("P")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i.ONE * (_book.board_size / 2)


## 대본의 판을 칠한다. 능력이 판을 준비한 뒤(포세이돈 · 양손잡이)라 플레이어가 선 칸은 건너뛴다.
func _paint(trigger: int, config: GameConfig) -> void:
	for pos: Vector2i in session.board.all_positions():
		var letter: String = _demo.rows[pos.y][pos.x]
		if letter == "P" or session.board.get_cell_type(pos) == Board.CellType.PLAYER:
			continue
		var color: int = SkillDemo.color_of(letter, trigger, config.color_count)
		if letter == letter.to_lower():
			session.board.set_seed(pos, color, 0.0, _book.refill_time * 2.0)
		else:
			session.board.set_color_block(pos, color)

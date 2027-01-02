class_name TutorialDirector
extends Node
## 규칙 튜토리얼 진행 (기획서 8.8장): TutorialScript의 단계를 차례로 실행한다. 판은 본게임 세션 그대로 쓰고
## (매치·시간·씨앗·족보·금화가 본게임 규칙), 남은 시간은 흐르지 않는다. 단계가 쓰는 도구를 공개 API로 연다:
## 설명(스포트라이트 TAP)·조작 설명(ACT), 블록 모으기 퍼즐(PuzzleRunner), 자유 매치 힌트(MatchPlanner), 족보 카드·판 준비.
## GameController가 튜토리얼 판이면 begin(session)을 부르고, 이동 입력을 넘기고(intercepts_moves), 설명 중엔 판을 멈춘다(halts_game).
## 끝나거나 건너뛰면 finished. 첫 실전 판 안내(show_intro)도 여기서 띄운다.
## 캐릭터 튜토리얼(6c, CharacterTutorialBook): begin_lesson으로 같은 도구에 캐릭터별 단계를 돌리고, 끝나면 lesson_finished.
## 처음 쓰는 캐릭터에는 offer_lesson으로 "튜토리얼 / 바로 시작"을 묻는다. 그 캐릭터가 처음 일으킨 순간은
## CharacterMomentGuide가 골라 한 번씩 설명한다 — 튜토리얼 판에서도, 이어지는 실전 판(watch_moments)에서도.
## 판 위 안내 표시(힌트·연습 판 자리·수선 길)는 능력의 표시(깃발·구역)에 덧붙여 보낸다.
## 실전 판의 처음 볼 때 안내(6d): 두 족보가 같은 색을 기다리는 순간 "족보 동시 진행"을 한 번 (watch_multi_recipes).
## 규칙 튜토리얼은 HTML runRuleTut와 같게 (팀 11/06): 고정 시드 시작 판(TutorialStartBoard) → 그 판 위에 내 주변 5×5만 바꿔
## 퍼즐을 깔고(BlockPuzzle.stamp, 목표 점선 없음), 난수는 HTML과 같은 mulberry32(HtmlRng)를 이어 쓴다. 자유 매치 힌트는
## 배운 모양만(TutorialPlanner), 매치마다 Good · Great! · Awesome!.

signal finished
## 튜토리얼이 막 끝나려 한다 (finished · lesson_finished보다 먼저). 기록은 이 신호를 듣는다 — 뒤의 신호는 판이나 화면을 바로 바꾼다.
signal ending
## 캐릭터 튜토리얼이 끝났다 (끝까지 또는 건너뛰기) — 실전 판으로.
signal lesson_finished
## 처음 쓰는 캐릭터의 "튜토리얼"을 골랐다 — 그 캐릭터의 시작 판으로 다시 깔고 튜토리얼을 시작한다 (GameController).
signal lesson_requested
## 단계가 시작됐다 (index = 0부터).
signal step_started(index: int, step: TutorialStep)
## 막혀서 안내를 띄웠다.
signal stuck_guided
## 처음 쓰는 캐릭터의 질문에 답했다 (true = 튜토리얼, false = 바로 시작).
signal offer_answered(wants_lesson: bool)
## 마지막 튜토리얼이 건너뛰기로 끝났는지 (체험 판은 건너뛰면 바로 나간다).
var skipped: bool = false

## 매치 한 번의 정보 (단계가 목표를 센다).
class MatchInfo:
	var color: int = Board.NO_COLOR
	## 이 매치로 진행된 족보 장 수, 완성된 장 수.
	var advanced: int = 0
	var completed: int = 0
	## 매치 전 첫 족보의 다음 색.
	var next_before: int = Board.NO_COLOR

## 연습 판 창 크기 (CharacterLessonStep.practice_rows).
const PRACTICE_SIZE: int = 5

@export var tutorial: TutorialScript
## 캐릭터 튜토리얼 (비어 있으면 캐릭터 튜토리얼 없음).
@export var lessons: CharacterTutorialBook
## 처음 볼 때 안내 문구.
@export var tips: FirstViewTips
@export var book: PuzzleBook
@export var board_channel: BoardChannel
@export var spotlight: SpotlightOverlay
@export var hud: Hud
@export var board_view: BoardView
@export var result_panel: PuzzleResultPanel
## 자유 매치: 가만히 있으면 이만큼 뒤 힌트(초), 힌트 탐색 깊이·노드 수.
@export var hint_idle: float = 6.0
@export var plan_depth: int = 8
@export var plan_nodes: int = 20000
## 단계 배너가 떠 있는 시간(초), 씨앗이 하나씩 자라는 간격(초).
@export var banner_time: float = 1.1
## 설명이 캐릭터 줄을 밝히는 중 (줄 테두리 맥박, HTML ctPulse).
var _chr_lit: bool = false
@export var seed_grow_delay: float = 0.9
@export var seed_grow_gap: float = 0.35

var session: GameSession
var running: bool = false
## 첫 실전 판 안내만 띄우는 중.
var intro_only: bool = false
var step_index: int = -1
## 지금 돌리는 캐릭터 튜토리얼 (규칙 튜토리얼이면 null).
var lesson: CharacterTutorial
## 처음 일어난 순간 설명 (캐릭터 튜토리얼과 이어지는 실전 판).
var guide: CharacterMomentGuide

var _step: TutorialStep
var _steps: Array[TutorialStep] = []
var _advance_pending: bool = false
var _letters: Dictionary[String, int] = {}
var _rng: RandomNumberGenerator
var _caption_mode: SpotlightOverlay.Mode = SpotlightOverlay.Mode.TAP
var _caption_head: String = ""
var _caption_text: String = ""
var _caption_holes: PackedStringArray = PackedStringArray()
## 순간 설명이 떠 있다 (누르면 앞의 설명으로 돌아간다).
## 발동 배너(BoardTheme.ability_banner_duration)가 사라진 뒤 설명을 띄우기까지(초).
const BANNER_WAIT: float = 1.2
var _moment_open: bool = false
## 발동 배너가 지나간 뒤에 띄우려고 기다리는 순간 설명.
var _pending_moment: TutorialMoment = null
var _pending_in: float = 0.0
var _moment_holes: PackedStringArray = PackedStringArray()
## 첫 사용 질문이 떠 있다.
var _offer: CharacterTutorial
var _runner: PuzzleRunner
var _puzzle_label: String = ""
var _puzzle_sub: String = ""
## 설명 칸에 퍼즐 줄(수 · 되돌리기 · 처음부터)을 보이는지. 캐릭터 튜토리얼의 "매치해 보세요"는 퍼즐이 아니라서 뺀다 (E62).
var _shows_puzzle_bar: bool = true
var _puzzle_holes: PackedStringArray = PackedStringArray()
var _puzzle_caption: String = ""
var _hold_seeds: bool = false
## 캐릭터 튜토리얼 시작 판에 미리 깐 발동해 보기 퍼즐 (prepare_lesson_board, 발동해 보기가 판을 바꾸지 않고 그대로 쓴다).
var _prepared_stamp: BlockPuzzle.Stamp
var _prepared_seeds: bool = false
## 시작 판에 깔아 둔 연습 블록 색.
var _practice_color: int = Board.NO_COLOR
var _banner_left: float = -1.0
var _banner_then: Callable
var _free: bool = false
var _free_hints: bool = false
var _free_filter: Callable
var _idle: float = 0.0
var _hint_level: int = 0
var _grow_queue: Array[Vector2i] = []
var _grow_wait: float = 0.0
var _pending_match: MatchInfo
## 판 위 안내: 연습 판 자리 / 힌트·첫 수 화살표(이동하면 지운다) / 수선 길.
var _guide_marks: Array[BoardMark] = []
var _hint_marks: Array[BoardMark] = []
var _ring_marks: Array[BoardMark] = []
## 족보 동시 진행 안내를 기다린다 (본 기록을 적을 저장).
var _multi_store: TutorialStore
## 규칙 튜토리얼: HTML 난수(고정 시드에서 이어 씀)와 배운 모양 계산. 캐릭터 튜토리얼이면 null.
var _pick: HtmlRng
var planner: TutorialPlanner
var _rule_free: bool = false
var _moves_total: int = 0
var _seg_start: int = 0
var _seg_best: int = 0
var _segment_pending: bool = false
## 퍼즐을 깐 뒤 조작을 받기까지 남은 시간(초, HTML 첫 판 800ms). 음수면 없음.
var _start_delay: float = -1.0
## 첫 판 손가락 안내 방향 (없으면 ZERO), 손가락 안내 동안의 문구.
var _swipe_dir: Vector2i = Vector2i.ZERO
## 풀린 첫 매치를 멈추고 띄울 설명 (HTML holdM). 떠 있는 동안 _holding.
var _hold_text: String = ""
## 멈춤 설명이 밝힐 곳 (비면 내 주변 4칸).
var _hold_holes: PackedStringArray = PackedStringArray()
var _holding: bool = false
## 시간 설명 단계: 남은 시간이 흐른다 (HTML timeOn).
var _time_running: bool = false
## 캐릭터 튜토리얼: 0초에서 멈춰 있다.
var _time_floored: bool = false
## 설명 칸 아이콘과 진행 막대 (HTML icon · pre). 단계가 바뀌면 지운다.
var _icon: CaptionIcon.Kind = CaptionIcon.Kind.NONE
var _icon_colors: PackedInt32Array = PackedInt32Array()
var _progress: Vector2i = Vector2i.ZERO
## 퍼즐 줄 (설명 칸 안, HTML #tspCap .pzf).
var puzzle_bar: TutorialPuzzleBar
var _puzzle_caption_open: bool = false


func _ready() -> void:
	puzzle_bar = spotlight.foot() if spotlight != null else null


# --- 시작 · 끝 --------------------------------------------------------------------

## 튜토리얼 판의 세션으로 처음부터 시작한다 (다시 시작하면 새 세션으로 다시 부른다).
func begin(p_session: GameSession) -> void:
	_start_steps(p_session, tutorial.steps, null)
	var start: TutorialStartBoard = TutorialStartBoard.find(tutorial.start_seed, session.board.size, session.get_config().color_count) \
		if tutorial.start_seed > 0 else null
	if start != null:
		start.apply_to(session.board)
		session.notify_board_rearranged()
		_pick = start.rng
	else:
		_pick = HtmlRng.new(_rng.randi())
	planner = TutorialPlanner.new(session.board, session.get_config().color_count, _pick)
	clear_cards()


## 캐릭터 튜토리얼을 처음부터 (튜토리얼 판의 세션). 남은 시간은 실제로 흐르고, 0초가 되면 멈췄다가 매치로 시간을 얻으면
## 다시 흐른다 (판이 끝나지 않는다, E55). practice면 체험 판의 "준비 끝" 글.
## explain = 덧붙일 처음 설명 (CharacterTutorialBook.INTRO_*).
## 캐릭터 튜토리얼 시작 판을 화면에 그리기 전에 준비한다: 발동형이면 발동해 보기 퍼즐의 모을 블록 4칸을 처음부터 깔아 두고,
## 볼 곳 준비가 씨앗을 심으면 그 씨앗도 처음부터 심어 둔다. 튜토리얼 중 판이 바뀌어 보이지 않게 (E55).
## GameController가 판을 채널에 넘기기 전에 부른다. 그 뒤 begin_lesson.
func prepare_lesson_board(p_session: GameSession, p_lesson: CharacterTutorial) -> void:
	_prepared_stamp = null
	_prepared_seeds = false
	if p_lesson == null:
		return
	_connect_session(p_session)
	_rng = GameRng.derive(p_session.base_seed, GameRng.Stream.TUTORIAL)
	var keep_out: Rect2i = Rect2i()
	var target: int = Board.NO_COLOR
	if p_session.ability_recipe != null:
		var recipe: RecipeSet.Recipe = p_session.ability_recipe
		target = recipe.colors[recipe.length() - 1]  # 발동해 보기는 족보 마지막 한 칸 (prime_ability_condition)
		keep_out = BlockPuzzle.stamp_window(p_session.board, lessons.trigger_puzzle)
		if p_lesson.before_trigger != null and p_lesson.before_trigger.seeds > 0:
			plant_seeds(p_lesson.before_trigger.seeds)
			_prepared_seeds = true
		_prepared_stamp = BlockPuzzle.stamp_targets(p_session.board, lessons.trigger_puzzle, target, p_session.get_config().color_count, _rng)
		_prepared_stamp.changed.clear()  # 처음부터 깔려 있어 튀어나오지 않는다
	for step: CharacterLessonStep in p_lesson.lessons:
		if not step.practice_rows.is_empty():
			_lay_practice_blocks(step.practice_rows, step.practice_at_top, keep_out, target)


## 연습 블록으로 깔아 둔 색 (없으면 NO_COLOR, 시작 판 점검용).
func practice_color() -> int:
	return _practice_color


## 시작 판에 깔아 둔 발동해 보기 모양 (상시형이면 null, 시작 판 점검용).
func prepared_stamp() -> BlockPuzzle.Stamp:
	return _prepared_stamp


## 연습 블록을 시작 판에 깔아 둔다 (prepare_lesson_board): 판 가운데(at_top이면 맨 위 줄) 창의 A = 같은 색(avoid가 아닌 무작위),
## . 칸이 그 색이면 다른 색으로. 나는 옮기지 않고, 내 칸 · 내 옆 칸 · keep_out(발동해 보기 자리)은 건드리지 않는다.
func _lay_practice_blocks(rows: PackedStringArray, at_top: bool, keep_out: Rect2i, avoid: int) -> void:
	var board: Board = session.board
	var origin: Vector2i = _practice_origin(at_top)
	var colors: Array[int] = _other_colors(avoid)
	_practice_color = colors[_rng.randi_range(0, colors.size() - 1)]
	var others: Array[int] = _other_colors(_practice_color)
	var player: Vector2i = board.player_pos
	for y: int in rows.size():
		for x: int in rows[y].length():
			var pos: Vector2i = origin + Vector2i(x, y)
			if not board.is_inside(pos) or keep_out.has_point(pos) or pos == player or board.neighbors(player).has(pos):
				continue
			if rows[y][x] == "A":
				board.set_color_block(pos, _practice_color)
			elif board.get_cell_type(pos) == Board.CellType.COLOR_BLOCK and board.get_color(pos) == _practice_color:
				board.set_color_block(pos, others[_rng.randi_range(0, others.size() - 1)])


func _practice_origin(at_top: bool) -> Vector2i:
	var size: int = session.board.size
	return Vector2i((size - PRACTICE_SIZE) / 2, 0 if at_top else (size - PRACTICE_SIZE) / 2)


func begin_lesson(p_session: GameSession, p_lesson: CharacterTutorial, practice: bool = false, explain: PackedStringArray = PackedStringArray()) -> void:
	_start_steps(p_session, lessons.steps_for(p_lesson, p_session.character, practice, explain), p_lesson)
	session.frozen_clocks.erase(TimedSystem.Clock.TIMER)
	if _prepared_seeds:  # 미리 심은 씨앗은 발동해 보기가 끝날 때까지 그대로 (release_held_seeds)
		session.frozen_clocks.append(TimedSystem.Clock.REFILL)
	_time_running = true
	_time_floored = false
	if session.ability != null:
		session.ability.lesson_preview = true  # 첫 발동은 미리 보여 주고 설명을 닫으면 실행 (예지안)
	skipped = false
	guide = CharacterMomentGuide.new(p_lesson, p_session.character.has_recipe())


## 캐릭터 튜토리얼을 마치고 온 실전 판: 남은 순간 설명만 이어서.
func watch_moments(p_session: GameSession, p_guide: CharacterMomentGuide) -> void:
	_connect_session(p_session)
	running = false
	lesson = null
	_reset_tools()
	guide = p_guide


## 처음 쓰는 캐릭터: "튜토리얼 / 바로 시작"을 묻는다 (판은 첫 이동 전이라 멈춰 있다). 튜토리얼을 고르면 lesson_requested.
func offer_lesson(p_session: GameSession, p_lesson: CharacterTutorial) -> void:
	_connect_session(p_session)
	running = false
	lesson = null
	guide = null
	_reset_tools()
	_offer = p_lesson
	_caption_holes = PackedStringArray(["chr"])
	spotlight.open(SpotlightOverlay.Mode.TAP, p_session.character.display_name, "%s\n%s" % [p_session.character.ability_name, p_session.character.player_summary()],
		holes_for(_caption_holes), lessons.offer_button, false, false, lessons.offer_skip_button)


## 실전 판: 두 족보가 같은 색을 기다리는 순간 "족보 동시 진행"을 한 번 띄운다 (판이 시작된 뒤, 튜토리얼 중이 아닐 때).
func watch_multi_recipes(p_session: GameSession, store: TutorialStore) -> void:
	_connect_session(p_session)
	_multi_store = store if tips != null and not store.has_seen(TutorialStore.SEEN_MULTI_RECIPES) else null


## 설명 한 장 (TAP, 판을 멈춘다). 누르면 닫히고 앞의 조작 설명이 있으면 다시 띄운다. 띄웠으면 true.
func show_notice(head: String, text: String, holes: PackedStringArray) -> bool:
	if _moment_open or _offer != null or (spotlight.is_open() and spotlight.is_blocking()):
		return false
	_moment_open = true
	_moment_holes = holes
	if puzzle_bar != null:
		puzzle_bar.visible = false  # 퍼즐 줄은 퍼즐 조작 설명에만
	if running and lesson != null:
		_emit_marks()  # 퍼즐이 끝나며 지운 능력 강조(연금술사의 바뀐 블록)를 설명과 함께 다시 보인다
	spotlight.open(SpotlightOverlay.Mode.TAP, head, text, holes_for(_moment_holes), "", false)
	return true


## 첫 실전 판 안내 (시간·족보 카드를 밝히는 설명 한 장, 누르면 시작).
func show_intro(p_session: GameSession) -> void:
	_connect_session(p_session)
	running = true
	intro_only = true
	lesson = null
	_reset_tools()
	say(tutorial.real_game_head, tutorial.real_game_text, PackedStringArray(["time", "cards"]), "시작")


## 건너뛰기: 남은 단계 없이 끝낸다.
func skip() -> void:
	if running:
		skipped = true
		_complete()


## 캐릭터 튜토리얼의 시작 판 seed (캐릭터마다 정한 값, 없으면 공통 값). 튜토리얼 동안 판을 통째로 바꾸지 않는다 (E55).
func lesson_seed(id: StringName) -> int:
	var found: CharacterTutorial = lesson_for(id)
	if found != null and found.start_seed != 0:
		return found.start_seed
	return lessons.start_seed if lessons != null else 0


func is_running() -> bool:
	return running


## 지금 캐릭터 튜토리얼을 돌리는 중인지.
func is_lesson() -> bool:
	return running and lesson != null


## 첫 사용 질문이 떠 있는지.
func is_offering() -> bool:
	return _offer != null


## 순간 설명이 떠 있는지.
func is_moment_open() -> bool:
	return _moment_open


## 캐릭터의 튜토리얼 (없으면 null).
func lesson_for(id: StringName) -> CharacterTutorial:
	return lessons.find(id) if lessons != null else null


## 설명·배너·결과 카드·순간 설명·첫 사용 질문이 떠 있어 판(시간·씨앗·능력)을 멈춰야 하는지.
func halts_game() -> bool:
	if _moment_open or _offer != null or _pending_moment != null:
		return true
	return running and (spotlight.is_blocking() or result_panel.visible or _banner_left >= 0.0 or _holding)


## 이동 입력을 튜토리얼이 받는지 (퍼즐 중이거나 판이 멈췄을 때).
func intercepts_moves() -> bool:
	return halts_game() or (running and _runner != null)


func handle_move(dir: Vector2i) -> void:
	if _runner == null or halts_game() or _start_delay >= 0.0:
		return
	var from: Vector2i = session.board.player_pos
	_runner.step(dir)
	if session.board.player_pos == from:
		return
	session.start()  # HTML pzStep의 begin(): 퍼즐 수도 판 시계를 시작한다
	if planner != null:
		planner.note_move(from)
	if _swipe_dir != Vector2i.ZERO:  # 첫 수를 두면 손가락 안내를 지우고 판의 안내 문구로
		_swipe_dir = Vector2i.ZERO
		_runner.extra_marks = []
		_runner.refresh_marks()
		_puzzle_caption = ""
		show_puzzle_caption()


## 지금 단계 (테스트·스모크용).
func current_step() -> TutorialStep:
	return _step


func runner() -> PuzzleRunner:
	return _runner


## 퍼즐을 깔고 조작을 받기 전 (HTML 첫 판 800ms).
func is_waiting_to_start() -> bool:
	return _start_delay >= 0.0


func finish_step() -> void:
	_advance_pending = true


func _start_steps(p_session: GameSession, steps: Array[TutorialStep], p_lesson: CharacterTutorial) -> void:
	_connect_session(p_session)
	session.frozen_clocks = [TimedSystem.Clock.TIMER] as Array[TimedSystem.Clock]
	session.coins.enabled = false  # HTML maybeCoin: 튜토리얼 중에는 금화가 생기지 않는다 (금화 퍼즐만)
	_rng = GameRng.derive(session.base_seed, GameRng.Stream.TUTORIAL)
	_pick = null
	planner = null
	_moves_total = 0
	running = true
	intro_only = false
	step_index = -1
	_steps = steps
	lesson = p_lesson
	guide = null
	_reset_tools()
	_advance_pending = true


func _complete() -> void:
	if not intro_only:
		ending.emit()
	running = false
	var was_lesson: bool = lesson != null
	lesson = null
	_reset_tools()
	spotlight.close()
	if session != null:
		session.frozen_clocks = [] as Array[TimedSystem.Clock]
		session.ability_paused = false
		if session.ability != null:  # 규칙 튜토리얼은 기본 캐릭터 (능력 없음)
			session.ability.lesson_preview = false
			session.ability.release_lesson_hold(session)
	_step = null
	if was_lesson:
		lesson_finished.emit()
	else:
		finished.emit()


func _start_next() -> void:
	step_index += 1
	if intro_only or step_index >= _steps.size():
		_complete()
		return
	_caption_holes = PackedStringArray()
	_icon = CaptionIcon.Kind.NONE
	_progress = Vector2i.ZERO
	_step = _steps[step_index]
	session.ability_paused = false
	step_started.emit(step_index, _step)
	_step.start(self)


func _process(delta: float) -> void:
	if hud != null and spotlight != null:
		hud.highlight_character(_chr_lit and spotlight.is_open())
	if spotlight.is_open():
		spotlight.update_holes(holes_for(_moment_holes if _moment_open else _caption_holes))
	_tick_pending_moment(delta)
	if not running:
		return
	if _advance_pending and _pending_moment == null:  # 발동 설명이 뜰 때까지 다음 단계를 미룬다
		_advance_pending = false
		_start_next()
		if not running:
			return
	_grow_seeds(delta)
	if _time_running:
		_hold_time_at_zero()
	if _start_delay >= 0.0:
		_start_delay -= delta
		if _start_delay < 0.0:
			_open_puzzle()
		return
	if _segment_pending and not halts_game():
		_segment_pending = false
		if _rule_free:
			_ensure_shapes()
			_new_segment()
	if _banner_left >= 0.0:
		_banner_left -= delta
		if _banner_left < 0.0:
			_banner_left = -1.0
			_banner_then.call(self)
		return
	if halts_game():
		return
	if _runner != null:
		_runner.advance(delta)
	if _free and _rule_free:
		_rule_idle_hints(delta)
	elif _free and _free_hints:
		_idle_hints(delta)
	if _step != null:
		_step.tick(self, delta)


# --- 설명 ------------------------------------------------------------------------

## 설명 한 장 (TAP): 누르면 지금 단계의 on_tap.
func say(head: String, text: String, holes: PackedStringArray, button: String = "", top: bool = false) -> void:
	_puzzle_caption_open = false
	if puzzle_bar != null:
		puzzle_bar.visible = false  # HTML: 퍼즐 줄은 퍼즐 조작 설명에만
	_remember_caption(SpotlightOverlay.Mode.TAP, head, text, holes)
	spotlight.open(SpotlightOverlay.Mode.TAP, head, text, holes_for(holes), button, true, top)
	_decorate_caption()


## 조작 설명 (ACT): 판을 직접 조작한다.
func act(head: String, text: String, holes: PackedStringArray) -> void:
	_puzzle_caption_open = false
	if puzzle_bar != null:
		puzzle_bar.visible = false
	_remember_caption(SpotlightOverlay.Mode.ACT, head, text, holes)
	spotlight.open(SpotlightOverlay.Mode.ACT, head, text, holes_for(holes))
	_decorate_caption()


## 다음 설명 칸의 아이콘 (DOTS면 첫 족보 색, SHAPE면 colors의 첫 색). 떠 있는 칸에도 바로 적용한다.
func caption_icon(kind: CaptionIcon.Kind, colors: PackedInt32Array = PackedInt32Array()) -> void:
	_icon = kind
	_icon_colors = colors
	if kind == CaptionIcon.Kind.DOTS and colors.is_empty() and session.recipes.slot_count() > 0:
		_icon_colors = session.recipes.recipes[0].colors
	if spotlight.is_open():
		_decorate_caption()


func _decorate_caption() -> void:
	spotlight.set_icon(_icon, _icon_colors)
	spotlight.set_progress(_progress.x, _progress.y)


func set_caption(text: String) -> void:
	_caption_text = text
	if not _moment_open:
		spotlight.set_text(text)


## 단계 배너 (잠깐 판을 멈춘다), 끝나면 then(director).
func banner(title: String, sub: String, then: Callable) -> void:
	_remember_caption(SpotlightOverlay.Mode.ACT, title, sub, PackedStringArray())
	spotlight.open(SpotlightOverlay.Mode.ACT, title, sub, [] as Array[Rect2], "", true)
	_banner_left = banner_time
	_banner_then = then


## 칭찬 한마디. grade 0~2(Good · Great! · Awesome!)는 플레이어 칸 위로 떠오르고(HTML tutCheer, 효과 줄이기면 메시지 줄),
## 등급 없는 칭찬 글은 메시지 줄.
func cheer(text: String, grade: int = -1) -> void:
	if session == null or text.is_empty():
		return
	if grade >= 0 and hud != null and board_view != null:
		hud.cheer(text, grade, board_view.cell_center(session.board.player_pos))
		return
	session.announce(text)


## 캐릭터 튜토리얼 활용 연습 제목 ("시계공 · 활용").
func lesson_head() -> String:
	return lessons.lesson_head.replace("%s", session.character.display_name)


## 문구의 {A} {B} {C} {A을} {next}를 채운다.
func fill(template: String) -> String:
	var out: String = template
	for key: String in ["A", "B", "C"]:
		var word: String = TutorialDirector.color_name(letter(key))
		out = out.replace("{%s을}" % key, TutorialDirector.with_object_particle(word)).replace("{%s}" % key, word)
	return out.replace("{next}", TutorialDirector.color_name(first_recipe_next()))


static func color_name(color: int) -> String:
	return Board.COLOR_NAMES[color] if color >= 0 and color < Board.COLOR_NAMES.size() else "다른"


## 받침이 있으면 "을", 없으면 "를".
static func with_object_particle(word: String) -> String:
	if word.is_empty():
		return word
	var code: int = word.unicode_at(word.length() - 1) - 0xAC00
	return word + ("을" if code >= 0 and code < 11172 and code % 28 != 0 else "를")


## 스포트라이트가 밝힐 자리 (캔버스 좌표).
func holes_for(names: PackedStringArray) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	_chr_lit = names.has("chr")
	for target: String in names:
		if target == "board" or target == "player":  # HTML: 판 전체·내 칸은 강조하지 않음
			continue
		match target:
			"cards", "chr", "chr_recipe", "score", "coin", "time", "card:0", "card:1", "card:2":
				rects.append_array(hud.target_rects(target))
			"player":
				rects.append(board_view.cells_rect([session.board.player_pos] as Array[Vector2i]))
			"player_area":  # HTML hPlayer: 내 칸 둘레 3×3
				var at: Vector2i = session.board.player_pos
				var last_cell: int = session.board.size - 1
				rects.append(board_view.cells_rect([Vector2i(maxi(at.x - 1, 0), maxi(at.y - 1, 0)),
					Vector2i(mini(at.x + 1, last_cell), mini(at.y + 1, last_cell))] as Array[Vector2i]))
			"board":
				var last: Vector2i = Vector2i.ONE * (session.board.size - 1)
				rects.append(board_view.cells_rect([Vector2i.ZERO, last] as Array[Vector2i]))
			"hint":  # 매치까지 갈 길 (show_match_path)
				var hint_cells: Array[Vector2i] = []
				for mark: BoardMark in _hint_marks:
					hint_cells.append_array(mark.cells if not mark.cells.is_empty() else [mark.rect.position] as Array[Vector2i])
				if not hint_cells.is_empty():
					rects.append(board_view.cells_rect(hint_cells))
			"marks":
				for mark: BoardMark in session.board_marks():
					rects.append(board_view.cells_rect([mark.rect.position, mark.rect.end - Vector2i.ONE] as Array[Vector2i]))
			"puzzle":
				if _runner != null:
					rects.append(board_view.cells_rect(_window_cells()))
			"board_coins":
				for pos: Vector2i in session.board.all_positions():
					if session.board.has_coin(pos):
						rects.append(board_view.cells_rect([pos] as Array[Vector2i]))
			"seeds":
				var seeds: Array[Vector2i] = session.board.positions_of_type(Board.CellType.SEED)
				if not seeds.is_empty():
					rects.append(board_view.cells_rect(seeds))
	var shown: Array[Rect2] = []
	for rect: Rect2 in rects:
		if rect.size != Vector2.ZERO:
			shown.append(rect)
	return shown


func _remember_caption(mode: SpotlightOverlay.Mode, head: String, text: String, holes: PackedStringArray) -> void:
	_caption_mode = mode
	_caption_head = head
	_caption_text = text
	_caption_holes = holes


## 순간 설명을 닫고 앞의 설명을 다시 띄운다.
func _close_moment() -> void:
	if running and lesson != null:
		session.ability.release_lesson_hold(session)  # 미리 보여 준 발동을 이제 실행 (예지안 모양이 한꺼번에 매치)
	_moment_open = false
	_moment_holes = PackedStringArray()
	if running and _caption_mode == SpotlightOverlay.Mode.ACT and _banner_left < 0.0 and not _puzzle_caption_is_stale():
		spotlight.open(SpotlightOverlay.Mode.ACT, _caption_head, _caption_text, holes_for(_caption_holes))
		_decorate_caption()
		_on_puzzle_changed()  # 퍼즐 중이면 퍼즐 줄도 다시
	else:
		spotlight.close()


## 순간 설명이 뜨는 사이 퍼즐이 풀렸거나 연습 목표를 채웠으면 앞의 설명은 더 이상 맞지 않는다 (닫을 때 다시 띄우면 잠깐 깜빡인다).
func _puzzle_caption_is_stale() -> bool:
	if _step != null and _step.is_finishing():
		return true
	return _puzzle_caption_open and _runner != null and not _runner.is_playing()


# --- 판 · 족보 --------------------------------------------------------------------

func letter(key: String) -> int:
	return _letters.get(key, Board.NO_COLOR)


func random_color() -> int:
	if _pick != null:
		return _pick.rnd(session.get_config().color_count)
	return _rng.randi_range(0, session.get_config().color_count - 1)


## HTML otherThan: xs가 아닌 색 중 무작위.
func other_color(excluded: Array[int]) -> int:
	var choices: Array[int] = []
	for color: int in session.get_config().color_count:
		if not excluded.has(color):
			choices.append(color)
	if _pick != null:
		return choices[_pick.rnd(choices.size())]
	return choices[_rng.randi_range(0, choices.size() - 1)]


## 규칙 튜토리얼 족보 카드 (HTML cards()): [가장 빨리 배운 모양으로 매치할 색, 다른 색] + [다른 색 3칸].
func make_rule_cards() -> void:
	var a: int = planner.plan_color() if planner != null else random_color()
	var b: int = other_color([a] as Array[int])
	var c: int = other_color([a] as Array[int])
	var c2: int = other_color([c] as Array[int])
	var list: Array[PackedInt32Array] = [PackedInt32Array([a, b]), PackedInt32Array([c, c2, random_color()])]
	session.recipes.replace_all(list)
	_emit_recipes()


## 퍼즐이 모을 색 (HTML tg): 카드가 없으면 무작위, 다 찼으면 카드를 새로 깔고, 첫 족보가 기다리는 색.
func recipe_target() -> int:
	if session.recipes.slot_count() == 0:
		return random_color()
	if recipe_nexts().is_empty():
		make_rule_cards()
	return recipe_nexts()[0]


## 튜토리얼 시간은 0초가 돼도 끝나지 않는다 (HTML): 규칙 튜토리얼은 거기서 멈추고, 캐릭터 튜토리얼은 멈췄다가 시간을 얻으면 다시 흐른다.
func _hold_time_at_zero() -> void:
	if lesson == null:
		if session.remaining_time() < 0.25:
			stop_tutorial_time()
		return
	if not _time_floored and session.remaining_time() < 0.25:
		_time_floored = true
		session.frozen_clocks.append(TimedSystem.Clock.TIMER)
	elif _time_floored and session.remaining_time() > 1.0:
		_time_floored = false
		session.frozen_clocks.erase(TimedSystem.Clock.TIMER)


## 시간 설명: 남은 시간을 제한시간 × ratio로 맞추고 흐르게 한다 (HTML timeLeft = fix × 0.6, timeOn).
func run_tutorial_time(ratio: float) -> void:
	session.set_remaining_time(roundf(session.get_config().game_duration * ratio))
	session.frozen_clocks.erase(TimedSystem.Clock.TIMER)
	_time_running = true


func stop_tutorial_time() -> void:
	_time_running = false
	if not session.frozen_clocks.has(TimedSystem.Clock.TIMER):
		session.frozen_clocks.append(TimedSystem.Clock.TIMER)


## 발동해 보기 퍼즐이 깔릴 자리(내 주변 5×5) 밖에 씨앗을 count개 심고 자라지 않게 묶어 둔다 (release_held_seeds로 푼다).
func plant_seeds(count: int) -> void:
	var board: Board = session.board
	var window: Rect2i = BlockPuzzle.stamp_window(board, lessons.trigger_puzzle)
	var cells: Array[Vector2i] = []
	for pos: Vector2i in board.positions_of_type(Board.CellType.COLOR_BLOCK):
		if not window.has_point(pos):
			cells.append(pos)
	GameRng.shuffle(cells, _rng)
	var seeded: Array[Vector2i] = cells.slice(0, count)
	session.refill.plant(seeded, random_color(), 0.0)
	for pos: Vector2i in seeded:  # 대기를 건너뛰고 절반쯤 자란 모습으로 보이게
		var cell: BoardCell = board.get_cell(pos)
		cell.start_growing(cell.seed_grow_duration * 0.5)
	session.cells_changed.emit(seeded)
	if not session.frozen_clocks.has(TimedSystem.Clock.REFILL):
		session.frozen_clocks.append(TimedSystem.Clock.REFILL)


## 시작 판에 씨앗을 미리 심어 두었는지 (prepare_lesson_board).
func has_prepared_seeds() -> bool:
	return _prepared_seeds


## 묶어 둔 씨앗을 평소처럼 자라게 한다 (HTML: 자라는 칸 설명 뒤 p.at = gclock).
func release_held_seeds() -> void:
	_hold_seeds = false
	_prepared_seeds = false
	session.frozen_clocks.erase(TimedSystem.Clock.REFILL)


## 글자 색을 새로 고른다: A = 지금 판에서 가장 빨리 매치할 수 있는 색(from_plan) 또는 무작위, B · C = 다른 색.
func pick_letters(from_plan: bool) -> void:
	var a: int = random_color()
	if from_plan:
		var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, plan_depth - 1, plan_nodes)
		if plan != null:
			a = plan.color
	_letters = {"A": a}
	var others: Array[int] = _other_colors(a)
	GameRng.shuffle(others, _rng)
	_letters["B"] = others[0] if others.size() > 0 else a
	_letters["C"] = others[1] if others.size() > 1 else _letters["B"]


## 족보 카드를 글자 색으로 깐다 (keep_letters가 아니면 글자를 무작위로 새로 고른다).
func set_letter_cards(specs: Array[PackedStringArray], progress: PackedInt32Array, keep_letters: bool) -> void:
	if not keep_letters:
		pick_letters(false)
	var list: Array[PackedInt32Array] = []
	for spec: PackedStringArray in specs:
		var colors: PackedInt32Array = PackedInt32Array()
		for key: String in spec:
			colors.append(letter(key))
		list.append(colors)
	session.recipes.replace_all(list, progress)
	_emit_recipes()


func clear_cards() -> void:
	session.recipes.replace_all([] as Array[PackedInt32Array])
	_emit_recipes()


## 지금 족보를 모두 한 칸 남게 채운다 (HTML tCardsNear).
func fill_cards_near() -> void:
	var list: Array[PackedInt32Array] = []
	var progress: PackedInt32Array = PackedInt32Array()
	for recipe: RecipeSet.Recipe in session.recipes.recipes:
		list.append(recipe.colors)
		progress.append(maxi(recipe.progress, recipe.length() - 1))
	session.recipes.replace_all(list, progress)
	_emit_recipes()


## 첫 족보를 [A, A, B]로 (A = 지금 판에서 가장 빨리 매치할 수 있는 색), 나머지 족보는 그대로 (쌍둥이 연습).
func set_twin_cards() -> void:
	pick_letters(true)
	var list: Array[PackedInt32Array] = []
	for recipe: RecipeSet.Recipe in session.recipes.recipes:
		list.append(recipe.colors)
	var twin: PackedInt32Array = PackedInt32Array([letter("A"), letter("A"), letter("B")])
	if list.is_empty():
		list.append(twin)
	else:
		list[0] = twin
	session.recipes.replace_all(list)
	_emit_recipes()


## 첫 족보의 다음 색 (카드가 없거나 다 찼으면 NO_COLOR).
func first_recipe_next() -> int:
	if session.recipes.slot_count() == 0 or session.recipes.recipes[0].is_complete():
		return Board.NO_COLOR
	return session.recipes.recipes[0].next_color()


## 모든 족보의 다음 색.
func recipe_nexts() -> Array[int]:
	var nexts: Array[int] = []
	for recipe: RecipeSet.Recipe in session.recipes.recipes:
		if not recipe.is_complete():
			nexts.append(recipe.next_color())
	return nexts


## 실제 판처럼 새로 섞는다 (플레이어 가운데, 시작 자리 매치 없음).
func random_board() -> void:
	var fresh: Board = Board.generate(session.get_config(), _rng)
	for pos: Vector2i in fresh.all_positions():
		if fresh.get_cell_type(pos) != Board.CellType.PLAYER:
			session.board.set_color_block(pos, fresh.get_color(pos))
	session.board.set_player(fresh.player_pos)
	session.notify_board_rearranged()


## 캐릭터 튜토리얼 연습 판의 안내 표시 (블록은 prepare_lesson_board가 시작 판에 미리 깔아 둔다 — 판을 바꾸지 않는다).
## 판 가운데(at_top이면 맨 위 줄) 창 기준 marks의 C = 설 칸, S = 모을 자리, T = 빛나게 강조할 블록, arrow = 내 칸에서 첫 수 방향 (0이면 없음).
func show_practice_marks(marks: PackedStringArray, arrow: Vector2i, at_top: bool) -> void:
	var origin: Vector2i = _practice_origin(at_top)
	var player: Vector2i = session.board.player_pos
	var guide_marks: Array[BoardMark] = []
	for y: int in marks.size():
		for x: int in marks[y].length():
			match marks[y][x]:
				"C":
					guide_marks.append(BoardMark.at_cell(BoardMark.Kind.GOAL_CENTER, origin + Vector2i(x, y)))
				"S":
					guide_marks.append(BoardMark.at_cell(BoardMark.Kind.GOAL_SLOT, origin + Vector2i(x, y)))
				"T":
					guide_marks.append(BoardMark.at_cell(BoardMark.Kind.TARGET, origin + Vector2i(x, y)))
	if arrow != Vector2i.ZERO:
		var mark: BoardMark = BoardMark.at_cell(BoardMark.Kind.ARROW, player + arrow)
		mark.direction = arrow
		guide_marks.append(mark)
	show_guide_marks(guide_marks)


## 내 칸에서 시작하는 size×size 정사각형 테두리 길 (수선사 연습). 0이면 지운다.
func show_ring(size: int) -> void:
	_ring_marks.clear()
	if size > 1:
		_ring_marks.append(BoardMark.path(TutorialDirector.ring_path(session.board.player_pos, size, session.board.size)))
	_emit_marks()


## start를 꼭짓점으로 판 안쪽으로 그리는 size×size 테두리 한 바퀴 (시작 칸으로 돌아온다).
static func ring_path(start: Vector2i, size: int, board_size: int) -> Array[Vector2i]:
	var span: int = size - 1
	var dx: int = 1 if start.x + span < board_size else -1
	var dy: int = 1 if start.y + span < board_size else -1
	var path: Array[Vector2i] = [start]
	for k: int in range(1, span + 1):
		path.append(start + Vector2i(dx * k, 0))
	for k: int in range(1, span + 1):
		path.append(start + Vector2i(dx * span, dy * k))
	for k: int in range(1, span + 1):
		path.append(start + Vector2i(dx * (span - k), dy * span))
	for k: int in range(1, span + 1):
		path.append(start + Vector2i(0, dy * (span - k)))
	return path


## 판 위 안내 표시 (능력의 표시에 덧붙인다).
func show_guide_marks(marks: Array[BoardMark]) -> void:
	_guide_marks = marks
	_emit_marks()


func clear_guide_marks() -> void:
	if _has_tutorial_marks():
		_guide_marks = []
		_hint_marks = []
		_ring_marks.clear()
		_emit_marks()


func _has_tutorial_marks() -> bool:
	return not (_guide_marks.is_empty() and _hint_marks.is_empty() and _ring_marks.is_empty())


func _show_hint_marks(marks: Array[BoardMark]) -> void:
	_hint_marks = marks
	_emit_marks()


func _emit_marks() -> void:
	var marks: Array[BoardMark] = session.board_marks().duplicate()
	if running and lesson != null:
		marks.append_array(session.ability.lesson_marks())
	marks.append_array(_guide_marks)
	marks.append_array(_hint_marks)
	marks.append_array(_ring_marks)
	board_channel.marks_changed.emit(marks)


func _other_colors(color: int) -> Array[int]:
	var others: Array[int] = []
	for other: int in session.get_config().color_count:
		if other != color:
			others.append(other)
	return others


## 묶어 둔 씨앗을 하나씩 자라게 한다 (다시 자라는 칸 설명).
func grow_held_seeds() -> void:
	_grow_queue = session.board.positions_of_type(Board.CellType.SEED)
	_grow_wait = seed_grow_delay
	_hold_seeds = false
	session.frozen_clocks.erase(TimedSystem.Clock.REFILL)


## 매치까지 갈 길을 판 위에 점선으로 보인다 (다음 이동에서 지운다). filter = 고를 매치 (MatchPlanner.Plan → bool). 찾았으면 true.
func show_match_path(filter: Callable = Callable()) -> bool:
	var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, plan_depth, plan_nodes, filter, _canonical())
	if plan == null or plan.path.is_empty():
		return false
	var cells: Array[Vector2i] = [session.board.player_pos]
	for dir: Vector2i in plan.path:
		cells.append(session.board.step_from(cells.back(), dir))
	var marks: Array[BoardMark] = [BoardMark.path(cells)]
	for dir: Vector2i in Board.DIRECTIONS:
		marks.append(BoardMark.at_cell(BoardMark.Kind.GOAL_SLOT, session.board.step_from(plan.center, dir)))
	_show_hint_marks(marks)
	return true


## 연습 중 막혔을 때: 판을 멈추고 설명 한 장 + 매치까지 갈 길 (E55).
## with_path가 아니면 길 없이 설명만 (벽 넘기·끈처럼 매치가 목표가 아닐 때, 밝힐 곳은 판).
func guide_notice(text: String, filter: Callable = Callable(), holes: PackedStringArray = PackedStringArray(), with_path: bool = true) -> void:
	stuck_guided.emit()
	var shown: bool = with_path and show_match_path(filter)
	var default_holes: PackedStringArray = PackedStringArray(["hint"]) if shown else PackedStringArray(["board"])
	show_notice("", fill(text), holes if not holes.is_empty() else default_holes)


## 첫 이동을 배울 때 옆 칸 화살표.
func show_move_arrow() -> void:
	for dir: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var to: Vector2i = session.board.player_pos + dir
		if session.board.is_inside(to):
			var mark: BoardMark = BoardMark.at_cell(BoardMark.Kind.ARROW, to)
			mark.direction = dir
			_show_hint_marks([mark] as Array[BoardMark])
			return


# --- 블록 모으기 퍼즐 ----------------------------------------------------------------

## 판 가운데 창에 퍼즐을 깔고 시작한다. 풀리면 본게임 매치로 처리하고, 끝나면 지금 단계의 on_puzzle_finished.
## fill_real이면 창 둘레 밖은 실제 판처럼 아무 색 (캐릭터 튜토리얼 발동해 보기).
func start_puzzle(def: PuzzleDef, target: int, hide_goal: bool, quick: bool, coins: int, label: String, sub: String,
		holes: PackedStringArray, hold_seeds: bool, caption: String = "", fill_real: bool = false) -> void:
	var origin: Vector2i = Vector2i.ONE * ((session.board.size - book.window_size) / 2)
	var puzzle: BlockPuzzle = BlockPuzzle.new(session.board, def, target, origin, book, session.get_config().color_count, _rng, fill_real)
	puzzle.hide_goal = hide_goal
	_shows_puzzle_bar = true
	_attach_coins(puzzle, coins)
	_prepare_runner(puzzle, quick, label, sub, holes, hold_seeds, caption)
	_hold_text = ""
	_swipe_dir = Vector2i.ZERO
	_runner.begin(puzzle)
	show_puzzle_caption()


## 규칙 튜토리얼 퍼즐 (HTML startPuzzle + pzStamp): 판은 그대로 두고 내 주변 5×5에만 모양을 깐다. 목표 점선은 그리지 않고
## 결과 제목은 칭찬. delay초 동안 조작을 받지 않고(HTML 첫 판 800ms), swipe면 첫 수 쪽 손가락 안내와 swipe_caption,
## hold_text면 풀린 첫 매치를 멈추고 그 설명을 띄운 뒤 매치한다.
## keep_others면 모을 블록 칸만 바꾸고 나머지 칸(씨앗 포함)은 그대로 둔다 (캐릭터 발동해 보기: 판이 바뀌어 보이지 않게).
## 그 색이면 아무 매치나 되는 단계라 퍼즐 줄과 퍼즐 문구도 보이지 않는다.
func start_rule_puzzle(def: PuzzleDef, target: int, quick: bool, coins: int, progress: Vector2i, holes: PackedStringArray,
		hold_seeds: bool, caption: String = "", delay: float = 0.0, swipe: bool = false, hold_text: String = "",
		hold_holes: PackedStringArray = PackedStringArray(), keep_others: bool = false) -> void:
	var color_count: int = session.get_config().color_count
	if _pick == null:  # 캐릭터 튜토리얼은 시작 판 없이 시작하므로 여기서 만든다
		_pick = HtmlRng.new(_rng.randi())
	var stamp: BlockPuzzle.Stamp
	if keep_others and _prepared_stamp_fits(def, target):
		stamp = _prepared_stamp  # 시작 판에 이미 깔아 둔 모양: 판은 바뀌지 않는다
		_prepared_stamp = null
	elif keep_others:
		stamp = board_stamp(def, target)  # 지금 판의 매치 길 그대로 (판을 바꾸지 않음)
		if stamp == null:  # 그 색 매치 길이 가까이 없을 때만 모을 블록 칸을 바꾼다
			stamp = BlockPuzzle.stamp_targets(session.board, def, target, color_count, _rng)
	else:
		stamp = BlockPuzzle.stamp(session.board, def, target, color_count, _pick)
	var puzzle: BlockPuzzle = BlockPuzzle.new(session.board, stamp.def, target, stamp.origin, book, color_count, _rng, false, true)
	puzzle.show_goal = false
	_shows_puzzle_bar = not keep_others
	var window_cells: Array[Vector2i] = []
	for y: int in def.size():
		for x: int in def.size():
			window_cells.append(stamp.origin + Vector2i(x, y))
	if planner != null:
		planner.forget(window_cells)
	var cells: Array = puzzle.targets.duplicate()
	_pick.shuffle(cells)
	for i: int in mini(coins, cells.size()):
		(cells[i] as BoardCell).attach_coin(1.0e6)  # 튜토리얼 금화는 사라지지 않는다
	_prepare_runner(puzzle, quick, "", "", holes, hold_seeds, caption)
	_runner.cheer_heads = true
	_progress = progress
	_hold_text = hold_text
	_hold_holes = hold_holes
	_swipe_dir = puzzle.solution.path[0] if swipe and puzzle.solution != null and not puzzle.solution.path.is_empty() else Vector2i.ZERO
	_runner.begin(puzzle)
	_emit_stamped(stamp.changed if keep_others else window_cells)
	if delay > 0.0:
		spotlight.close()
		_start_delay = delay
	else:
		_open_puzzle()


## 지금 판에 있는 target 색 매치 길 중 가장 짧은 것으로 만든 퍼즐 (판은 그대로). 없으면 null.
func board_stamp(def: PuzzleDef, target: int) -> BlockPuzzle.Stamp:
	var found: BlockPuzzle.Stamp = null
	var length: int = 0
	for plan: MatchPlanner.Plan in MatchPlanner.find(session.board, plan_depth, plan_nodes):
		if plan.color != target or (found != null and plan.path.size() >= length):
			continue
		var stamp: BlockPuzzle.Stamp = BlockPuzzle.stamp_from_plan(session.board, plan, def)
		if stamp != null:
			found = stamp
			length = plan.path.size()
	return found


## candidates 중 지금 판에서 가장 빨리 매치할 수 있는 색 (밝힌 길보다 짧은 길이 없게, E76). 길이 없으면 첫 색.
func board_target(candidates: Array[int]) -> int:
	var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, plan_depth, plan_nodes,
			func(p: MatchPlanner.Plan) -> bool: return candidates.has(p.color))
	if plan != null:
		return plan.color
	return candidates[0] if not candidates.is_empty() else random_color()


## 미리 깐 모양이 아직 그대로인지: 같은 퍼즐 · 같은 색이고, 모을 칸이 모두 그 색 블록이고, 내가 그 모양의 P 자리에 있다.
func _prepared_stamp_fits(def: PuzzleDef, target: int) -> bool:
	if _prepared_stamp == null or def.rows != lessons.trigger_puzzle.rows:
		return false
	var board: Board = session.board
	for y: int in _prepared_stamp.def.size():
		var x: int = _prepared_stamp.def.rows[y].find(PuzzleDef.PLAYER)
		if x >= 0 and board.player_pos != _prepared_stamp.origin + Vector2i(x, y):
			return false
	for cell: Vector2i in _prepared_stamp.def.target_cells():
		var block: BoardCell = board.get_cell(_prepared_stamp.origin + cell)
		if not block.is_block() or block.color != target:
			return false
	return true


## 깐 5×5 칸(내 칸 빼고)이 내 칸에서 가까운 순서로 튀어나오게 알린다 (HTML pzStamp의 flipIn).
func _emit_stamped(window_cells: Array[Vector2i]) -> void:
	var origin: Vector2i = session.board.player_pos
	var cells: Array[Vector2i] = []
	for cell: Vector2i in window_cells:
		if cell != origin and session.board.is_inside(cell):
			cells.append(cell)
	board_channel.cells_stamped.emit(cells, origin)


func _open_puzzle() -> void:
	_start_delay = -1.0
	if _runner == null:
		return
	if _swipe_dir != Vector2i.ZERO:
		var hand: BoardMark = BoardMark.at_cell(BoardMark.Kind.SWIPE, session.board.player_pos)
		hand.direction = _swipe_dir
		_runner.extra_marks = [hand]
		_runner.refresh_marks()
	show_puzzle_caption()


func _prepare_runner(puzzle: BlockPuzzle, quick: bool, label: String, sub: String, holes: PackedStringArray,
		hold_seeds: bool, caption: String) -> void:
	_runner = PuzzleRunner.new(board_channel, book)
	_runner.quick = quick
	_runner.solved.connect(_on_puzzle_solved)
	_runner.result_ready.connect(_on_puzzle_result)
	_runner.finished.connect(_on_puzzle_finished)
	_runner.changed.connect(_on_puzzle_changed)
	_puzzle_label = label
	_puzzle_sub = sub
	_puzzle_holes = holes.duplicate()
	_puzzle_holes.append("puzzle")
	_puzzle_caption = caption
	_hold_seeds = hold_seeds
	_end_free_marks()
	_free = false
	_rule_free = false


## 퍼즐 조작 설명 (판 안내 문구).
func show_puzzle_caption() -> void:
	if _runner == null:
		return
	_icon = CaptionIcon.Kind.SHAPE  # HTML pzActBase: icoT(모을 색)
	_icon_colors = PackedInt32Array([_runner.puzzle.target_color])
	act(_puzzle_label, _puzzle_caption if not _puzzle_caption.is_empty() else _runner.tip_text(), _puzzle_holes)
	_puzzle_caption_open = true
	_on_puzzle_changed()


func _attach_coins(puzzle: BlockPuzzle, coins: int) -> void:
	var cells: Array[BoardCell] = puzzle.targets.duplicate()
	GameRng.shuffle(cells, _rng)
	for i: int in mini(coins, cells.size()):
		cells[i].attach_coin(1.0e6)  # 튜토리얼 금화는 사라지지 않는다


func _on_puzzle_solved(_center: Vector2i, _color: int) -> void:
	if not _hold_text.is_empty():  # HTML holdM: 매치하기 전에 멈추고 설명 (기본은 둘러싼 4칸을 밝힘)
		_holding = true
		var marks: Array[BoardMark] = []
		if _hold_holes.is_empty():
			for pos: Vector2i in session.board.neighbors(session.board.player_pos):
				marks.append(BoardMark.at_cell(BoardMark.Kind.TARGET, pos))
		board_channel.marks_changed.emit(marks)
		_puzzle_caption_open = false
		if puzzle_bar != null:
			puzzle_bar.visible = false
		_remember_caption(SpotlightOverlay.Mode.TAP, "", _hold_text, _hold_holes if not _hold_holes.is_empty() else PackedStringArray(["player_area"]))
		spotlight.open(SpotlightOverlay.Mode.TAP, "", _hold_text, holes_for(_caption_holes), "", true)
		_progress = Vector2i.ZERO
		_decorate_caption()
		return
	_resolve_puzzle_match()


func _resolve_puzzle_match() -> void:
	_hold_text = ""
	var stars: int = _runner.puzzle.stars()
	session.resolve_player_match()
	if _hold_seeds:
		session.frozen_clocks.append(TimedSystem.Clock.REFILL)
	if _runner.cheer_heads:
		cheer(PuzzleRunner.CHEER_WORDS[stars - 1], stars - 1)


func _on_puzzle_result(info: PuzzleRunner.ResultInfo) -> void:
	spotlight.close()
	result_panel.show_result(info, "")  # 다음 버튼 없이 화면을 눌러 넘김


func _on_puzzle_finished(stars: int) -> void:
	var finished_runner: PuzzleRunner = _runner
	if finished_runner.puzzle.def.id != "" and not finished_runner.quick:
		PuzzleStore.new().record_board(finished_runner.puzzle.def.id, stars)
	_runner = null
	puzzle_bar.visible = false
	_emit_marks()
	if _step != null:
		_step.on_puzzle_finished(self, stars)


func _on_puzzle_changed() -> void:
	if _runner == null:
		return
	if _puzzle_caption_open and _shows_puzzle_bar:
		puzzle_bar.show_runner(_runner, _puzzle_label, _puzzle_sub)
	if spotlight.is_open() and spotlight.mode == SpotlightOverlay.Mode.ACT and _banner_left < 0.0 and not _moment_open:
		var plain: bool = not _puzzle_caption.is_empty() and (_runner.tip_override.is_empty() or not _shows_puzzle_bar)
		set_caption(_puzzle_caption if plain else _runner.tip_text())


## 결과 카드·퍼즐 막대 버튼 (main.tscn에서 연결).
func _on_result_replay() -> void:
	if _runner != null:
		_runner.start_replay()
		show_puzzle_caption()


func _on_result_retry() -> void:
	if _runner != null:
		_runner.retry()
		show_puzzle_caption()


func _on_result_next() -> void:
	if _runner != null:
		_runner.accept()


func _on_bar_undo() -> void:
	if _runner != null:
		_runner.undo()


func _on_bar_reset() -> void:
	if _runner != null:
		_runner.reset()


func _on_bar_hint() -> void:
	if _runner != null:
		_runner.raise_hint()


func _on_spotlight_tapped() -> void:
	if _offer != null:
		_offer = null
		spotlight.close()
		offer_answered.emit(true)
		lesson_requested.emit()
		return
	if _moment_open:
		_close_moment()
		return
	if not running:
		return
	if _holding:
		_holding = false
		spotlight.close()
		board_channel.marks_changed.emit([] as Array[BoardMark])
		_resolve_puzzle_match()
		return
	if intro_only:
		spotlight.close()
		_complete()
		return
	if _step != null:
		_step.on_tap(self)


## 첫 사용 질문의 "바로 시작".
func _on_spotlight_alt() -> void:
	if _offer != null:
		_offer = null
		spotlight.close()
		offer_answered.emit(false)


func _on_spotlight_skip() -> void:
	skip()


func _window_cells() -> Array[Vector2i]:
	var window: Rect2i = _runner.puzzle.window
	return [window.position, window.end - Vector2i.ONE] as Array[Vector2i]


# --- 자유 매치 --------------------------------------------------------------------

## 자유 매치 시작 (hints: 가만히 있으면 만들 자리 → 첫 수 화살표, filter: 힌트가 고를 매치).
func begin_free(hints: bool, filter: Callable) -> void:
	_free = true
	_rule_free = false
	_free_hints = hints
	_free_filter = filter
	_idle = 0.0
	_hint_level = 0


func end_free() -> void:
	_free = false
	_rule_free = false
	_segment_pending = false
	_end_free_marks()


## 규칙 튜토리얼 자유 매치 (HTML tFree): 배운 모양(level)만 힌트로 쓰고, color_filter(색 -> bool)를 통과하는 매치를 고른다.
## 지금 필요한 색을 배운 모양으로 만들 수 있게 판을 고친다 (tutEnsure).
func begin_rule_free(level: int, color_filter: Callable) -> void:
	_free = true
	_rule_free = true
	_free_hints = true
	planner.level = level
	planner.color_filter = color_filter
	_ensure_shapes()
	_new_segment()


func _ensure_shapes() -> void:
	var changed: Array[Vector2i] = planner.ensure()
	if not changed.is_empty():
		board_channel.cells_changed.emit(changed)


## 매치 한 번의 구간 (HTML freeSeg): 시작 수와 지금 가장 짧은 배운 모양 길이.
func _new_segment() -> void:
	_seg_start = _moves_total
	var plan: TutorialPlanner.Plan = planner.best(9)
	_seg_best = plan.path.size() if plan != null else 0
	_idle = 0.0
	_hint_level = 0
	if not _hint_marks.is_empty():
		_show_hint_marks([] as Array[BoardMark])


## 자유 매치 칭찬 (HTML tutCheer): 가장 짧은 길 이내 Awesome!, +2수 이내 Great!, 그 밖 Good.
func _free_cheer() -> void:
	var used: int = _moves_total - _seg_start
	var grade: int = 0
	if _seg_best > 0:
		grade = 2 if used <= _seg_best else (1 if used <= _seg_best + 2 else 0)
	else:
		grade = 2 if used <= 3 else (1 if used <= 6 else 0)
	cheer(PuzzleRunner.CHEER_WORDS[grade], grade)


## 가만히 hint_idle초: 1단계 = 매치할 4블록 강조, 2단계 = 첫 수 화살표 (HTML tutFreeIdle).
func _rule_idle_hints(delta: float) -> void:
	if _hint_level >= 2:
		return
	_idle += delta
	if _idle < hint_idle:
		return
	_idle = 0.0
	var found: Array = planner.idle_plan()
	var changed: Array[Vector2i] = found[1]
	if not changed.is_empty():
		board_channel.cells_changed.emit(changed)
	_hint_level += 1
	var plan: TutorialPlanner.Plan = found[0]
	if plan == null:
		return
	var marks: Array[BoardMark] = []
	for pos: Vector2i in planner.plan_cells(plan):
		marks.append(BoardMark.at_cell(BoardMark.Kind.TARGET, pos))
	if _hint_level >= 2:
		var arrow: BoardMark = BoardMark.at_cell(BoardMark.Kind.ARROW, session.board.player_pos + plan.path[0])
		arrow.direction = plan.path[0]
		marks.append(arrow)
	_show_hint_marks(marks)


func _end_free_marks() -> void:
	_hint_level = 0
	if not _hint_marks.is_empty():
		_show_hint_marks([] as Array[BoardMark])


func _idle_hints(delta: float) -> void:
	if _hint_level >= 2:
		return
	_idle += delta
	if _idle < hint_idle:
		return
	_idle = 0.0
	var plan: MatchPlanner.Plan = MatchPlanner.best(session.board, plan_depth, plan_nodes, _free_filter, _canonical())
	if plan == null:
		return
	_hint_level += 1
	var marks: Array[BoardMark] = [BoardMark.at_cell(BoardMark.Kind.GOAL_CENTER, plan.center)]
	for dir: Vector2i in Board.DIRECTIONS:
		marks.append(BoardMark.at_cell(BoardMark.Kind.GOAL_SLOT, plan.center + dir))
	if _hint_level >= 2:
		var arrow: BoardMark = BoardMark.at_cell(BoardMark.Kind.ARROW, session.board.player_pos + plan.path[0])
		arrow.direction = plan.path[0]
		marks.append(arrow)
	_show_hint_marks(marks)


func _canonical() -> Callable:
	return session.ability.canonical_color if session.ability != null else Callable()


func _grow_seeds(delta: float) -> void:
	if _grow_queue.is_empty():
		return
	_grow_wait -= delta
	if _grow_wait > 0.0:
		return
	_grow_wait = seed_grow_gap
	session.refill.mature_cells([_grow_queue.pop_front()] as Array[Vector2i])


# --- 세션 사건 --------------------------------------------------------------------

func _connect_session(p_session: GameSession) -> void:
	if session == p_session:
		return
	_disconnect_session()
	session = p_session
	session.move_started.connect(_on_session_moved)
	session.matched.connect(_on_session_matched)
	session.recipes_updated.connect(_on_session_recipes)
	session.marks_changed.connect(_on_session_marks)
	session.ability_triggered.connect(_on_ability_triggered)
	session.moment.connect(_on_session_moment)
	session.metrics.changed.connect(_on_metric_changed)


func _disconnect_session() -> void:
	if session == null:
		return
	for pair: Array in [[session.move_started, _on_session_moved], [session.matched, _on_session_matched],
			[session.recipes_updated, _on_session_recipes], [session.marks_changed, _on_session_marks],
			[session.ability_triggered, _on_ability_triggered], [session.moment, _on_session_moment],
			[session.metrics.changed, _on_metric_changed]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])
	session = null


func _on_session_moved(result: Board.MoveResult) -> void:
	if not running or _runner != null:
		return
	_moves_total += 1
	if planner != null and result.is_accepted():
		planner.note_move(result.from)
	_idle = 0.0
	_hint_level = 0
	_end_free_marks()  # 힌트·첫 이동 화살표
	if _step != null:
		_step.on_move(self)


func _on_session_matched(_center: Vector2i, color: int, cells: Array[Vector2i]) -> void:
	if not running:
		return
	if planner != null:
		planner.forget(cells)
	if _rule_free and _runner == null:
		_free_cheer()
		_segment_pending = true  # HTML: 30ms 뒤 tutEnsure + freeSeg (단계가 자유 매치를 끝냈으면 안 함)
	_pending_match = MatchInfo.new()
	_pending_match.color = color
	_pending_match.next_before = first_recipe_next()


## 매치 뒤 족보 진행 결과가 오면 단계에 매치를 알린다 (매치 밖의 카드 바꾸기는 무시).
func _on_session_recipes(_recipes: RecipeSet, outcome: RecipeSet.ClearOutcome) -> void:
	_check_multi_recipes()
	if not running or _pending_match == null:
		return
	var info: MatchInfo = _pending_match
	_pending_match = null
	var advanced: Dictionary[int, bool] = {}
	for slot: int in outcome.advanced_slots:
		advanced[slot] = true
	info.advanced = advanced.size()
	info.completed = outcome.completed_slots.size()
	if _step != null:
		_step.on_match(self, info)
		if info.completed > 0:
			_on_event(CharacterLessonStep.RECIPE, info.completed)  # 연습 단계와 처음 보는 순간 설명 모두에게


## 능력 표시가 바뀌면 안내 표시를 다시 덧붙인다.
func _on_session_marks(_marks: Array[BoardMark]) -> void:
	if _has_tutorial_marks() or (running and lesson != null):
		_emit_marks()


func _on_ability_triggered(_message: String) -> void:
	_on_event(TutorialMoment.ABILITY, 0)


func _on_session_moment(name: StringName) -> void:
	_on_event(name, 1)  # 순간은 한 번 일어난 것 (목표 at_least 1과 맞게)


func _on_metric_changed(key: StringName, amount: int) -> void:
	_on_event(key, amount)


## 캐릭터 튜토리얼 사건: 지금 단계에 알리고, 처음 일어난 순간이면 설명을 띄운다.
func _on_event(event: StringName, amount: int) -> void:
	if running and _step != null:
		_step.on_event(self, event, amount)
	if guide == null or _moment_open or _offer != null:
		return
	var moment: TutorialMoment = guide.moment_for(event)
	if moment == null:
		return
	if event == TutorialMoment.ABILITY and not moment.holes.is_empty():
		_pending_moment = moment  # 발동 배너가 사라진 뒤에 판의 변화를 보여 준다
		_pending_in = BANNER_WAIT
		return
	show_notice(lessons.title_for(guide.tutorial, session.character), moment.text, moment.holes)


## 발동 배너가 지나갈 때까지 기다렸다가 순간 설명을 띄운다.
func _tick_pending_moment(delta: float) -> void:
	if _pending_moment == null:
		return
	if guide == null:
		_pending_moment = null
		return
	_pending_in -= delta
	if _pending_in > 0.0 or _moment_open or _offer != null:
		return
	var moment: TutorialMoment = _pending_moment
	_pending_moment = null
	show_notice(lessons.title_for(guide.tutorial, session.character), moment.text, moment.holes)


func _check_multi_recipes() -> void:
	if _multi_store == null or running or not session.is_running():
		return
	var slots: Array[int] = session.recipes.slots_waiting_same_color(_canonical())
	if slots.is_empty():
		return
	var holes: PackedStringArray = PackedStringArray()
	for slot: int in slots:
		holes.append("card:%d" % slot)
	if show_notice(tips.multi_head, tips.multi_text, holes):
		_multi_store.mark_seen(TutorialStore.SEEN_MULTI_RECIPES)
		_multi_store = null


func _emit_recipes() -> void:
	session.recipes_updated.emit(session.recipes, RecipeSet.ClearOutcome.new())


func _reset_tools() -> void:
	_hold_holes = PackedStringArray()
	_pending_moment = null
	_runner = null
	_free = false
	_rule_free = false
	_segment_pending = false
	_start_delay = -1.0
	_swipe_dir = Vector2i.ZERO
	_hold_text = ""
	_holding = false
	if _time_running and session != null:
		stop_tutorial_time()
	_time_running = false
	_time_floored = false
	_hint_level = 0
	_banner_left = -1.0
	_grow_queue.clear()
	_hold_seeds = false
	_letters.clear()
	_pending_match = null
	_moment_open = false
	_moment_holes = PackedStringArray()
	_offer = null
	_guide_marks = []
	_hint_marks = []
	_ring_marks.clear()
	if puzzle_bar != null:
		puzzle_bar.visible = false
	if result_panel != null:
		result_panel.visible = false

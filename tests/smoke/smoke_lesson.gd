extends "res://tests/smoke/smoke_base.gd"
## 6c 캐릭터 튜토리얼 (기획서 8.8장). 모드:
## - first : 첫 뽑기로 받은 시계공으로 시작 → 캐릭터 튜토리얼 판(정한 시작 판, 시간이 흐름) → 소개·캐릭터 족보 설명 클릭 → 발동해 보기 퍼즐(실제 방향키)
##           → 발동 순간 설명(시계공은 활용 연습 없음) → 준비 끝 "시작" → 같은 캐릭터 실전 판 (보상 있는 판, 순간 설명 이어짐)
## - wall  : 튜토리얼 / 체험 요청(체험)으로 벽 타는 자 → 연습 판에서 실제 위 키로 벽 매치 → 벽 매치 순간 설명 → 새 무작위 판(체험 한 판, E55) → 일시정지 메뉴로 캐릭터 화면
## - offer : 처음 쓰는 축제꾼 → "튜토리얼 / 바로 시작" 질문 → 바로 시작 실제 클릭 → 그냥 판, 처음 사용 기록
## - accept: 같은 질문에서 튜토리얼 실제 클릭 → 캐릭터 튜토리얼
## 둘째 인자 lv1 = 보드 단계 그대로 (Lv1 판).
## - redo  : 캐릭터 화면 → 가진 시계공 → 튜토리얼 / 체험 실제 클릭 → 체험 튜토리얼 판 → 건너뛰기 → 캐릭터 화면

## 활용 연습의 첫 장면만 찍는 모드 (체험 판으로 그 캐릭터 튜토리얼을 열고, 안내를 누르며 연습 화면이 뜨면 찍고 끝낸다).
## twins는 연습 판에서 실제 위 키로 매치하고 순간 설명(족보 두 칸)까지 본 뒤 끝낸다.
const SHOT_MODES: Array[String] = ["twins", "marathon", "gambler", "alchemist", "joker", "bomber", "fever", "poseidon", "colorblind", "retro", "architect", "runner", "seer", "zeus", "photo", "vampire", "madan", "sewer", "bounty", "navigator", "explorer", "artisan", "wanderer", "mirror", "arson", "racer", "pachy", "ambi"]

const KEYS: Dictionary[Vector2i, Key] = {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}

var _path: Array[Vector2i] = []
## 준비 끝 전에 효과가 끝나기를 기다린 적이 있는지 (CharacterSettleStep, E56).
var _settled: bool = false
var _cooldown: float = 0.0
var _lesson_session: GameSession
var _shots: Dictionary[String, bool] = {}
var _says: int = 0
var _moments: int = 0
var _moment_wait: float = 0.0
var _moment_was_open: bool = false
var _start_board: PackedStringArray = PackedStringArray()
## 퍼즐이 시작되기 직전 판 (퍼즐이 판을 바꾸지 않는지 본다, E55).
var _prev_board: PackedStringArray = PackedStringArray()


func _setup() -> void:
	keep_stages = args.has("lv1")  # 첫 계정처럼 Lv1 판(3색 · 족보 2장)으로
	var character: StringName = &"clock"
	match mode:
		"wall":
			character = &"wall"
		"twins", "marathon", "gambler", "alchemist", "gardener", "joker", "bomber", "fever", "poseidon", "colorblind", "retro", "architect", "runner", "seer", "zeus", "photo", "vampire", "madan", "sewer", "bounty", "navigator", "explorer", "artisan", "wanderer", "mirror", "arson", "racer", "pachy", "ambi":
			character = StringName(mode)
		"offer", "accept":
			character = &"fever"
	ProgressStore.new().unlock(character)
	CharacterStore.new().select(character)
	if mode == "redo":  # 장착한 캐릭터와 체험할 캐릭터가 달라야 돌아왔을 때 어느 판이 보이는지 가린다
		ProgressStore.new().unlock(&"gardener")
		CharacterStore.new().select(&"gardener")
	var store: TutorialStore = TutorialStore.new()
	match mode:
		"first":
			store.restart_all()
			store.complete_rule_tutorial()
			store.mark_seen(TutorialStore.SEEN_REAL_GAME)
			store.got_first_character(&"clock")
		"offer", "accept":
			store.restart_all()
			store.complete_rule_tutorial()
			store.mark_seen(TutorialStore.SEEN_REAL_GAME)
		"wall":
			TrialRequest.character_id = &"wall"
		"twins", "marathon", "gambler", "alchemist", "gardener", "joker", "bomber", "fever", "poseidon", "colorblind", "retro", "architect", "runner", "seer", "zeus", "photo", "vampire", "madan", "sewer", "bounty", "navigator", "explorer", "artisan", "wanderer", "mirror", "arson", "racer", "pachy", "ambi":
			TrialRequest.character_id = StringName(mode)
	if mode == "redo":
		change_scene_to_file("res://scenes/character_select.tscn")
	else:
		change_scene_to_file("res://scenes/main.tscn")


func _director() -> TutorialDirector:
	return node("Tutorial") as TutorialDirector


func _spot() -> SpotlightOverlay:
	return node("SpotlightOverlay") as SpotlightOverlay


func _tick() -> void:
	match mode:
		"first", "wall", "twins", "marathon", "gambler", "alchemist", "gardener", "joker", "bomber", "fever", "poseidon", "colorblind", "retro", "architect", "runner", "seer", "zeus", "photo", "vampire", "madan", "sewer", "bounty", "navigator", "explorer", "artisan", "wanderer", "mirror", "arson", "racer", "pachy", "ambi":
			_tick_lesson()
		"offer", "accept":
			_tick_offer()
		"redo":
			_tick_redo()


# --- first · wall: 튜토리얼 끝까지 ----------------------------------------------------

func _tick_lesson() -> void:
	match step:
		0:
			if playing(0.5):
				expect(controller.is_lesson(), "character tutorial game")
				expect(session().character.id == StringName("clock" if mode == "first" else mode), "with that character")
				expect(not session().frozen_clocks.has(TimedSystem.Clock.TIMER), "time flows in the tutorial (E55)")
				expect(session().base_seed == _director().lesson_seed(session().character.id), "fixed start board (%d)" % session().base_seed)
				expect(TutorialStore.new().has_seen_character(session().character.id), "first use recorded")
				if mode == "first":
					expect(TutorialStore.new().flow == TutorialStore.Flow.FIRST_CHARACTER, "leaving now would bring the tutorial back (E75)")
					expect(not controller.is_trial(), "not a trial")
				else:
					expect(controller.is_trial(), "tutorial again = trial game")
				expect(_spot().caption_head() != "", "first card (%s)" % _spot().caption_head())
				shot("%s_intro" % mode)
				_lesson_session = session()
				_start_board = _board_text()
				next_step()
		1:
			if not is_instance_valid(controller):  # 체험은 튜토리얼이 끝나면 연 화면으로 돌아간다 (E38)
				if mode in ["wall", "twins", "gardener"] and current_scene != null and current_scene.name == "CharacterSelect":
					expect(smoke_log_rows().is_empty(), "no playtest row")
					finish()
				return
			if not controller.is_lesson():
				next_step()
				return
			_check_no_stale_caption()
			_cooldown -= root.get_process_delta_time()
			if _cooldown <= 0.0:
				_drive()
		2:
			if step_time > 0.5:
				if mode in ["wall", "twins", "gardener"]:  # 체험 판: 튜토리얼이 끝나면 새 판에서 한 판 (E55), 나가기는 일시정지 메뉴
					expect(controller.is_trial() and not controller.is_lesson() and session() != _lesson_session, "trial: a fresh game after the tutorial")
					expect(session().frozen_clocks.is_empty() and session().score == 0, "fresh game: time flows, score from 0")
					expect(not _spot().is_open(), "no caption after the tutorial")
					expect(flow().state != S.RESULT and flow().state != S.ABANDONED, "still in the game (%s)" % flow().state)
					auto_resume = false
					flow().pause()
					next_step()
					return
				_check_real_game()
				finish()
		3:
			if step_time > 0.3:
				click_control(node("PauseOverlay/%MainMenuButton"))
				controller = null
				next_step()
		4:
			if in_scene("CharacterSelect", 0.3):
				expect(smoke_log_rows().is_empty(), "no playtest row")
				finish()


## 발동 순간 설명을 닫은 뒤, 이미 풀린 퍼즐이나 끝낸 연습 단계의 설명이 잠깐 다시 뜨면 안 된다 (준비 끝 전에 앞 팝업이 깜빡이던 버그).
func _check_no_stale_caption() -> void:
	var director: TutorialDirector = _director()
	if director.is_moment_open():
		_moment_was_open = true
		return
	if not _moment_was_open:
		return
	_moment_was_open = false  # 팝업이 닫힌 바로 그 프레임만 본다 (뒤 단계의 정상 설명과 구분)
	var runner: PuzzleRunner = director.runner()
	if runner != null and not runner.is_playing() and _spot().is_open():
		fail("stale puzzle caption reopened after the moment (%s)" % _spot().caption_text())
	var step_now: TutorialStep = director.current_step()
	if step_now != null and step_now.is_finishing() and _spot().is_open():
		fail("caption of a finished practice step reopened after the moment (%s)" % _spot().caption_text())


func _drive() -> void:
	var director: TutorialDirector = _director()
	if director.runner() == null or not director.runner().is_playing():
		_prev_board = _board_colors()
	if _spot().is_blocking():
		if _moment_wait < 0.9:  # 배너·설명 칸 등장이 가라앉은 뒤에 찍는다
			_moment_wait += root.get_process_delta_time()
			return
		_moment_wait = 0.0
		if director.is_moment_open():
			_moments += 1
			_shot_once("%s_moment_%d" % [mode, _moments])
		else:
			_shot_once("%s_say_%d_%d" % [mode, director.step_index, _says])
			_says += 1
		if _spot().caption_head() == _director().lessons.ready_head:  # 준비 끝 전에 효과가 끝나 있어야 한다 (E56)
			expect(not session().ability.lesson_busy(), "ability effect ended before the ready card")
		click_control(_spot().next_control())
		_cooldown = 0.3
		return
	var runner: PuzzleRunner = director.runner()
	if runner != null:
		if runner.is_playing():
			if _path.is_empty():
				_path = runner.puzzle.solution.path.duplicate()
				if not _shots.has("%s_trigger_puzzle" % mode) and session().ability_recipe != null:
					expect(_board_text() == _start_board, "trigger puzzle is already on the start board (E55)")
				elif not _prev_board.is_empty():
					expect(_board_colors() == _prev_board, "a puzzle keeps the board as it is (E55)")
				_prev_board = PackedStringArray()
				_shot_once("%s_trigger_puzzle" % mode)
			press_key(KEYS[_path.pop_front()])
			_cooldown = 0.08
		return
	if director.current_step() is CharacterSettleStep:  # 효과가 끝날 때까지 이어서 매치 (E56)
		_settled = true
		_shot_once("%s_settle" % mode)
		var game: GameSession = session()
		var any: MatchPlanner.Plan = MatchPlanner.best(game.board, 8, 20000)
		if any != null and not any.path.is_empty():
			press_key(KEYS[any.path[0]])
		_cooldown = 0.15
		return
	var lesson_step: CharacterLessonStep = director.current_step() as CharacterLessonStep
	if lesson_step == null:
		return
	if not lesson_step.practice_rows.is_empty() and not _shots.has("%s_lesson_%d" % [mode, director.step_index]) and session().ability_recipe == null:
		expect(_board_text() == _start_board, "practice blocks are already on the start board (E55)")
	_shot_once("%s_lesson_%d" % [mode, director.step_index])
	if mode in SHOT_MODES and not mode in ["twins", "gambler", "bomber"]:
		finish()
		return
	if lesson_step.hint == CharacterLessonStep.Hint.ABILITY:
		_follow_hint(lesson_step)
		return
	if not lesson_step.practice_rows.is_empty():
		press_key(KEY_UP)  # 연습 판: 벽으로 올라가면 3칸 매치
	elif mode == "wall":
		_make_wall_match()
	else:
		var board: Board = session().board
		board.teleport_player(board.center())
		prepare_match_above(0)
		flow().request_move(Vector2i.UP)
	_cooldown = 0.6


## 능력이 고르는 매치(튜토리얼 힌트와 같은 조건)로 가는 길의 첫 수.
func _follow_hint(lesson_step: CharacterLessonStep) -> void:
	var game: GameSession = session()
	var plan: MatchPlanner.Plan = MatchPlanner.best(game.board, 8, 20000,
			func(p: MatchPlanner.Plan) -> bool: return game.ability.prefers_hint(game, p.color, p.center, lesson_step.at_least))
	if plan == null:
		plan = MatchPlanner.best(game.board, 8, 20000)
	if plan != null:
		press_key(KEYS[plan.path[0]])
	_cooldown = 0.15


## 맨 위 줄 가운데에 3칸 십자를 칠하고 실제로 위로 움직여 벽 매치.
func _make_wall_match() -> void:
	var board: Board = session().board
	var top: Vector2i = Vector2i(board.size / 2, 0)
	board.teleport_player(top + Vector2i.DOWN)
	_paint([top, top + Vector2i.LEFT, top + Vector2i.RIGHT] as Array[Vector2i], 1)
	press_key(KEY_UP)


func _check_real_game() -> void:
	expect(not controller.is_lesson() and session() != _lesson_session, "real game after the tutorial")
	expect(flow().state == S.WAITING, "waits for the first move")
	expect(session().character.id == _lesson_session.character.id, "same character")
	expect(session().frozen_clocks.is_empty(), "time flows in the real game")
	expect(_director().guide != null, "moment explanations carry over")
	expect(_moments >= 1, "a first-time moment was explained (%d)" % _moments)
	if mode in ["first", "joker"]:  # 시계공 정지 · 조커 와일드는 준비 끝 전에 끝까지 본다 (E56)
		expect(_settled, "waited for the effect to end before the ready card")
	if mode == "first":
		expect(not controller.is_trial(), "real game with rewards")
		expect(TutorialStore.new().flow == TutorialStore.Flow.DONE, "flow done once the lesson is over")
		expect(_director().guide.done, "clock: trigger moment was the only one")
	else:
		expect(controller.is_trial(), "tutorial again → trial game")
	shot("%s_real_game" % mode)


# --- offer · accept -------------------------------------------------------------

func _tick_offer() -> void:
	match step:
		0:
			if playing(0.5):
				expect(_director().is_offering(), "first use of the fever → asks")
				expect(_spot().button_texts() == PackedStringArray(["바로 시작", "튜토리얼"]), "two buttons (%s)" % ", ".join(_spot().button_texts()))
				expect(_director().halts_game(), "the question holds the game")
				expect(TutorialStore.new().has_seen_character(&"fever"), "asked once")
				shot("offer")
				click_control(_spot().get_node("%AltButton" if mode == "offer" else "%CaptionButton"))
				next_step()
		1:
			if step_time > 0.4:
				if mode == "offer":
					expect(not _director().is_offering() and not controller.is_lesson() and not _spot().is_open(), "start right away")
					flow().request_move(Vector2i.UP)
					expect(flow().state == S.PLAYING, "plays normally")
				else:
					expect(controller.is_lesson(), "tutorial chosen → character tutorial")
					expect(_spot().is_open() and _spot().caption_head() == "캐릭터 줄", "bar explained first (%s)" % _spot().caption_head())
				finish()


# --- redo -----------------------------------------------------------------------

func _tick_redo() -> void:
	match step:
		0:
			if in_scene("CharacterSelect", 0.6):
				var select: CharacterSelect = current_scene as CharacterSelect
				select.show_character(&"clock")
				next_step()
		1:
			if step_time > 0.3:
				var page: CharacterInfo = (current_scene as CharacterSelect).carousel().current_page()
				expect(page.shown_actions().has("튜토리얼 / 체험"), "owned character → tutorial and trial (%s)" % ", ".join(page.shown_actions()))
				shot("redo_sheet")
				click_control(page.get_node("%LessonButton"))
				next_step()
		2:
			if playing(0.5):
				expect(controller.is_trial() and controller.is_lesson(), "trial game that is the tutorial")
				click_control(_spot().get_node("%SkipButton"))
				controller = null
				next_step()
		3:
			if in_scene("CharacterSelect", 0.3):
				expect((current_scene as CharacterSelect).shown_character().id == &"clock", "back on the tried character, not the equipped one (%s)" % (current_scene as CharacterSelect).shown_character().id)
				finish()

## 판 칸 종류·색 (발동해 보기 퍼즐이 판을 바꾸지 않았는지 비교).
func _board_text() -> PackedStringArray:
	var board: Board = session().board
	var rows: PackedStringArray = PackedStringArray()
	for y: int in board.size:
		var line: String = ""
		for x: int in board.size:
			var cell: BoardCell = board.get_cell(Vector2i(x, y))
			line += "%d%d " % [cell.type, cell.color]
		rows.append(line)
	return rows


## 판 칸 색과 내 자리 (씨앗이 자라는 것은 판이 바뀐 게 아니다).
func _board_colors() -> PackedStringArray:
	var board: Board = session().board
	var rows: PackedStringArray = PackedStringArray()
	for y: int in board.size:
		var line: String = ""
		for x: int in board.size:
			var pos: Vector2i = Vector2i(x, y)
			line += "P" if pos == board.player_pos else str(board.get_cell(pos).color)
		rows.append(line)
	return rows


func _shot_once(shot_name: String) -> void:
	if not _shots.has(shot_name):
		_shots[shot_name] = true
		shot(shot_name)

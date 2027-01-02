extends "res://tests/smoke/smoke_base.gd"
## 6b 규칙 튜토리얼 (기획서 8.8장). 모드:
## - rule : 새 저장 → 게임 화면이 튜토리얼 판(시간 안 흐름) → 단계를 끝까지 자동으로 진행
##          (설명은 실제 클릭, 퍼즐은 실제 방향키로 최소 수, 결과 카드 "다음" 클릭, 자유 매치는 판을 칠해 실제 이동으로 매치)
##          → 실전 판으로 다시 열림 + 첫 실전 판 안내 → 튜토리얼 완료 업적 ● 50, 튜토리얼 퍼즐 별 기록
## - skip : 첫 설명의 건너뛰기 실제 클릭 → 실전 판, 튜토리얼 끝냄
## - flow : 첫 안내 끝까지, 화면마다 막(FlowGate)이 열어 둔 곳만 눌러서 간다 (E75): 첫 실전 판 → 홈으로 → 레벨 → 보상 받기 → 닫기 → 상점(첫 뽑기:
##          1회분 코인, 정원사 고정, 그만둘 수 없음) → 캐릭터 → 홈 → 그 캐릭터로 시작(캐릭터 튜토리얼, 도중에 나가면 다시) → 업적 → 퍼즐 → 모두 열림

const KEYS: Dictionary[Vector2i, Key] = {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}

var _last_index: int = -2
var _path: Array[Vector2i] = []
var _last_caption: String = ""
## 캐릭터 화면을 끌어 본 프레임 수와 시작한 판.
var _drag_frames: int = 0
var _browsed_from: int = 0
var _cooldown: float = 0.0
var _reloaded: bool = false
var _shots: Dictionary[String, bool] = {}
var _coins_before: int = 0
var _swipe_seen_at: float = -1.0
## 획득 카드가 뜬 시각, 첫 캐릭터 튜토리얼을 도중에 나가 봤는지 (flow).
var _reveal_at: float = -1.0
var _lesson_left: bool = false


func _setup() -> void:
	if mode == "flow":
		config.game_duration = 2.0
		var store: TutorialStore = TutorialStore.new()
		store.restart_all()
		store.complete_rule_tutorial()
		store.mark_seen(TutorialStore.SEEN_REAL_GAME)
		change_scene_to_file("res://scenes/main_menu.tscn")
		return
	keep_stages = true  # 첫 실전 판 = Lv1 보드
	TutorialStore.new().restart_all()
	change_scene_to_file("res://scenes/main.tscn")


func _director() -> TutorialDirector:
	return node("Tutorial") as TutorialDirector


func _spot() -> SpotlightOverlay:
	return node("SpotlightOverlay") as SpotlightOverlay


func _tick() -> void:
	if mode == "flow":
		_tick_flow()
		return
	if current_scene == null or current_scene.name != "Main" or controller == null:
		return
	match mode:
		"rule":
			_tick_rule()
		"skip":
			_tick_skip()


func _tick_skip() -> void:
	match step:
		0:
			if not _spot().is_open():
				step_time = 0.0
			elif step_time > 0.8:  # 칸과 알약이 다 올라온 뒤
				expect(controller.is_tutorial(), "tutorial game")
				click_control(_spot().get_node("%SkipButton"))
				controller = null
				next_step()
		1:
			if controller != null and step_time > 0.5:
				expect(not controller.is_tutorial() and TutorialStore.new().done, "skipped → real game")
				expect(ProgressStore.new().coins == 50, "tutorial achievement ● 50 (%d)" % ProgressStore.new().coins)
				finish()


func _tick_rule() -> void:
	if _reloaded:
		_check_real_game()
		return
	var director: TutorialDirector = _director()
	if step == 0:
		if step_time < 0.5:
			return
		expect(controller.is_tutorial(), "fresh save → tutorial game")
		expect(session().get_config().color_count == 3, "3 colors")
		expect(session().frozen_clocks.has(TimedSystem.Clock.TIMER), "time does not flow")
		next_step()
		return
	if not controller.is_tutorial() or not director.is_running():
		# 끝났다: 실전 판으로 다시 열린다 (같은 프레임에 다시 열렸을 수도 있다 — 새 판의 안내는 누르지 않는다)
		if controller.is_tutorial():
			controller = null
		_reloaded = true
		step_time = 0.0
		return
	if director.step_index != _last_index:  # 단계가 바뀌면 시간 제한을 새로
		_last_index = director.step_index
		step_time = 0.0
		_path.clear()
	_cooldown -= root.get_process_delta_time()
	if _cooldown > 0.0:
		return
	_drive(director)


func _caption_just_changed() -> bool:
	var text: String = _spot().caption_text()
	var changed: bool = text != _last_caption and not text.is_empty()
	_last_caption = text
	return changed


func _drive(director: TutorialDirector) -> void:
	var result: PuzzleResultPanel = node("TutorialUI/PuzzleResult")
	if result.visible:
		_shot_once("puzzle_result")
		expect(result.taps_to_continue(), "tutorial puzzle result continues on a tap (no 다음 button)")
		click_control(result.get_node("Dim"))
		_cooldown = 0.2
		return
	if _caption_just_changed():  # 칸이 다 앉은 모습을 찍고 누른다
		_cooldown = 0.45
		return
	if _spot().is_blocking():
		_shot_once("say_%d" % director.step_index)
		click_control(_spot().next_control())
		_cooldown = 0.25
		return
	var runner: PuzzleRunner = director.runner()
	if runner != null:
		if director.is_waiting_to_start():
			return
		if runner.is_playing():
			if director.step_index == 0 and runner.puzzle.moves.is_empty() and not _shots.has("swipe"):
				if _swipe_seen_at < 0.0:
					_swipe_seen_at = step_time
					var marks: Array[BoardMark] = (node("BoardView/Marks") as BoardMarksView).marks()
					expect(marks.any(func(m: BoardMark) -> bool: return m.kind == BoardMark.Kind.SWIPE), "first board: swipe hint (HTML tswipe)")
				if step_time - _swipe_seen_at < 0.6:
					return
				_shot_once("swipe")
			if _path.is_empty():
				_path = runner.puzzle.solution.path.duplicate()
				_shot_once("puzzle_%s" % runner.puzzle.def.id)
			press_key(KEYS[_path.pop_front()])
			_cooldown = 0.08
		return
	var current: TutorialStep = director.current_step()
	if current is MoveStep:
		press_key(KEY_RIGHT)
		_cooldown = 0.3
	elif current is TimeStep or (current is MatchStep and (current as MatchStep).rule_hints):
		_walk_learned_plan(director)
	elif current is MatchStep:
		_make_match(director, current as MatchStep)
		_cooldown = 0.35


## 규칙 튜토리얼 자유 매치: 배운 모양 힌트(TutorialPlanner)가 고른 길을 실제 방향키로 따라간다 (판을 칠하지 않는다).
func _walk_learned_plan(director: TutorialDirector) -> void:
	if _path.is_empty():
		var plan: TutorialPlanner.Plan = director.planner.best(9)
		if plan == null and director.planner.best(9, false, true) != null:
			_cooldown = 0.2  # 씨앗이 자라면 생기는 모양 (HTML tutEnsure도 씨앗을 자랄 색으로 친다) — 기다린다
			return
		if plan == null:  # 매치 직후 다음 프레임에 판을 고친다(tutEnsure). 그래도 없으면 6초 힌트가 고친다 (tutFreeIdle)
			_cooldown = 0.3
			return
		_shot_once("free_%d" % director.step_index)
		_path = plan.path.duplicate()
	press_key(KEYS[_path.pop_front()])
	_cooldown = 0.15


## 목표에 맞는 색으로 플레이어 바로 위에 십자를 칠하고 실제로 위로 움직여 매치한다.
func _make_match(director: TutorialDirector, match_step: MatchStep) -> void:
	_shot_once("match_%d" % director.step_index)
	var color: int = 0
	match match_step.filter:
		MatchStep.Filter.LETTER_A:
			color = director.letter("A")
		MatchStep.Filter.RECIPE_NEXT:
			var nexts: Array[int] = director.recipe_nexts()
			if nexts.is_empty():
				fail("step %d: no recipe to advance (%d cards)" % [director.step_index, session().recipes.slot_count()])
				finish()
				return
			color = nexts[0]
		MatchStep.Filter.NOT_NEXT:
			color = (director.first_recipe_next() + 1) % session().get_config().color_count
	var board: Board = session().board
	board.teleport_player(board.center())
	prepare_match_above(color)
	flow().request_move(Vector2i.UP)


func _check_real_game() -> void:
	if controller == null or step_time < 0.6 and step != 100:
		return
	if step == 100:
		_intro_closed()
		return
	if _shots.has("done"):
		return
	_shots["done"] = true
	expect(not controller.is_tutorial(), "real game after the tutorial")
	var store: TutorialStore = TutorialStore.new()
	expect(store.done and store.flow == TutorialStore.Flow.FIRST_GAMES, "tutorial done, flow = first games")
	expect(_spot().is_open() and _spot().caption_head() == "실전", "first real game intro (%s)" % _spot().caption_head())
	expect(_director().halts_game(), "the intro holds the game until tapped")
	click_control(_spot().get_node("%CaptionButton"))
	_shots["intro_clicked"] = true
	expect(flow().state == S.WAITING, "game waits for the first move")
	expect(ProgressStore.new().coins == 50, "tutorial achievement ● 50 (%d)" % ProgressStore.new().coins)
	expect(PuzzleStore.new().stars_of("1a") > 0 and PuzzleStore.new().stars_of("2a") == 0, "tutorial puzzle stars saved (Lv.0·1 only)")
	expect(session().get_config().color_count == 3, "first real game = Lv1 board (3 colors)")
	shot("real_game_intro")
	step = 100
	step_time = 0.0


func _intro_closed() -> void:
	if step_time > 0.4:
		expect(not _spot().is_open() and not _director().is_running(), "start button closes the intro")
		finish()


func _menu() -> MainMenu:
	return current_scene as MainMenu


func _tick_flow() -> void:
	var E = MenuUnlocks.Entry
	match step:
		0:
			if in_scene("MainMenu", 0.4):
				expect(_menu().is_entry_enabled(E.START) and not _menu().is_entry_enabled(E.LEVEL), "only start after the tutorial")
				expect(_menu().highlighted_entry() == E.START, "start glows")
				(node("%BottomNav") as BottomNav).start_swiped.emit()
				next_step()
		1:
			if playing(0.4):
				flow().request_move(Vector2i.UP)
				next_step()
		2:
			var result_panel: ResultPanel = node("ResultPanel") as ResultPanel if flow() != null else null
			if result_panel != null and result_panel.is_guiding() and step_time > 1.2:
				expect((result_panel.get_node("%Spotlight") as SpotlightOverlay).caption_head() == "경험치", "first result → experience guide")
				shot("flow_experience_guide")
				click_control((result_panel.get_node("%Spotlight") as SpotlightOverlay).next_control())
				step_time = 0.0
			elif flow() != null and flow().state == S.RESULT and step_time > 1.0 and not result_panel.is_guiding() \
					and TutorialStore.new().has_seen(TutorialStore.SEEN_EXPERIENCE):  # 경험치 안내를 보고 닫은 뒤
				expect(not (node("ResultPanel/%RetryButton") as Control).visible, "first real game → no retry, go to the menu")
				shot("flow_result_home")
				_blocked(node("ResultPanel/%FeedbackButton"), "feedback")
				expect(not (node("ResultPanel/%FeedbackWindow") as Control).visible, "only the home button works (E75)")
				_press_target(node("ResultPanel/%MainMenuButton"), "result → home", result_panel.get_node("%Gate"))
				controller = null
				next_step()
			elif step_time > 6.0:
				fail("game did not end")
				finish()
		3:
			if in_scene("MainMenu", 1.0):
				expect(_menu().is_entry_enabled(E.LEVEL) and not _menu().is_entry_enabled(E.SHOP), "level button opens")
				expect(not _menu().is_entry_enabled(E.START) and _menu().is_guiding(), "only the level button works, the rest is blocked (E62)")
				shot("flow_menu_level")
				_blocked(node("%BottomNav").get_node("%BlockGesture"), "home block")
				_press_target(node("%TopBar/%LevelButton"), "level button")
				next_step()
		4:
			if in_scene("LevelRewards", 1.0):
				var screen: LevelRewardsScreen = current_scene as LevelRewardsScreen
				expect(screen.is_guiding(), "level rewards guide")
				expect(not TutorialStore.new().has_seen(TutorialStore.SEEN_LEVEL_SCREEN), "not seen until it is read")
				shot("flow_level_guide")
				click_control((node("SpotlightOverlay") as SpotlightOverlay).next_control())
				next_step()
		5:
			if step_time > 1.0:
				var rewards: LevelRewardsScreen = current_scene as LevelRewardsScreen
				expect(not rewards.is_guiding() and TutorialStore.new().has_seen(TutorialStore.SEEN_LEVEL_SCREEN), "tap closes the guide, now it is seen")
				var claimable: LevelRewardRow = null
				for row: LevelRewardRow in rewards.rows():
					if row.is_claimable():
						claimable = row
				if claimable != null:
					shot("flow_level_claim")
					_press_target(claimable.claim_button(), "claim the reward first")
					step_time = 0.0
					return
				shot("flow_level_close")
				_press_target(node("%BackButton"), "then close")
				next_step()
		6:
			if in_scene("MainMenu", 1.0):
				expect(_menu().is_entry_enabled(E.SHOP) and _menu().highlighted_entry() == E.SHOP, "shop opens next")
				expect((node("%TopBar/%LevelButton") as Button).disabled and not _menu().is_entry_enabled(E.START), "nothing else works (E62)")
				shot("flow_menu_shop")
				_coins_before = ProgressStore.new().coins
				_press_target(node("%BottomNav/%ShopButton"), "shop button")
				next_step()
		7:
			if in_scene("Shop", 1.0):
				var shop: ShopScreen = current_scene as ShopScreen
				if not _shots.has("gift"):
					_shots["gift"] = true
					expect(ProgressStore.new().coins == _coins_before, "the gift is not given yet")
					shot("flow_gift")
					click_control((node("SpotlightOverlay") as SpotlightOverlay).next_control())
					step_time = -0.4
					return
				expect(shop.is_guiding(), "gacha guide")
				click_control(node("%ShopTab"))
				expect(shop.tab == ShopScreen.Tab.GACHA, "only the pull works during the first pull (E62)")
				expect(ProgressStore.new().coins >= 500, "one pull of coins gifted (%d)" % ProgressStore.new().coins)
				shot("flow_gacha_guide")
				_press_target(node("%PullButton"), "pull button")
				next_step()
		8:
			var reveal: GachaReveal = node("%Reveal")
			var opening: BoxOpening = node("%BoxOpening")
			if opening.phase == BoxOpening.Phase.READY and step_time > 0.4:
				expect(not shop_guiding(), "guide closed while the box is open")
				expect(not (opening.get_node("%CancelButton") as Control).visible, "the first pull cannot be cancelled (E75)")
				shot("flow_box_ready")
				push_cutter()
				step_time = 0.0
				return
			if reveal.visible and _reveal_at < 0.0:
				_reveal_at = step_time
			if reveal.visible:
				for at: float in [0.12, 0.3, 0.5, 0.66, 0.8]:
					if step_time - _reveal_at >= at:
						_shot_once("flow_land_%d" % roundi(at * 100.0))
			if reveal.visible and step_time - _reveal_at > 1.6:
				var id: StringName = (current_scene as ShopScreen).last_result().character.id
				expect(id == &"gardener", "first pull fixed to the gardener (%s)" % id)
				shot("flow_revealed")
				click_control(reveal.get_node("%OkButton"))
				next_step()
			elif step_time > 8.0:
				fail("first pull did not open")
				finish()
		9:
			if step_time > 0.8:
				var spot: SpotlightOverlay = node("SpotlightOverlay")
				expect(spot.is_open() and spot.caption_head().ends_with("획득!"), "got guide (%s)" % spot.caption_head())
				var got: StringName = (current_scene as ShopScreen).last_result().character.id
				expect(CharacterStore.new().selected_id == got, "equipped right away")
				expect(TutorialStore.new().flow == TutorialStore.Flow.FIRST_CHARACTER, "flow: first character")
				shot("flow_got")
				click_control((spot as SpotlightOverlay).next_control())
				next_step()
		10:
			if step_time > 1.0:
				shot("flow_shop_next")
				_blocked(node("%PullButton"), "pull again")
				expect(not (node("%ConfirmDialog") as Control).visible, "the shop itself is blocked now")
				_press_target(node("%BottomNav/%CharactersButton"), "on to the characters")
				next_step()
		11:
			if in_scene("CharacterSelect", 1.0) and (current_scene as CharacterSelect).is_guiding():
				shot("flow_characters_guide")
				click_control((node("Spotlight") as SpotlightOverlay).next_control())
				step_time = 0.0
			elif in_scene("CharacterSelect", 1.0) and not _shots.has("browsed"):
				_browse_characters()
			elif _shots.has("browsed") and in_scene("CharacterSelect", 0.8):
				if not _shots.has("turned"):
					_shots["turned"] = true
					expect(TutorialStore.new().has_seen(TutorialStore.SEEN_CHARACTERS), "characters seen")
					shot("flow_characters_home")
					click_control(node("%RightButton"))
					step_time = 0.0
					return
				expect((current_scene as CharacterSelect).carousel().index == _browsed_from + 2, "browsing still works while the home button is shown (E76)")
				_press_target((node("%BottomNav") as BottomNav).block(), "back home")
				next_step()
		12:
			if in_scene("MainMenu", 1.0):
				expect(_menu().highlighted_entry() == E.START, "now start (play with the new character)")
				shot("flow_menu_start")
				(node("%BottomNav") as BottomNav).start_swiped.emit()
				next_step()
		13:
			if playing(0.4):
				var want: StringName = CharacterStore.new().selected_id
				expect(session().character.id == want, "game with the new character")
				expect(controller.is_lesson(), "the first game with it is the character tutorial")
				auto_resume = false
				flow().pause()
				next_step()
		14:
			if step_time > 0.3:
				if _lesson_left:
					(node("PauseOverlay/%ResumeButton") as Button).pressed.emit()
					_director().skip()
				else:
					click_control(node("PauseOverlay/%MainMenuButton"))
					controller = null
				next_step()
		15:
			if not _lesson_left and in_scene("MainMenu", 1.0):
				expect(TutorialStore.new().flow == TutorialStore.Flow.FIRST_CHARACTER and _menu().highlighted_entry() == E.START,
					"leaving the character tutorial midway: it comes again (E75)")
				_lesson_left = true
				auto_resume = true
				step = 11
				next_step()
			elif _lesson_left and step_time > 0.8:
				expect(TutorialStore.new().flow == TutorialStore.Flow.DONE, "flow done after the lesson")
				(node("GameController/FlowChannel") as FlowChannel).quit_to_menu.emit()
				controller = null
				next_step()
		16:
			if in_scene("MainMenu", 1.0):
				expect(_menu().is_entry_enabled(E.ACHIEVEMENTS) and _menu().highlighted_entry() == E.ACHIEVEMENTS, "achievements open next")
				shot("flow_menu_achievements")
				_press_target(node("%BottomNav/%AchievementsButton"), "achievements button")
				next_step()
		17:
			if in_scene("Achievements", 1.0) and (current_scene as AchievementsScreen).guide_key() != "":
				shot("flow_%s_guide" % (current_scene as AchievementsScreen).guide_key())
				click_control((node("Spotlight") as SpotlightOverlay).next_control())
				step_time = 0.0
			elif in_scene("Achievements", 1.0):
				expect(TutorialStore.new().has_seen(TutorialStore.SEEN_HIDDEN_ACHIEVEMENTS), "hidden achievements guide seen")
				shot("flow_achievements_next")
				if not (node("%ClaimAllButton") as Button).disabled:
					_press_target(node("%ClaimAllButton"), "claim all first")
					step_time = 0.0
					return
				_press_target(node("%BottomNav/%PuzzlesButton"), "on to the puzzles")
				next_step()
		18:
			if in_scene("PuzzleMenu", 1.0) and (current_scene as PuzzleMenuScreen).guide_key() != "":
				var puzzles: PuzzleMenuScreen = current_scene as PuzzleMenuScreen
				expect((node("Spotlight") as SpotlightOverlay).caption_head() == ("퍼즐" if puzzles.guide_key() == TutorialStore.SEEN_PUZZLES else "준비 끝!"), "puzzle guide, then the end of the tour")
				shot("flow_%s_guide" % puzzles.guide_key())
				click_control((node("Spotlight") as SpotlightOverlay).next_control())
				step_time = 0.0
			elif in_scene("PuzzleMenu", 1.0):
				expect(TutorialStore.new().has_seen(TutorialStore.SEEN_PUZZLES) and TutorialStore.new().has_seen(TutorialStore.SEEN_TOUR_END), "puzzle guide seen")
				click_control(node("%BottomNav/%PuzzlesButton"))
				next_step()
		19:
			if in_scene("MainMenu", 1.0):
				expect(_menu().highlighted_entry() == -1, "all open, nothing glows")
				expect(not _menu().is_guiding() and _menu().is_entry_enabled(E.START) and _menu().is_entry_enabled(E.SHOP), "no dim, every button works")
				shot("flow_all")
				finish()


## 첫 안내의 막이 열어 둔 곳이 want인지 보고 눌러 본다 (E75).
func _press_target(want: Node, what: String, gate: Node = null) -> void:
	var shown: FlowGate = (gate if gate != null else node("%Gate")) as FlowGate
	expect(shown.target() == want, "gate opens %s (%s)" % [what, shown.target()])
	click_control(want as Control)


## 캐릭터 화면: 넘겨 보라고 했으니 먼저 넘겨야 홈 버튼이 열린다 (E76). 여러 프레임에 걸쳐 실제로 끈다.
func _browse_characters() -> void:
	var screen: CharacterSelect = current_scene as CharacterSelect
	var gate: FlowGate = node("%Gate")
	var at: Vector2 = screen.carousel().stage_area().get_global_rect().get_center() + Vector2(300.0, 0.0)  # 느린 컴퓨터에서도 넘어가게 반 장 넘게 끈다
	if _drag_frames == 0:
		expect(gate.target() == screen.carousel().stage_area(), "asked to swipe first (%s)" % gate.target())
		shot("flow_characters_swipe")
		_blocked((node("%BottomNav") as BottomNav).block(), "home before swiping")
		_blocked(screen.carousel().current_page().get_node("%LessonButton"), "trial")
		expect(not changing_scene(), "nothing else works yet")
		_browsed_from = screen.carousel().index
		touch(at, true)
	elif _drag_frames < 9:
		drag(at + Vector2(-80.0 * _drag_frames, 0.0))
	elif _drag_frames == 9:
		touch(at + Vector2(-640.0, 0.0), false)
	elif screen.carousel().index != _browsed_from and gate.target() == (node("%BottomNav") as BottomNav).block():
		_shots["browsed"] = true
		step_time = 0.0
	elif step_time > 4.0:
		fail("swiping did not open the home button (%d → %d)" % [_browsed_from, screen.carousel().index])
		_shots["browsed"] = true
	_drag_frames += 1


## 막힌 곳을 눌러 본다: 아무 일도 없어야 한다.
func _blocked(control: Node, _what: String) -> void:
	click_control(control as Control)


func _shot_once(shot_name: String) -> void:
	if not _shots.has(shot_name):
		_shots[shot_name] = true
		shot(shot_name)


func shop_guiding() -> bool:
	return (current_scene as ShopScreen).is_guiding()

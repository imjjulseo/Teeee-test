extends "res://tests/framework/test_case.gd"
## 5d 업적 (기획서 8.6 · 8.7장, 별첨 B): 업적 데이터와 능력 지표의 연결, 판 끝 평가(캐릭터 업적 단계 순서·공통 업적·
## 히든 진행), 보상, 저장, 능력이 남기는 지표, 기획서 표와 일치.

const TEST_SAVE: String = "user://test_achievements_save.cfg"


func _clean() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func before_each() -> void:
	_clean()


func after_each() -> void:
	_clean()


func _book() -> AchievementBook:
	return load("res://resources/achievements.tres") as AchievementBook


func _roster() -> CharacterRoster:
	return load("res://resources/character_roster.tres") as CharacterRoster


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _session(id: StringName, board: Board = null) -> GameSession:
	var config: GameConfig = make_config()
	if board != null:
		config.board_size = board.size
	var session: GameSession = GameSession.new(config, _rng(), board, _roster().find(id))
	session.start()
	return session


func _tracker() -> AchievementTracker:
	return AchievementTracker.new(_book(), AchievementStore.new(TEST_SAVE), ProgressStore.new(TEST_SAVE))


## 어디에도 매치가 없는 판: 색 = (x + 2y) mod 4.
func _plain_board(size: int, player: Vector2i) -> Board:
	var board: Board = Board.new(size)
	for pos: Vector2i in board.all_positions():
		board.set_color_block(pos, (pos.x + 2 * pos.y) % 4)
	board.set_player(player)
	return board


## 5x5, 플레이어 (2,3). UP 이동 시 (2,2)에서 color 매치.
func _match_ready_board(color: int) -> Board:
	var board: Board = _plain_board(5, Vector2i(2, 3))
	for pos: Vector2i in [Vector2i(2, 2), Vector2i(2, 1), Vector2i(1, 2), Vector2i(3, 2)]:
		board.set_color_block(pos, color)
	return board


func _names(completions: Array[AchievementTracker.Completion]) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for completion: AchievementTracker.Completion in completions:
		names.append(completion.name)
	return names


# --- 데이터 ---------------------------------------------------------------------

func test_book_is_valid_and_covers_the_roster() -> void:
	var book: AchievementBook = _book()
	assert_true(book.validate().is_empty(), "%s" % [book.validate()])
	assert_eq([book.common.size(), book.chains.size(), book.hidden.size()], [14, 28, 3], "6 progress + 7 skill + collection, gacha characters only (12/06)")
	assert_eq([book.common_coin(0), book.common_coin(2), book.common_diamond(2), book.common_reward_text(1)], [0, 0, 0, ""],
		"common achievements are records only (E50)")
	assert_eq([book.tier_coin(0), book.tier_coin(1), book.tier_coin(2), book.tier_diamond(1), book.tier_diamond(2)], [50, 150, 300, 0, 0],
		"character tiers pay coins only (1128j)")
	var pending: Array[StringName] = []
	for character: CharacterData in _roster().characters:
		if book.chain_for(character.id) == null:
			pending.append(character.id)
	assert_eq(pending, [&"basic", &"racer", &"pachy", &"ambi"] as Array[StringName],
		"basic and the hidden characters have no character achievements (12/06)")


## 업적이 보는 지표는 모두 누군가 남기는 지표다 (능력의 METRIC_* 또는 RunMetrics의 판 공통 지표).
func test_every_metric_is_produced() -> void:
	var known: Dictionary[StringName, bool] = {}
	for key: String in RunMetrics.new().get_script().get_script_constant_map():
		var value: Variant = RunMetrics.new().get_script().get_script_constant_map()[key]
		if value is StringName:
			known[value] = true
	for character: CharacterData in _roster().characters:
		if character.ability == null:
			continue
		var constants: Dictionary = (character.ability.get_script() as Script).get_script_constant_map()
		for key: String in constants:
			if key.begins_with("METRIC_"):
				known[constants[key]] = true
	for chain: CharacterAchievementChain in _book().chains:
		for metric: String in chain.metrics:
			assert_true(known.has(StringName(metric)), "%s uses a produced metric (%s)" % [chain.character_id, metric])
	for item: HiddenAchievement in _book().hidden:
		assert_true(known.has(item.metric), "hidden %s metric" % item.character_id)
	var skill: Dictionary = PlaySkillMetrics.new().get_script().get_script_constant_map()
	for key: String in skill:
		known[skill[key]] = true
	for item: CommonAchievement in _book().common:
		for metric: String in item.run_metrics:
			assert_true(known.has(StringName(metric)), "common %s uses a produced metric (%s)" % [item.stat, metric])


func test_design_doc_matches_the_book() -> void:
	var book: AchievementBook = _book()
	var doc: String = FileAccess.get_file_as_string("res://docs/game_design.md")
	for chain: CharacterAchievementChain in book.chains:
		var row: String = "| %s | %s |" % [_roster().find(chain.character_id).display_name, " | ".join(chain.texts)]
		assert_true(doc.contains(row), "별첨 B row '%s'" % row)
	for item: CommonAchievement in book.common:
		var goals: PackedStringArray = PackedStringArray()
		for goal: int in item.goals:
			goals.append(AchievementTracker.format_count(goal))
		var row: String = "| %s | %s | %s |" % [item.name, item.text, " / ".join(goals)]
		if not item.texts.is_empty():
			row = "| %s | %s |" % [item.name, " | ".join(item.texts)]
		assert_true(doc.contains(row), "8.6 row '%s'" % row)
	for item: HiddenAchievement in book.hidden:
		assert_true(doc.contains("| %s | %s |" % [_roster().find(item.character_id).display_name, item.text]), "8.7 %s" % item.character_id)
	assert_true(doc.contains("입문 코인 %d · 숙련 코인 %d · 극한 코인 %d" % [book.tier_coin(0), book.tier_coin(1), book.tier_coin(2)]))


# --- 평가 ------------------------------------------------------------------------

func test_character_tiers_complete_in_order_and_are_claimed_by_hand() -> void:
	var session: GameSession = _session(&"gardener")
	session.metrics.record_max(GrowAllAbility.METRIC_GROWN_ONCE, 16)
	session.metrics.add(GrowAllAbility.METRIC_USES, 15)
	session.metrics.add(GrowAllAbility.METRIC_GROWN, 50)
	var completions: Array[AchievementTracker.Completion] = _tracker().record_game(session, 0)
	assert_eq(_names(completions), PackedStringArray(["정원사 입문", "정원사 숙련"]), "tier 2 opens after tier 1 in the same game")
	var store: AchievementStore = AchievementStore.new(TEST_SAVE)
	assert_true(store.is_done("gardener_1") and store.is_done("gardener_2") and not store.is_done("gardener_3"))
	assert_eq(store.progress_of("gardener_3"), 50, "progress kept")
	var progress: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_eq([progress.coins, progress.diamonds], [0, 0], "nothing paid until claimed (E38)")
	var tracker: AchievementTracker = _tracker()
	var status: Array[AchievementTracker.TierStatus] = tracker.chain_status(&"gardener")
	assert_eq([status[0].done, status[1].done, status[2].done, status[2].value, status[2].goal], [true, true, false, 50, 130])
	assert_true(status[0].can_claim() and status[1].can_claim() and not status[2].can_claim())
	assert_true(tracker.has_claimable())
	assert_true(tracker.claim(status[0]) and tracker.claim(status[1]))
	assert_false(tracker.claim(status[0]), "only once")
	assert_false(tracker.claim(status[2]), "not reached")
	progress = ProgressStore.new(TEST_SAVE)
	assert_eq([progress.coins, progress.diamonds], [200, 0], "입문 ● 50 + 숙련 ● 150")
	assert_false(_tracker().has_claimable(), "claims are saved")


func test_claim_all_takes_every_reward_once() -> void:
	var session: GameSession = _session(&"gardener")
	session.metrics.record_max(GrowAllAbility.METRIC_GROWN_ONCE, 16)
	session.metrics.add(GrowAllAbility.METRIC_USES, 15)
	_tracker().record_game(session, 0)
	var tracker: AchievementTracker = _tracker()
	assert_eq(tracker.claimable_count(), 2)
	assert_eq(tracker.claim_all().size(), 2)
	assert_eq(ProgressStore.new(TEST_SAVE).coins, 200, "입문 ● 50 + 숙련 ● 150")
	assert_eq([tracker.claim_all().size(), _tracker().claimable_count(), _tracker().has_claimable()], [0, 0, false], "nothing left, saved")


func test_locked_tier_does_not_progress() -> void:
	var session: GameSession = _session(&"gardener")
	session.metrics.add(GrowAllAbility.METRIC_USES, 20)  # 숙련 조건만
	assert_eq(_tracker().record_game(session, 0).size(), 0)
	var store: AchievementStore = AchievementStore.new(TEST_SAVE)
	assert_eq([store.progress_of("gardener_1"), store.progress_of("gardener_2")], [0, 0], "tier 2 locked until tier 1")
	var status: Array[AchievementTracker.TierStatus] = _tracker().chain_status(&"gardener")
	assert_eq([status[0].open, status[1].open], [true, false])


func test_only_the_played_character_progresses() -> void:
	var session: GameSession = _session(&"clock")
	session.metrics.record_max(GrowAllAbility.METRIC_GROWN_ONCE, 100)
	assert_eq(_tracker().record_game(session, 0).size(), 0)
	assert_false(AchievementStore.new(TEST_SAVE).is_done("gardener_1"))


func test_common_achievements_accumulate_over_games() -> void:
	for i: int in 10:
		var session: GameSession = _session(&"basic")
		session.stats.blocks_cleared = 40
		var completions: Array[AchievementTracker.Completion] = _tracker().record_game(session, 0)
		if i == 9:
			assert_true(_names(completions).has("단골 I"), "10 games")
		if i == 7:
			assert_true(_names(completions).has("블록 부수기 I"), "320 blocks ≥ 300 on the 8th game (%s)" % [_names(completions)])
	var store: AchievementStore = AchievementStore.new(TEST_SAVE)
	assert_eq([store.stat("games"), store.stat("blocks")], [10, 400])
	var tracker: AchievementTracker = _tracker()
	assert_true(AchievementStore.new(TEST_SAVE).is_claimed(tracker.book.common[3].id_for(0)), "no reward → counted as received at once (E50)")
	var games: AchievementTracker.TierStatus = tracker.common_status(tracker.book.common[3], 0)
	assert_eq([games.name, games.text, games.value, games.goal, games.can_claim(), games.reward], ["단골 II", "플레이한 판 100", 10, 100, false, ""], "next tier shown right away")
	assert_false(tracker.has_claimable(), "nothing to claim, no red dot")
	assert_eq(ProgressStore.new(TEST_SAVE).coins, 0, "no coins from common achievements")


func test_best_score_and_owned_characters() -> void:
	var progress: ProgressStore = ProgressStore.new(TEST_SAVE)
	for id: StringName in [&"gardener", &"clock", &"twins", &"wall", &"zeus"]:
		progress.unlock(id)
	var tracker: AchievementTracker = AchievementTracker.new(_book(), AchievementStore.new(TEST_SAVE), progress)
	assert_eq(_names(tracker.check_common(5000)), PackedStringArray(["최고 기록 I", "수집가 I"]))
	assert_eq(tracker.check_common(5000).size(), 0, "once")
	assert_eq(ProgressStore.new(TEST_SAVE).coins, 0, "reaching pays nothing")
	var lines: Array[PackedStringArray] = GameController.achievement_lines(_tracker().check_common(12000))
	assert_eq(lines, [PackedStringArray(["업적 최고 기록 II", "달성"])] as Array[PackedStringArray], "record only: no claim on the result screen")
	var fresh: AchievementTracker = _tracker()
	assert_false(fresh.claim(fresh.common_status(fresh.book.common[2], 12000)), "nothing to claim")
	assert_eq(ProgressStore.new(TEST_SAVE).coins, 0)
	var best: AchievementTracker.TierStatus = fresh.common_status(fresh.book.common[2], 12000)
	assert_eq([best.name, best.value, best.goal, best.done], ["최고 기록 III", 12000, 20000, false], "next tier after II")


func test_hidden_achievement_below_goal_only_records_progress() -> void:
	var session: GameSession = _session(&"basic")
	session.metrics.add(RunMetrics.STRAIGHT_MATCHES, 4)
	assert_eq(_tracker().record_game(session, 0).size(), 0, "4 of 5")
	var store: AchievementStore = AchievementStore.new(TEST_SAVE)
	assert_eq(store.progress_of("h_pachy"), 4)
	assert_false(store.is_done("h_pachy"))
	assert_false(ProgressStore.new(TEST_SAVE).is_unlocked(&"pachy"))


## 히든 업적: 달성 → 업적 화면에서 받기 → 캐릭터 해금 (E63).
func test_hidden_achievement_unlocks_its_character_when_claimed() -> void:
	var session: GameSession = _session(&"basic")
	session.metrics.add(RunMetrics.STRAIGHT_MATCHES, 5)
	var completions: Array[AchievementTracker.Completion] = _tracker().record_game(session, 0)
	assert_eq(_names(completions), PackedStringArray(["돌머리"]))
	assert_eq(GameController.achievement_lines(completions), [PackedStringArray(["업적 돌머리", "업적에서 받기"])] as Array[PackedStringArray])
	assert_false(ProgressStore.new(TEST_SAVE).is_unlocked(&"pachy"), "not yet: claimed on the achievement screen")
	var tracker: AchievementTracker = _tracker()
	assert_eq([tracker.claimable_count(), tracker.has_claimable()], [1, true], "red dot on the achievement button")
	var claimed: Array[AchievementTracker.TierStatus] = tracker.claim_all()
	assert_eq([claimed.size(), claimed[0].character_id], [1, &"pachy"])
	assert_true(ProgressStore.new(TEST_SAVE).is_unlocked(&"pachy"))
	assert_false(ProgressStore.new(TEST_SAVE).is_unlocked(&"racer"), "only the achieved one")
	assert_false(_tracker().has_claimable(), "claimed once")
	var again: GameSession = _session(&"basic")
	again.metrics.add(RunMetrics.STRAIGHT_MATCHES, 9)
	assert_eq(_tracker().record_game(again, 0).size(), 0, "already done")


## 바로 해금되던 때(E39)에 이미 얻은 캐릭터는 받은 것으로 친다.
func test_hidden_character_from_an_old_save_needs_no_claim() -> void:
	var store: AchievementStore = AchievementStore.new(TEST_SAVE)
	store.mark_done("h_pachy")
	store.save()
	ProgressStore.new(TEST_SAVE).unlock(&"pachy")
	assert_false(_tracker().has_claimable())


func test_result_lines() -> void:
	var completions: Array[AchievementTracker.Completion] = [AchievementTracker.Completion.new("단골 I", "● 100")]
	assert_eq(GameController.achievement_lines(completions), [PackedStringArray(["업적 단골 I", "업적에서 받기"])] as Array[PackedStringArray], "the reward is claimed on the achievement screen")
	assert_eq([AchievementTracker.format_count(30000), AchievementTracker.format_count(500), AchievementTracker.format_count(1234567)],
		["30,000", "500", "1,234,567"])


# --- 지표 ------------------------------------------------------------------------

func test_run_metrics_movement_habits() -> void:
	var metrics: RunMetrics = RunMetrics.new()
	for _i: int in 4:
		metrics.on_move(Vector2i.RIGHT)
	metrics.on_move_match()
	assert_eq(metrics.value(RunMetrics.STRAIGHT_MATCHES), 0, "4 in a row is not enough")
	metrics.on_move(Vector2i.RIGHT)
	metrics.on_move_match()
	assert_eq(metrics.value(RunMetrics.STRAIGHT_MATCHES), 1, "5 in a row")
	metrics.record_max(&"x", 3)
	metrics.record_max(&"x", 2)
	assert_eq(metrics.value(&"x"), 3)


## 양손 쓰기 (E62): 미는 방향이 아니라 스와이프를 시작한 화면 절반(손)을 센다. 옆 칸 탭과 막힌 입력은 세지 않는다.
func test_both_hands_counts_the_screen_half() -> void:
	var flow: GameFlow = GameFlow.new(make_config())
	flow.start_new_game()
	var metrics: RunMetrics = flow.session.metrics
	for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		flow.request_move(dir, 0)
	assert_eq(metrics.value(RunMetrics.BOTH_SIDES_SWIPES), 0, "every direction, but all on the left half")
	for _i: int in 3:
		flow.request_move(Vector2i.UP, 1)
	assert_eq(metrics.value(RunMetrics.BOTH_SIDES_SWIPES), 3, "min(left 4, right 3)")
	flow.request_move_toward(flow.session.board.player_position(0) + Vector2i.LEFT)
	flow.pause()
	flow.request_move(Vector2i.LEFT, 1)
	assert_eq(metrics.value(RunMetrics.BOTH_SIDES_SWIPES), 3, "taps and paused input do not count")


func test_session_fills_common_metrics() -> void:
	var session: GameSession = _session(&"basic", _match_ready_board(1))
	session.request_move(Vector2i.UP)
	assert_eq(session.stats.blocks_cleared, 4)
	session.advance(2.0)
	session.metrics.fill_from_session(session)
	assert_eq(session.metrics.value(RunMetrics.MATCHES), 1)
	assert_eq(session.metrics.value(RunMetrics.MOVES_PER_SECOND_X100), 50, "1 move in 2 s")


func test_gardener_reports_grown_seeds() -> void:
	var session: GameSession = _session(&"gardener")
	for pos: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]:
		session.board.set_seed(pos, 1, 1.0, 1.0)
	session.ability.trigger(session)
	assert_eq([session.metrics.value(GrowAllAbility.METRIC_GROWN_ONCE), session.metrics.value(GrowAllAbility.METRIC_USES),
		session.metrics.value(GrowAllAbility.METRIC_GROWN)], [3, 1, 3])


func test_clock_counts_matches_during_one_stop() -> void:
	var session: GameSession = _session(&"clock", _match_ready_board(1))
	session.ability.trigger(session)
	session.recipes.set_recipe_colors(0, PackedInt32Array([1, 2]))
	session.request_move(Vector2i.UP)
	assert_eq(session.metrics.value(TimeStopAbility.METRIC_STOP_MATCHES), 1)
	session.advance(5.0)  # 정지 끝
	(session.ability as TimeStopAbility).trigger(session)
	assert_eq(session.metrics.value(TimeStopAbility.METRIC_STOP_MATCHES), 1, "a new stop starts again from 0 (max kept)")


func test_wall_counts_pure_wall_recipes() -> void:
	var board: Board = _plain_board(5, Vector2i(1, 2))
	for pos: Vector2i in [Vector2i(0, 1), Vector2i(0, 3), Vector2i(0, 2)]:
		board.set_color_block(pos, 1)
	var session: GameSession = _session(&"wall", board)
	session.recipes.set_recipe_colors(0, PackedInt32Array([1, 1]))
	session.recipes.recipes[0].progress = 1
	session.request_move(Vector2i.LEFT)
	assert_eq(session.metrics.value(WallAbility.METRIC_WALL_MATCHES), 1)
	assert_eq(session.metrics.value(WallAbility.METRIC_WALLS), 1)
	assert_eq(session.metrics.value(WallAbility.METRIC_PURE_RECIPES), 1, "completed by a wall match")


func test_bounty_counts_hunts() -> void:
	var session: GameSession = _session(&"bounty", _match_ready_board(1))
	(session.ability as BountyAbility).bounty_color = 1
	session.request_move(Vector2i.UP)
	assert_eq(session.metrics.value(BountyAbility.METRIC_HUNTS), 1)


# --- 실력형 공통 업적 (12/06) -----------------------------------------------------

func _outcome(advanced: int, completed: int) -> RecipeSet.ClearOutcome:
	var outcome: RecipeSet.ClearOutcome = RecipeSet.ClearOutcome.new()
	for i: int in advanced:
		outcome.advanced_slots.append(i)
	for i: int in completed:
		outcome.completed_slots.append(i)
	return outcome


func test_skill_color_streak_breaks_on_colorless_matches() -> void:
	var metrics: RunMetrics = RunMetrics.new()
	for color: int in [1, 1, 1, 2, 2]:
		metrics.on_player_match(color, true, 30.0, 1.0, true, Vector2i.ZERO)
	assert_eq(metrics.value(PlaySkillMetrics.COLOR_STREAK), 3)
	metrics.on_player_match(2, false, 30.0, 0.0, true, Vector2i.ZERO)  # 피의 시간 매치
	metrics.on_player_match(2, true, 30.0, 1.0, true, Vector2i.ZERO)
	metrics.on_player_match(2, true, 30.0, 1.0, true, Vector2i.ZERO)
	assert_eq(metrics.value(PlaySkillMetrics.COLOR_STREAK), 3, "the colorless match restarts the streak (2 after it)")


func test_skill_clutch_useful_and_multi() -> void:
	var metrics: RunMetrics = RunMetrics.new()
	metrics.on_player_match(0, true, 0.5, 2.0, true, Vector2i.ZERO)
	metrics.on_player_match(0, true, 0.5, 0.0, true, Vector2i.ZERO)  # 시간을 얻지 못함
	metrics.on_player_match(0, true, 1.5, 2.0, false, Vector2i.ZERO)  # 헛매치
	metrics.on_player_match(0, true, 1.5, 2.0, true, Vector2i.ZERO)
	assert_eq(metrics.value(PlaySkillMetrics.CLUTCH_MATCHES), 1, "below 1 s and time gained")
	assert_eq(metrics.value(PlaySkillMetrics.USEFUL_STREAK), 2, "two filling matches before the wasted one")
	metrics.on_outcome(_outcome(2, 2))
	metrics.on_outcome(_outcome(3, 3))
	metrics.on_outcome(_outcome(1, 1))
	assert_eq([metrics.value(PlaySkillMetrics.MULTI_COMPLETIONS), metrics.value(PlaySkillMetrics.COMPLETIONS_ONCE)], [2, 3])
	metrics.on_coin_chain(1)
	metrics.on_coin_chain(3)
	metrics.on_coin_chain(2)
	assert_eq(metrics.value(PlaySkillMetrics.COIN_CHAIN), 3)


func test_skill_laps_and_clean_path() -> void:
	var metrics: RunMetrics = RunMetrics.new()
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for pos: Vector2i in cells:
		metrics.on_visit(pos, 4)
	assert_eq(metrics.value(PlaySkillMetrics.LAPS), 1, "every cell of a 2×2 board")
	metrics.on_player_match(0, true, 30.0, 1.0, true, Vector2i(0, 1))
	assert_eq(metrics.value(PlaySkillMetrics.CLEAN_PATH_STREAK), 1, "no cell twice since the start")
	metrics.on_visit(Vector2i(1, 1), 4)
	metrics.on_player_match(0, true, 30.0, 1.0, true, Vector2i(1, 1))
	metrics.on_visit(Vector2i(1, 0), 4)
	metrics.on_visit(Vector2i(1, 1), 4)  # 같은 구간에서 다시 밟음
	metrics.on_player_match(0, true, 30.0, 1.0, true, Vector2i(1, 1))
	metrics.on_visit(Vector2i(0, 1), 4)
	metrics.on_player_match(0, true, 30.0, 1.0, true, Vector2i(0, 1))
	assert_eq(metrics.value(PlaySkillMetrics.CLEAN_PATH_STREAK), 2, "the revisit broke the streak")


func test_session_reports_skill_metrics() -> void:
	var session: GameSession = _session(&"basic", _match_ready_board(1))
	session.recipes.set_recipe_colors(0, PackedInt32Array([1, 2]))
	session.request_move(Vector2i.UP)
	assert_eq(session.metrics.value(PlaySkillMetrics.COLOR_STREAK), 1)
	assert_eq(session.metrics.value(PlaySkillMetrics.USEFUL_STREAK), 1, "the match filled a recipe")
	assert_eq(session.metrics.value(PlaySkillMetrics.CLEAN_PATH_STREAK), 1)
	var vampire: GameSession = _session(&"vampire")
	vampire.ability.trigger(vampire)
	assert_false(vampire.ability.match_has_color(), "blood matches have no color")


func test_skill_commons_complete_from_one_game_and_record_only() -> void:
	var session: GameSession = _session(&"basic")
	session.metrics.on_coin_chain(3)
	var completions: Array[AchievementTracker.Completion] = _tracker().record_game(session, 0)
	assert_eq(_names(completions), PackedStringArray(["금화 사냥 I", "금화 사냥 II"]))
	assert_eq(GameController.achievement_lines(completions)[0], PackedStringArray(["업적 금화 사냥 I", "달성"]))
	var tracker: AchievementTracker = _tracker()
	var coin: CommonAchievement = tracker.book.common[9]
	var status: AchievementTracker.TierStatus = tracker.common_status(coin, 0)
	assert_eq([status.name, status.text, status.value, status.goal], ["금화 사냥 III", "금화를 4초 안에 이어서 4개", 3, 4],
		"best value so far is the progress")
	assert_eq(tracker.check_common(0).size(), 0, "skill achievements are only judged at the end of a game")
	var multi: CommonAchievement = tracker.book.common[8]
	assert_eq([String(multi.metric_for(0)), String(multi.metric_for(2))], ["skill_multi_completions", "skill_completions_once"])


func test_collection_counts_characters_that_triggered() -> void:
	for id: StringName in [&"gardener", &"clock", &"gardener", &"twins", &"joker", &"fever"]:
		var session: GameSession = _session(id)
		if id != &"twins":
			session.trigger_ability()
		_tracker().record_game(session, 0)
	var store: AchievementStore = AchievementStore.new(TEST_SAVE)
	assert_eq(store.ability_character_count(), 4, "gardener · clock · joker · fever (twins never triggered, duplicates once)")
	var tracker: AchievementTracker = _tracker()
	var collection: AchievementTracker.TierStatus = tracker.common_status(tracker.book.common[13], 0)
	assert_eq([collection.name, collection.value, collection.goal], ["도감 I", 4, 5])
extends "res://tests/framework/test_case.gd"
## 5a 진행 기반 (기획서 8.2 · 8.4장): 경험치 곡선, 판 끝 정산(코인·경험치·레벨업 보상·선택권), 보드 단계,
## 진행 저장, 다이아 부활(판당 1번).

const TEST_SAVE: String = "user://test_progression_save.cfg"
const Grade = CharacterData.Grade


func _progression() -> ProgressionConfig:
	return load("res://resources/progression.tres") as ProgressionConfig


func _clean() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func before_each() -> void:
	_clean()


func after_each() -> void:
	_clean()


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


# --- 수치 ---------------------------------------------------------------------

func test_exp_curve() -> void:
	var p: ProgressionConfig = _progression()
	var needs: Array[int] = []
	for level: int in [1, 2, 10, 19, 20, 21, 22, 30]:
		needs.append(p.exp_to_next(level))
	assert_eq(needs, [500, 600, 1400, 2300, 2400, 2620, 2880, 6400] as Array[int],
		"linear 500 + 100 × (Lv − 1) below Lv20, then 2400 + 200d + 20d² (11/17, E46)")
	assert_eq([_total_exp(p, 20, 0), _total_exp(p, 30, 0), _total_exp(p, 40, 0)], [26600, 65300, 162000], "cumulative exp in the 11/17 sheet")
	assert_eq([p.coins_for_level(1), p.coins_for_level(2), p.coins_for_level(3), p.coins_for_level(7), p.coins_for_level(8),
		p.coins_for_level(11), p.coins_for_level(21), p.coins_for_level(31), p.coins_for_level(39), p.coins_for_level(41)],
		[0, 10, 10, 15, 20, 25, 40, 110, 210, 245], "1.7% of the exp that level needed, to 5 (1128j table)")
	assert_eq([p.coins_for_level(5), p.coins_for_level(10), p.coins_for_level(40)], [0, 0, 0], "ticket levels give the ticket only")
	var total: int = 0
	for level: int in range(2, 41):
		total += p.coins_for_level(level)
	assert_eq(total, 2095, "coins up to Lv40 (1128j)")
	assert_eq(p.level_up_for(7).diamonds, 0, "no diamonds from levels (1128j)")
	assert_eq(p.ticket_levels, {5: Grade.RARE, 10: Grade.HERO, 15: Grade.RARE, 20: Grade.LEGEND, 25: Grade.HERO,
		30: Grade.LEGEND, 35: Grade.MYTH, 40: Grade.MYTH} as Dictionary[int, int], "level tickets C B C A B A S S (E46)")


func test_exp_and_coins_from_length_and_score() -> void:
	var p: ProgressionConfig = _progression()
	assert_eq(p.exp_for_run(5000, 120.0, 60.0), 1279, "the 1128j sheet's example: 385 × 2 + 0.00144 × 5000^1.5 = 770 + 509")
	assert_eq(p.coins_for_run(1279, 30), 90, "0.047 × 1279 = 60 (floored), plus 30 picked")
	assert_eq(p.exp_for_run(-5, 120.0, 60.0), 770, "negative score counts as 0, two minutes = 770")
	assert_eq(p.exp_for_run(0, 0.0, 60.0), 0, "no length and no score, no exp")
	assert_eq([p.exp_for_run(9000, 60.9, 60.0), p.exp_for_run(0, 61.0, 60.0)], [0, 391], "a 60 s game must last 61 s to give exp, even with a high score (E47)")
	assert_eq([p.exp_for_run(0, 45.9, 45.0), p.exp_for_run(0, 46.0, 45.0)], [0, 295], "the line follows the game's own time limit (Lv2: 46 s)")
	assert_eq(RunRewards.compute(9000, 30.0, 60.0, 4, 1, 0, p).coins, 4, "and so only the picked coins")
	assert_true(p.exp_for_run(16000, 90.0, 60.0) - p.exp_for_run(8000, 90.0, 60.0) > p.exp_for_run(8000, 90.0, 60.0) - p.exp_for_run(0, 90.0, 60.0),
		"the score part grows faster than the score (power 1.5)")


func test_exp_formula_is_data() -> void:
	var p: ProgressionConfig = ProgressionConfig.new()
	p.exp_per_minute = 0.0
	p.exp_score_factor = 0.01
	p.exp_score_power = 1.0
	p.curve_from_level = 3
	p.linear_base = 10
	p.linear_step = 5
	p.curve_base = 100
	p.curve_step = 0
	p.curve_square = 1.5
	assert_eq([p.exp_for_run(1000, 99.0, 60.0), p.exp_to_next(1), p.exp_to_next(2), p.exp_to_next(3), p.exp_to_next(5)], [10, 10, 15, 100, 106],
		"every number comes from the resource")
	assert_true(p.validate().is_empty())
	p.linear_base = 0
	assert_false(p.validate().is_empty(), "a level that needs 0 exp is invalid")


func test_board_stages() -> void:
	var p: ProgressionConfig = _progression()
	var base: GameConfig = make_config()
	var one: GameConfig = p.stage_for_level(1).apply_to(base)
	assert_eq([one.color_count, one.recipe_lengths, one.refill_total_start, one.refill_total_end, one.game_duration],
		[3, PackedInt32Array([2, 3]), 10.0, 4.0, 40.0], "Lv1: 3 colors, 2 recipes, refill 10 → 4 s, 40 s")
	var two: GameConfig = p.stage_for_level(2).apply_to(base)
	assert_eq([two.color_count, two.recipe_lengths, two.game_duration], [4, PackedInt32Array([2, 3]), 45.0], "Lv2: green opens (E64), 45 s")
	var main: GameConfig = p.stage_for_level(30).apply_to(base)
	assert_eq([main.color_count, main.recipe_lengths, main.game_duration], [4, PackedInt32Array([2, 3, 4]), 60.0], "Lv3+ = main board")
	assert_eq(base.color_count, 4, "base config untouched")
	var session: GameSession = GameSession.new(one, _rng())
	assert_eq(session.recipes.slot_count(), 2)
	assert_eq(session.board.color_counts(3), PackedInt32Array([27, 27, 26]), "3-color board (80 blocks)")


# --- 판 끝 정산 ---------------------------------------------------------------

func test_rewards_level_up_and_board_upgrade() -> void:
	var r: RunRewards.Result = RunRewards.compute(0, 100.0, 60.0, 3, 1, 0, _progression())  # 385 × 100/60 = 641
	assert_eq([r.coins, r.exp_gained], [33, 641], "0.047 × 641 = 30, plus 3 picked")
	assert_eq([r.level_after, r.exp_after, r.exp_needed], [2, 141, 600], "500 to Lv2, 141 left of 600")
	assert_eq(r.level_ups.size(), 1)
	assert_eq([r.level_ups[0].level, r.level_ups[0].coins, r.level_ups[0].diamonds, r.level_ups[0].ticket_grade], [2, 10, 0, -1])
	assert_true(r.board_upgraded())
	assert_eq(r.upgraded_description, "초록 블록, 제한시간 45초")
	assert_eq(r.next_stage_description, "4칸 족보, 제한시간 60초")
	assert_eq(ResultPanel.reward_lines(r), [PackedStringArray(["새 규칙", "초록 블록, 제한시간 45초"])] as Array[PackedStringArray], "no level rewards on the result (E36)")


func test_rewards_several_levels_milestone_and_ticket() -> void:
	var r: RunRewards.Result = RunRewards.compute(0, 389.7, 60.0, 0, 8, 0, _progression())  # 2500 exp: Lv8 1200 + Lv9 1300
	assert_eq([r.level_after, r.exp_after, r.exp_needed], [10, 0, 1400])
	assert_eq(r.level_ups.map(func(up: RunRewards.LevelUp) -> int: return up.level), [9, 10])
	assert_eq([r.level_ups[0].coins, r.level_ups[1].coins, r.level_ups[1].diamonds], [20, 0, 0], "Lv9 coins, Lv10 the ticket only")
	assert_eq([r.level_ups[0].ticket_grade, r.level_ups[1].ticket_grade], [-1, Grade.HERO], "Lv10 hero ticket")
	assert_false(r.board_upgraded(), "already the main board")
	assert_eq(r.next_stage_description, "")
	assert_eq(ResultPanel.reward_lines(r), [] as Array[PackedStringArray], "tickets are not on the result either")


func test_bar_steps_fill_each_level_in_turn() -> void:
	var p: ProgressionConfig = _progression()
	var stay: RunRewards.Result = RunRewards.compute(0, 61.0, 60.0, 0, 3, 10, p)  # 391 exp
	assert_eq(stay.bar_steps.size(), 1)
	assert_near(stay.bar_steps[0].from, 10.0 / p.exp_to_next(3))
	assert_near(stay.bar_steps[0].to, 401.0 / p.exp_to_next(3))
	var two: RunRewards.Result = RunRewards.compute(0, 389.7, 60.0, 0, 8, 600, p)  # 2500 exp: Lv8 나머지 600 + Lv9 1300 + 600 남음
	assert_eq(two.bar_steps.map(func(step: RunRewards.BarStep) -> int: return step.level), [8, 9, 10])
	assert_near(two.bar_steps[0].from, 0.5)
	assert_near(two.bar_steps[0].to, 1.0)
	assert_near(two.bar_steps[1].from, 0.0)
	assert_near(two.bar_steps[1].to, 1.0)
	assert_near(two.bar_steps[2].to, float(two.exp_after) / two.exp_needed)


# --- 레벨 보상 받기 (E36) ------------------------------------------------------

func test_level_up_pays_nothing_until_claimed() -> void:
	var p: ProgressionConfig = _progression()
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	store.apply_rewards(RunRewards.compute(0, 389.7, 60.0, 0, 8, 0, p))  # 2500 exp: Lv8 → 10
	assert_eq([store.level, store.coins, store.diamonds, store.ticket_count(Grade.HERO)], [10, 117, 0, 0], "only the run's coins (0.047 × 2500)")
	assert_eq(store.claimable_levels(), [2, 3, 4, 5, 6, 7, 8, 9, 10] as Array[int], "every reached level")


func test_claim_pays_once_and_is_saved() -> void:
	var p: ProgressionConfig = _progression()
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	store.set_level(10)
	assert_true(store.claim_level_reward(p.level_up_for(10)))
	assert_eq([store.coins, store.diamonds, store.ticket_count(Grade.HERO)], [0, 0, 1], "Lv10: the milestone ticket only")
	assert_false(store.claim_level_reward(p.level_up_for(10)), "only once")
	assert_eq(store.ticket_count(Grade.HERO), 1)
	assert_true(store.claim_level_reward(p.level_up_for(2)), "any order")
	var again: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_false(again.is_reward_claimable(10), "saved")
	assert_true(again.is_reward_claimable(3))
	assert_eq([again.coins, again.diamonds, again.ticket_count(Grade.HERO)], [10, 0, 1], "Lv2: 10 coins")


func test_cannot_claim_unreached_or_level_one() -> void:
	var p: ProgressionConfig = _progression()
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	store.set_level(3)
	assert_false(store.claim_level_reward(p.level_up_for(4)), "not reached")
	assert_false(store.claim_level_reward(p.level_up_for(1)), "Lv1 has no reward")
	assert_eq(store.coins, 0)


func test_empty_run_gives_only_picked_coins() -> void:
	var r: RunRewards.Result = RunRewards.compute(0, 0.0, 60.0, 20, 3, 10, _progression())
	assert_eq([r.coins, r.exp_gained, r.level_after, r.exp_after, r.level_ups.size()], [20, 0, 3, 10, 0])


# --- 저장 ---------------------------------------------------------------------

func test_progress_starts_with_only_the_basic_character() -> void:
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_eq([store.level, store.experience, store.coins, store.diamonds], [1, 0, 0, 0])
	assert_true(store.is_unlocked(&"basic"))
	assert_false(store.is_unlocked(&"gardener"))


func test_progress_saves_and_reloads() -> void:
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	store.apply_rewards(RunRewards.compute(0, 389.7, 60.0, 5, 8, 0, _progression()))  # 2500 exp: Lv8 → 10, coins 117 + 5
	store.add_currency(0, 80)
	store.add_ticket(Grade.HERO)
	store.unlock(&"clock")
	assert_true(store.spend_diamonds(20))
	assert_false(store.spend_diamonds(1000), "not enough")
	var again: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_eq([again.level, again.experience, again.coins, again.diamonds], [10, 0, 122, 80 - 20])
	assert_eq(again.ticket_count(Grade.HERO), 1)
	assert_true(again.is_unlocked(&"clock"))
	assert_eq(SaveData.new(TEST_SAVE).loaded_version(), SaveData.CURRENT_VERSION)


func test_progress_keeps_other_save_keys() -> void:
	BestScoreStore.new(TEST_SAVE).submit(900)
	CharacterStore.new(TEST_SAVE).select(&"clock")
	ProgressStore.new(TEST_SAVE).add_currency(100, 5)
	assert_eq(BestScoreStore.new(TEST_SAVE).best, 900)
	assert_eq(CharacterStore.new(TEST_SAVE).selected_id, &"clock")
	BestScoreStore.new(TEST_SAVE).submit(1000)
	assert_eq(ProgressStore.new(TEST_SAVE).coins, 100)


func test_version_2_file_is_reset() -> void:
	var old: ConfigFile = ConfigFile.new()
	old.set_value("meta", "version", 2)
	old.set_value("score", "best", 4200)
	old.save(TEST_SAVE)
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_eq([store.level, store.coins], [1, 0])
	assert_eq(BestScoreStore.new(TEST_SAVE).best, 0, "old saves are reset (E26)")


# --- 부활 ---------------------------------------------------------------------

func _flow_with_diamonds(diamonds: int, duration: float = 1.0) -> GameFlow:
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	store.add_currency(0, diamonds)
	var config: GameConfig = make_config()
	config.game_duration = duration
	config.revive_ready_time = 0.0
	var flow: GameFlow = GameFlow.new(config)
	flow.revive_policy = PaidRevivePolicy.new(store, 20)
	flow.start_new_game(_rng())
	flow.request_move(Vector2i.ZERO)  # 시계 시작
	return flow


func test_diamond_revive_once_per_game() -> void:
	var flow: GameFlow = _flow_with_diamonds(50)
	flow.advance(1.5)
	assert_eq(flow.state, GameFlow.GameState.REVIVE, "enough diamonds → offer")
	assert_true(flow.accept_revive())
	assert_eq(ProgressStore.new(TEST_SAVE).diamonds, 30, "20 spent")
	assert_near(flow.session.remaining_time(), 10.0)
	for _i: int in 12:
		flow.advance(1.0)
	assert_eq(flow.state, GameFlow.GameState.RESULT, "only once per game")
	assert_eq(ProgressStore.new(TEST_SAVE).diamonds, 30)
	flow.retry(_rng(2))
	flow.request_move(Vector2i.ZERO)
	flow.advance(1.5)
	assert_eq(flow.state, GameFlow.GameState.REVIVE, "new game → can revive again")


func test_no_revive_without_enough_diamonds() -> void:
	var flow: GameFlow = _flow_with_diamonds(19)
	flow.advance(1.5)
	assert_eq(flow.state, GameFlow.GameState.RESULT)
	assert_eq(ProgressStore.new(TEST_SAVE).diamonds, 19)


func test_declined_revive_keeps_diamonds() -> void:
	var flow: GameFlow = _flow_with_diamonds(40)
	flow.advance(1.5)
	assert_true(flow.decline_revive())
	assert_eq(flow.state, GameFlow.GameState.RESULT)
	assert_eq(ProgressStore.new(TEST_SAVE).diamonds, 40)


# --- 기획서 ---------------------------------------------------------------------

func test_design_doc_matches_progression() -> void:
	var p: ProgressionConfig = _progression()
	var doc: String = FileAccess.get_file_as_string("res://docs/game_design.md")
	var tickets: PackedStringArray = PackedStringArray()
	var ticket_levels: Array = p.ticket_levels.keys()
	ticket_levels.sort()
	for level: int in ticket_levels:
		tickets.append("Lv%d %s" % [level, CharacterData.GRADE_NAMES[p.ticket_levels[level]]])
	var f: int = p.curve_from_level
	var rows: Array[String] = [
		"경험치 = 판마다 %s × 판 길이(분) + %s × 점수^%s" % [str(p.exp_per_minute).trim_suffix(".0"), str(p.exp_score_factor),
			str(p.exp_score_power).trim_suffix(".0")],
		"코인 = %s × 그 판 경험치 + 주운 금화" % str(p.coins_per_exp),
		"Lv%d 미만 `%d + %d × (Lv − 1)`, Lv%d부터 `%d + %d × (Lv − %d) + %s × (Lv − %d)²`" % [f, p.linear_base, p.linear_step,
			f, p.curve_base, p.curve_step, f, str(p.curve_square).trim_suffix(".0"), f],
		"레벨 보상: 선택권 레벨은 선택권, 나머지 레벨은 코인 = 그 레벨까지 필요했던 경험치 × %s" % str(p.level_coin_ratio),
		"레벨 마일스톤(%s)" % " · ".join(tickets),
		"부활: 광고 보기 또는 다이아 %d" % p.revive_diamonds,
	]
	for i: int in p.stages.size():
		var stage: BoardStage = p.stages[i]
		var lengths: PackedStringArray = PackedStringArray()
		for length: int in stage.recipe_lengths:
			lengths.append(str(length))
		var level: String = str(i + 1) if i < p.stages.size() - 1 else "%d+" % (i + 1)
		rows.append("| %s | %d | %d장 (%s칸) | %s → %s초 | %s초 |" % [level, stage.color_count, stage.recipe_lengths.size(), "·".join(lengths),
			Ability.format_number(stage.refill_total_start), Ability.format_number(stage.refill_total_end), Ability.format_number(stage.game_duration)])
	for row: String in rows:
		assert_true(doc.contains(row), "doc has '%s'" % row)


# --- 경험치 2배 (E44) -------------------------------------------------------------

func test_boost_charges_every_interval_up_to_max() -> void:
	var boost: ExpBoost = ExpBoost.new()
	assert_true(boost.settle(1000, 5, 100), "first look starts the clock")
	assert_eq([boost.count, boost.since], [0, 1000], "starts at 0")
	boost.settle(1099, 5, 100)
	assert_eq(boost.count, 0, "not yet")
	assert_eq(boost.seconds_to_next(1099, 5, 100), 1)
	boost.settle(1250, 5, 100)
	assert_eq([boost.count, boost.since], [2, 1200], "two charges, the rest of the time carries over")
	boost.settle(99999, 5, 100)
	assert_eq([boost.count, boost.seconds_to_next(99999, 5, 100)], [5, 0], "stops at the max")


func test_boost_spend_restarts_the_clock_only_when_full() -> void:
	var boost: ExpBoost = ExpBoost.new(5, 1000)
	boost.settle(5000, 5, 100)
	assert_true(boost.spend(5000, 5))
	assert_eq([boost.count, boost.since], [4, 5000], "full → counts from the moment it was used")
	boost.settle(5050, 5, 100)
	assert_true(boost.spend(5050, 5))
	assert_eq([boost.count, boost.since], [3, 5000], "not full → the running charge keeps its time")
	var empty: ExpBoost = ExpBoost.new(0, 1000)
	assert_false(empty.spend(1000, 5), "nothing to spend")
	var back: ExpBoost = ExpBoost.new(2, 9000)
	back.settle(100, 5, 100)
	assert_eq([back.count, back.since], [2, 100], "clock moved back: keep the charges, count again from now")


func test_boost_is_saved_and_gives_the_run_experience_again() -> void:
	var p: ProgressionConfig = _progression()
	var store: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_eq(store.boost_charges(p, 1000), 0, "new account starts with none")
	assert_false(store.spend_boost(p, 1000))
	var later: int = 1000 + p.boost_interval() * 2
	assert_eq(ProgressStore.new(TEST_SAVE).boost_charges(p, later), 2, "5 hours each, kept in the save")
	var again: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_true(again.spend_boost(p, later))
	assert_eq(ProgressStore.new(TEST_SAVE).boost_charges(p, later), 1)
	assert_eq([p.boost_max, p.boost_interval()], [5, 5 * 3600])
	var run: RunRewards.Result = RunRewards.compute(1000, 90.0, 60.0, 0, 1, 0, p)
	var bonus: RunRewards.Result = RunRewards.bonus_experience(run.exp_gained, run.level_after, run.exp_after, p)
	assert_eq([bonus.exp_gained, bonus.coins], [run.exp_gained, 0], "the same experience once more, no coins")
	var twice: RunRewards.Result = RunRewards.compute(1000, 90.0, 60.0, 0, 1, 0, p)
	var total_before: int = run.exp_gained * 2
	assert_eq(_total_exp(p, bonus.level_after, bonus.exp_after), total_before, "level and bar continue from where the run ended")
	assert_true(twice.exp_gained == run.exp_gained)


func _total_exp(p: ProgressionConfig, level: int, experience: int) -> int:
	var total: int = experience
	for lv: int in range(1, level):
		total += p.exp_to_next(lv)
	return total


func test_boost_clock_text() -> void:
	assert_eq([MainMenu.clock_text(5 * 3600), MainMenu.clock_text(3599), MainMenu.clock_text(67), MainMenu.clock_text(-3)],
		["5:00:00", "0:59:59", "0:01:07", "0:00:00"])

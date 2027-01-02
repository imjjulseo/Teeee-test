extends "res://tests/framework/test_case.gd"
## 첫 안내가 끝날 때까지 정해진 곳만 눌리는 규칙 (기획서 8.8장, E75): 언제까지인지(TutorialFlow), 막는 막(HoleBlocker), 가리키기(FlowGate), 창이 뜬 직후의 잠금(PressGuard).

const TEST_SAVE: String = "user://test_first_tour.cfg"


func before_each() -> void:
	SaveData.path_override = TEST_SAVE
	_remove()


func after_each() -> void:
	SaveData.path_override = ""
	_remove()


func _remove() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func test_the_tour_lasts_until_the_puzzle_screen() -> void:
	var store: TutorialStore = TutorialStore.new()
	assert_true(TutorialFlow.new(store, 0).is_touring(), "before the tutorial")
	store.complete_rule_tutorial()
	store.mark_seen(TutorialStore.SEEN_LEVEL_SCREEN)
	store.got_first_character(&"gardener")
	assert_true(TutorialFlow.new(store, 1).guides_to_menu(), "results lead home during the tour")
	store.mark_seen(TutorialStore.SEEN_CHARACTERS)
	store.started_with_character()
	store.mark_seen(TutorialStore.SEEN_ACHIEVEMENTS)
	assert_true(TutorialFlow.new(store, 2).is_touring(), "the puzzle screen is still ahead")
	store.mark_seen(TutorialStore.SEEN_PUZZLES)
	assert_false(TutorialFlow.new(store, 2).is_touring() or TutorialFlow.new(store, 2).guides_to_menu(), "then everything is free")


func test_only_the_next_button_and_settings_work_during_the_tour() -> void:
	var store: TutorialStore = TutorialStore.new()
	store.complete_rule_tutorial()
	store.mark_seen(TutorialStore.SEEN_LEVEL_SCREEN)
	store.got_first_character(&"gardener")
	var flow: TutorialFlow = TutorialFlow.new(store, 1)
	var open: Array[int] = []
	for entry: int in MenuUnlocks.Entry.values():
		if flow.allows(entry):
			open.append(entry)
	open.sort()
	var expected: Array[int] = [MenuUnlocks.Entry.CHARACTERS, MenuUnlocks.Entry.OPTIONS]
	expected.sort()
	assert_eq(open, expected)


func test_first_character_lesson_comes_back_when_left_midway() -> void:
	var store: TutorialStore = TutorialStore.new()
	store.complete_rule_tutorial()
	store.got_first_character(&"gardener")
	assert_eq([TutorialStore.new().flow, TutorialStore.new().want_character], [TutorialStore.Flow.FIRST_CHARACTER, &"gardener"], "still wanted after leaving")
	store.started_with_character()
	assert_eq([TutorialStore.new().flow, TutorialStore.new().want_character], [TutorialStore.Flow.DONE, &""], "done once it is over")


func test_blocker_lets_only_the_holes_through() -> void:
	var blocker: HoleBlocker = HoleBlocker.new()
	blocker.size = Vector2(1000.0, 1000.0)
	assert_true(blocker.blocks(Vector2(50.0, 50.0)), "blocks everything at first")
	blocker.holes = [Rect2(100.0, 100.0, 200.0, 80.0), Rect2(900.0, 0.0, 100.0, 100.0)]
	assert_eq([Vector2(150.0, 150.0), Vector2(950.0, 50.0), Vector2(150.0, 250.0)].map(func(at: Vector2) -> bool: return blocker.blocks(at)),
			[false, false, true], "the target and the settings button, nothing else")
	blocker.quiet = [Rect2(0.0, 300.0, 1000.0, 400.0)]
	assert_true(blocker.blocks(Vector2(500.0, 500.0)) and blocker.is_quiet(Vector2(500.0, 500.0)), "a lit area is blocked without a nudge")
	assert_false(blocker.is_quiet(Vector2(500.0, 900.0)), "anywhere else tells the hand to point again")
	blocker.free()


func test_gate_holds_one_target_and_lets_go() -> void:
	var gate: FlowGate = (load("res://scenes/flow_gate.tscn") as PackedScene).instantiate() as FlowGate
	gate.release()  # 아직 아무것도 막지 않았으면 그냥 지나간다
	assert_false(gate.is_holding())
	assert_true(gate.target() == null)
	gate.free()


func test_guard_swallows_presses_for_a_moment() -> void:
	var guard: PressGuard = PressGuard.new()
	guard.hold(0.5)
	assert_true(guard.visible, "covers the buttons")
	guard.lift()
	assert_false(guard.visible)
	guard.hold(0.0)
	assert_false(guard.visible, "nothing to wait for")
	guard.free()


func test_first_pull_gift_says_how_much() -> void:
	var tutorial: TutorialScript = load("res://resources/tutorial.tres") as TutorialScript
	var gacha: GachaConfig = (load("res://resources/progression.tres") as ProgressionConfig).gacha
	assert_eq(tutorial.gift_text % NumberText.with_commas(gacha.price), "500 코인을 드려요.\n상자를 열어 첫 캐릭터를 만나 보세요")

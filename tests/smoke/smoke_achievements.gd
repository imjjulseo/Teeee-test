extends "res://tests/smoke/smoke_base.gd"
## 5d 업적 (기획서 8.6 · 8.7장). 모드:
## - result : 9판 해 둔 저장으로 정원사 한 판 → 결과 보상 목록에 "업적 단골 I"(받기 대기)·"업적 밥솥 입문"(받기 대기)
##            → 메뉴(업적 버튼 빨간 점) → 업적 실제 클릭 → 공통 5 · 실력 4 · 히든 3장, 단골 I 실제 클릭 → ● 50 → 캐릭터 탭 → 밥솥 입문 실제 클릭 → ● 25 → 메인 (E70)
## - hidden : 달성한 히든 업적 줄 실제 클릭 → 획득 카드(내용·아래 줄을 가림) → 확인 → 목록, 캐릭터 해금 (E63)
## - sheet  : 캐릭터 탭 — 정원사(입문 달성 · 숙련 진행 · 극한 잠김), 히든 등급도 있음, 미보유 표시
## - trial  : 체험 판은 업적·통계가 남지 않는다

var _result_ready_coins: int = 0


func _setup() -> void:
	config.game_duration = 2.0
	var store: AchievementStore = AchievementStore.new()
	match mode:
		"result":
			store.add_stat("games", 9)
			store.save()
			ProgressStore.new().unlock(&"gardener")
			CharacterStore.new().select(&"gardener")
			change_scene_to_file("res://scenes/main.tscn")
		"sheet":
			ProgressStore.new().unlock(&"gardener")
			store.mark_done("gardener_1")
			store.record_progress("gardener_2", 6)
			store.save()
			change_scene_to_file("res://scenes/achievements.tscn")
		"hidden":
			store.mark_done("h_pachy")
			store.save()
			change_scene_to_file("res://scenes/achievements.tscn")
		"trial":
			TrialRequest.character_id = &"gardener"
			change_scene_to_file("res://scenes/main.tscn")
		_:
			fail("unknown mode " + mode)
			finish()


func _tick() -> void:
	match mode:
		"result":
			_tick_result()
		"sheet":
			_tick_character_tab()
		"hidden":
			_tick_hidden()
		"trial":
			_tick_trial()


func _tick_result() -> void:
	match step:
		0:
			if playing(0.5):
				session().metrics.record_max(GrowAllAbility.METRIC_GROWN_ONCE, 16)  # 정원사 입문 조건 (촉진 한 번에 씨앗 16개)
				flow().request_move(Vector2i.UP)
				next_step()
		1:
			if flow().state == S.RESULT and step_time > 0.4:
				var result: ResultPanel = node("ResultPanel")
				var names: PackedStringArray = PackedStringArray()
				for line: PackedStringArray in result.shown_rewards():
					names.append(line[0])
				expect(names.has("업적 밥솥 입문") and names.has("업적 단골 I"), "achievements in the reward list (%s)" % [names])
				_result_ready_coins = ProgressStore.new().coins
				next_step()
			elif step_time > 6.0:
				fail("game did not end")
				finish()
		2:
			if step_time > 1.5:  # 보유 코인이 차오른 뒤
				var result: ResultPanel = node("ResultPanel")
				expect((result.get_node("%CoinLabel") as Label).text == NumberText.with_commas(_result_ready_coins), "coins without achievement rewards until claimed (%s)" % (result.get_node("%CoinLabel") as Label).text)
				shot("result")
				click_control(result.get_node("%MainMenuButton"))
				controller = null
				next_step()
		3:
			if in_scene("MainMenu"):
				expect((node("%BottomNav") as BottomNav).shows_achievement_dot(), "red dot: rewards to claim")
				click_control(node("%BottomNav/%AchievementsButton"))
				next_step()
		4:
			if in_scene("Achievements", 0.4):
				var screen: AchievementsScreen = current_scene as AchievementsScreen
				expect(screen.common_rows().size() == 9 and screen.hidden_rows().size() == 3, "5 common + 4 skill + 3 hidden (E70)")
				expect((node("%CommonList") as Control).get_child_count() == 5 and (node("%SkillList") as Control).get_child_count() == 4, "common and skill sections")
				expect(screen.hidden_rows()[0].shown_name() == "공회전" and not screen.hidden_rows()[0].can_claim(), "hidden conditions are shown (E42)")
				var games: AchievementRow = screen.common_rows()[3]
				expect(games.shown_name() == "단골 I" and games.can_claim() and games.shown_reward() == "● 50", "waits for the claim (%s %s)" % [games.shown_name(), games.shown_reward()])
				shot("achievements")
				(node("%Scroll") as ScrollContainer).ensure_control_visible(games)
				next_step()
		5:
			if step_time > 0.2:
				click_control((current_scene as AchievementsScreen).common_rows()[3].claim_button())
				next_step()
		6:
			if step_time > 0.3:
				var games: AchievementRow = (current_scene as AchievementsScreen).common_rows()[3]
				expect(games.shown_name() == "단골 II" and games.shown_value() == "10 / 100" and not games.can_claim(), "next tier after the claim (%s %s)" % [games.shown_name(), games.shown_value()])
				expect(ProgressStore.new().coins == _result_ready_coins + 50, "common tier I pays 50")
				click_control(node("%CharacterTab"))
				next_step()
		7:
			if step_time > 0.3:
				var screen: AchievementsScreen = current_scene as AchievementsScreen
				var first: AchievementRow = screen.character_groups()[0].rows()[0]
				expect(screen.character_groups()[0].character.id == &"gardener" and first.can_claim(), "gardener 입문 waits for the claim")
				expect(first.shown_reward() == "● 25", "easy tier pays 25 coins (%s)" % first.shown_reward())
				_result_ready_coins = ProgressStore.new().coins
				click_control(first.claim_button())
				next_step()
		8:
			if step_time > 1.6:  # 코인이 지갑에 닿은 뒤
				var screen: AchievementsScreen = current_scene as AchievementsScreen
				expect(ProgressStore.new().coins == _result_ready_coins + 25, "paid on press")
				expect(not screen.character_groups()[0].rows()[0].can_claim(), "claimed")
				expect((node("%TopBar/%WalletLabel") as WalletView).text.contains(str(ProgressStore.new().coins)), "top bar updated")
				expect(not (node("%BottomNav") as BottomNav).shows_achievement_dot(), "nothing left to claim")
				click_control(node("%BottomNav/%AchievementsButton"))  # 지금 화면 버튼을 다시 누르면 메인
				next_step()
		9:
			if in_scene("MainMenu"):
				finish()

func _tick_character_tab() -> void:
	var screen: AchievementsScreen = current_scene as AchievementsScreen
	match step:
		0:
			if in_scene("Achievements", 0.5):
				expect(screen.tab == AchievementsScreen.Tab.COMMON and (node("%CommonTab") as Button).button_pressed, "opens on the common tab")
				expect((node("%Scroll") as Control).visible and not (node("%CharacterScroll") as Control).is_visible_in_tree(), "common page only")
				expect(screen.character_groups().is_empty(), "built on first open of the tab")
				click_control(node("%CharacterTab"))
				next_step()
		1:
			if step_time > 0.3:
				expect(screen.tab == AchievementsScreen.Tab.CHARACTER and (node("%CharacterTab") as Button).button_pressed, "real click switches the tab")
				expect((node("%CharacterScroll") as Control).is_visible_in_tree() and not (node("%Scroll") as Control).visible, "character page only")
				var groups: Array[CharacterChainGroup] = screen.character_groups()
				expect(groups.size() == 31, "31 characters with a chain, hidden ones too (E70) (%d)" % groups.size())
				var ids: Array[StringName] = []
				for group: CharacterChainGroup in groups:
					ids.append(group.character.id)
				expect(ids.has(&"zeus") and ids.has(&"ambi") and not ids.has(&"basic"), "every character but the basic one (%s)" % [ids])
				expect(groups[0].character.id == &"gardener", "grade order")
				var rows: Array[AchievementRow] = groups[0].rows()
				expect(rows.size() == 3, "three tiers")
				if rows.size() == 3:
					expect(rows[0].can_claim(), "입문 done")
					expect(rows[1].shown_value() == "6 / 15", "숙련 progress (%s)" % rows[1].shown_value())
					expect(rows[2].shown_value() == "" and rows[2].is_locked(), "극한 locked (dimmed, no text)")
					expect(rows[1].shown_reward() == "● 75" and not rows[1].can_claim(), "reward chip waits dimmed")
				expect(not groups[0].shows_unowned(), "owned character")
				expect(groups[1].shows_unowned(), "unowned characters are shown and marked")
				expect(rows[0].can_claim(), "입문 can be claimed")
				expect(screen.section_for(CharacterData.Grade.BASIC).is_preparing() and not screen.section_for(CharacterData.Grade.HIDDEN).is_preparing(), "only 일반 is empty (E70)")
				var unowned: Array[AchievementRow] = groups[1].rows()
				expect(unowned[0].is_locked() and not unowned[0].can_claim(), "unowned character: even 입문 is locked")
				expect(not screen.section_for(CharacterData.Grade.RARE).is_preparing(), "희귀 has characters")
				shot("character_tab")
				click_control(node("%Chips").get_child(3))  # 전설
				next_step()
		2:
			if step_time > 0.3:
				var section: Control = screen.section_for(CharacterData.Grade.LEGEND)
				expect(absf(section.get_global_rect().position.y - (node("%CharacterScroll") as Control).get_global_rect().position.y) < 2.0, "chip scrolls to the grade")
				expect((node("%Chips").get_child(3) as Button).button_pressed, "chip selected")
				click_control(node("%Chips").get_child(5))  # 히든
				next_step()
		3:
			if step_time > 0.3:
				expect((node("%CharacterScroll") as ScrollContainer).get_global_rect().has_point(screen.section_for(CharacterData.Grade.HIDDEN).get_global_rect().position + Vector2(40, 40)), "hidden section is in view")
				shot("character_hidden")
				click_control(node("%CommonTab"))
				next_step()
		4:
			if step_time > 0.2:
				expect((node("%Scroll") as Control).visible, "back to the common tab")
				finish()


func _tick_hidden() -> void:
	var screen: AchievementsScreen = current_scene as AchievementsScreen
	match step:
		0:
			if in_scene("Achievements", 0.5):
				expect((node("%BottomNav") as BottomNav).shows_achievement_dot(), "red dot for the hidden character")
				(node("%Scroll") as ScrollContainer).ensure_control_visible(_hidden_row(&"pachy"))
				next_step()
		1:
			if step_time > 0.2:
				expect(_hidden_row(&"pachy").can_claim(), "the reached hidden achievement can be claimed")
				expect(not ProgressStore.new().is_unlocked(&"pachy"), "locked until claimed")
				shot("hidden_row")
				click_control(_hidden_row(&"pachy").claim_button())
				next_step()
		2:
			if step_time > 1.6:  # 카드가 다 나타난 뒤
				expect(ProgressStore.new().is_unlocked(&"pachy"), "claiming unlocks the character")
				expect((node("%Reveal") as Control).is_visible_in_tree() and not (node("%BottomNav") as Control).visible, "the character card opens")
				shot("hidden_reveal")
				click_control(node("%Reveal").get_node("%OkButton"))
				next_step()
		3:
			if step_time > 0.4:
				expect(not (node("%Reveal") as Control).visible and (node("%Page") as Control).visible, "back to the list")
				expect(not _hidden_row(&"pachy").can_claim() and not (node("%BottomNav") as BottomNav).shows_achievement_dot(), "claimed")
				expect(screen.tab == AchievementsScreen.Tab.COMMON, "same tab")
				finish()


func _hidden_row(id: StringName) -> AchievementRow:
	var screen: AchievementsScreen = current_scene as AchievementsScreen
	for i: int in screen.achievements.hidden.size():
		if screen.achievements.hidden[i].character_id == id:
			return screen.hidden_rows()[i]
	return null


func _tick_trial() -> void:
	match step:
		0:
			if playing(0.5):
				expect(controller.is_trial() and controller.is_lesson(), "trial = the character tutorial")
				session().metrics.record_max(GrowAllAbility.METRIC_GROWN_ONCE, 16)
				auto_resume = false
				flow().pause()
				next_step()
		1:
			if step_time > 0.3:
				click_control(node("PauseOverlay/%MainMenuButton"))
				controller = null
				next_step()
		2:
			if in_scene("CharacterSelect", 0.3):
				var store: AchievementStore = AchievementStore.new()
				expect(store.stat("games") == 0 and not store.is_done("gardener_1"), "trial leaves no achievements or stats")
				finish()

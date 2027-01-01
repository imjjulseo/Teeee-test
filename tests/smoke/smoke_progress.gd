extends "res://tests/smoke/smoke_base.gd"
## 진행 기반 (5a, 기획서 8.2 · 8.4장). 모드:
## - stage   : Lv1 보드 단계(3색 · 족보 2장) → 0초 → 결과의 코인·경험치 바·레벨업·보드 업그레이드 → 실제 클릭 "다시 하기"
##             → 다음 판이 Lv2 단계(45초)
## - revive  : 다이아 30 → 0초에 부활 창 → 실제 클릭 "부활" → +10초·다이아 −20 → 다시 0초면 부활 없이 결과
## - ad      : 다이아 없이 0초 → 부활 창의 "광고 보고 부활" → 광고를 먼저 닫으면 창 그대로 → 끝까지 보면 부활, 다이아 그대로 (E66)
## - decline : 부활 창에서 실제 클릭 "끝내기" → 결과, 다이아 그대로
## - timeout : 부활 창에서 아무것도 안 누르면 게이지가 줄고 시간이 다 되면 결과, 다이아 그대로
## - boost   : 경험치 2배 충전 2개 → 결과의 버튼 실제 클릭 → 경험치를 한 번 더, 충전 1개, 버튼 꺼짐 → 메인에 채워진 칸 1개
## - claim   : 메뉴의 받기 표시 → 레벨 보상 화면에서 눌러서 받기
## - green   : Lv1(3색 단계)에서 시계공 체험 → 캐릭터 족보의 초록이 판에 있다 (E62)
## - debug   : 설정의 디버그(개발 빌드) 실제 클릭 → 재화 지급이 저장됨

var _score_before: int = 0


func _setup() -> void:
	match mode:
		"stage":
			keep_stages = true
			progression.stages[0].game_duration = 1.0  # Lv1 판을 빨리 끝낸다 (메모리에서만)
			var store: ProgressStore = ProgressStore.new()
			store.experience = 29  # 점수 500 → 경험치 500 + 125 → Lv2 (Lv2는 600 필요라 한 레벨만)
			store.save()
			change_scene_to_file("res://scenes/main.tscn")
		"revive", "decline", "timeout":
			config.game_duration = 1.0
			config.revive_decision_time = 1.0 if mode == "timeout" else 5.0
			ProgressStore.new().add_currency(0, 30)
			change_scene_to_file("res://scenes/main.tscn")
		"ad":
			config.game_duration = 1.0
			progression.store.test_ads = true
			progression.store.test_ad_seconds = 1.0
			change_scene_to_file("res://scenes/main.tscn")
		"boost":
			config.game_duration = 1.0
			var boosted: ProgressStore = ProgressStore.new()
			boosted.boost = ExpBoost.new(2, ExpBoost.now())
			boosted.save()
			change_scene_to_file("res://scenes/main.tscn")
		"claim":
			ProgressStore.new().set_level(10)
			change_scene_to_file("res://scenes/main_menu.tscn")
		"green":
			keep_stages = true
			TrialRequest.character_id = &"clock"
			change_scene_to_file("res://scenes/main.tscn")
		"debug":
			change_scene_to_file("res://scenes/options.tscn")


func _tick() -> void:
	match mode:
		"stage":
			_tick_stage()
		"revive":
			_tick_revive(true)
		"decline":
			_tick_revive(false)
		"timeout":
			_tick_timeout()
		"ad":
			_tick_ad()
		"boost":
			_tick_boost()
		"claim":
			_tick_claim()
		"green":
			_tick_green()
		"debug":
			_tick_debug()


func _result() -> ResultPanel:
	return node("ResultPanel") as ResultPanel


func _tick_green() -> void:
	if step == 0 and session() != null and step_time > 0.6:
		expect(ProgressStore.new().level == 1 and controller.is_lesson(), "Lv1 trial of the clock")
		expect(session().get_config().color_count == 4, "the board has every color of the character recipe")
		expect(session().board.color_counts(4)[3] > 0, "green blocks on the board")
		expect(session().recipes.slot_count() == 2, "the rest of the Lv1 stage stays")
		shot("green")
		finish()


func _tick_stage() -> void:
	match step:
		0:
			if playing():
				expect(session().get_config().color_count == 3, "Lv1: 3 colors")
				expect(session().recipes.slot_count() == 2 and not (node("Hud/%Recipe2") as Control).visible, "Lv1: two recipe cards")
				expect(session().board.color_counts(4)[3] == 0, "no 4th color on the board")
				shot("stage1")
				flow().request_move(Vector2i.UP)
				session().score = 4900  # 0.00149 × 4900^1.5 = 511 → Lv2 (5,000점 업적 아래, E46)
				session().stats.play_time = 61.0  # 기본 제한시간(여기선 1초) + 1초 이상 한 판만 경험치 (E47)
				next_step()
		1:
			if flow().state == S.RESULT and step_time > 0.3:
				var result: ResultPanel = _result()
				expect(result.visible, "result shown")
				expect((result.get_node("%CoinLabel") as Label).text.is_valid_int(), "held coins, no \"+N\" (%s)" % (result.get_node("%CoinLabel") as Label).text)
				var lines: Array[PackedStringArray] = result.shown_rewards()
				expect(lines.size() == 1 and lines[0][0] == "새 규칙", "no level rewards in the list (%s)" % [lines])
				expect(ProgressStore.new().level == 2, "level saved")
				expect(ProgressStore.new().diamonds == 0, "level rewards are not paid automatically")
				expect(result.find_child("WalletLabel", true, false) == null, "no held diamonds")
				next_step()
		2:
			if step_time > 1.5:  # 연출이 끝난 뒤
				var result: ResultPanel = _result()
				expect((result.get_node("%CoinLabel") as Label).text == NumberText.with_commas(ProgressStore.new().coins), "coins counted up to the held amount (%s)" % (result.get_node("%CoinLabel") as Label).text)
				expect((result.get_node("%LevelLabel") as Label).text == "Lv 2" and (result.get_node("%NextLabel") as Label).text == "다음 4칸 족보, 제한시간 60초", "level and next stage (%s)" % (result.get_node("%NextLabel") as Label).text)
				expect((result.get_node("%LevelUpLabel") as Control).visible, "level up shown")
				shot("result_levelup")
				click_control(result.get_node("%RetryButton"))
				next_step()
		3:
			if playing(0.2):
				expect(is_equal_approx(session().remaining_time(), 45.0), "retry uses the Lv2 stage (45 s, %.1f)" % session().remaining_time())
				expect(session().get_config().color_count == 4, "Lv2 opens green (E64)")
				finish()


func _tick_revive(accept: bool) -> void:
	var panel: RevivePanel = node("RevivePanel") as RevivePanel
	match step:
		0:
			if playing():
				flow().request_move(Vector2i.UP)
				next_step()
		1:
			if flow().state == S.REVIVE and flow().is_revive_ready():
				expect(panel.visible, "revive window")
				expect((panel.get_node("%ReviveWalletLabel") as Label).text == "보유 다이아 30", "shows diamonds")
				expect((panel.get_node("%ReviveButton") as Button).text == "◆ 20  부활 +10초", "cost and time")
				shot("revive")
				click_control(panel.get_node("%ReviveButton") if accept else panel.get_node("%EndButton"))
				next_step()
		2:
			if step_time > 0.3:
				if not accept:
					expect(flow().state == S.RESULT, "declined → result")
					expect(ProgressStore.new().diamonds == 30, "diamonds kept")
					finish()
					return
				expect(flow().state == S.PLAYING, "revived")
				expect(not panel.visible, "window closed")
				expect(ProgressStore.new().diamonds == 10, "20 diamonds spent")
				expect(session().remaining_time() > 9.0, "+10 s (%.1f)" % session().remaining_time())
				session().take_time(100.0, 0.0)  # 다시 0초로
				next_step()
		3:
			if step_time > 0.3:
				expect(flow().state == S.RESULT, "no second revive in the same game")
				expect(ProgressStore.new().diamonds == 10, "diamonds unchanged by the result")
				finish()


## 메뉴의 받기 표시 → 레벨 화면 → 지금 레벨 줄의 "받기" 실제 클릭 → 재화·선택권 지급, 버튼 사라짐.
func _tick_claim() -> void:
	match step:
		0:
			if in_scene("MainMenu", 0.4):
				expect((node("%TopBar/%ClaimMark") as Control).visible, "menu shows there is something to claim")
				click_control(node("%TopBar/%LevelButton"))
				next_step()
		1:
			if in_scene("LevelRewards", 0.5):
				var row: LevelRewardRow = (current_scene as LevelRewardsScreen).current_row()
				expect(row.level == 10 and row.is_claimable(), "reached level has a claim button")
				shot("claim")
				click_control(row.claim_button())
				next_step()
		2:
			if step_time > 0.3:
				var store: ProgressStore = ProgressStore.new()
				expect([store.coins, store.diamonds, store.ticket_count(CharacterData.Grade.HERO)] == [0, 0, 1], "Lv10 pays the hero ticket only (1128j) (%d, %d)" % [store.coins, store.diamonds])
				var row: LevelRewardRow = (current_scene as LevelRewardsScreen).current_row()
				expect(not row.is_claimable(), "the button is gone")
				finish()


func _tick_boost() -> void:
	match step:
		0:
			if playing():
				flow().request_move(Vector2i.UP)
				session().score = 400
				session().stats.play_time = 61.0  # 기본 제한시간 + 1초 이상 한 판만 경험치 (E47)
				next_step()
		1:
			if flow().state == S.RESULT and step_time > 1.5 and not (_result().get_node("%Guard") as Control).visible:
				var button: Button = _result().get_node("%BoostButton")
				expect(button.visible and not button.disabled and _result().boost_text() == "경험치 2배 2", "boost button ready (%s)" % _result().boost_text())
				expect((button as Control).get_global_rect().position.x > (_result().get_node("%CoinLabel") as Control).get_global_rect().end.x, "right of the held coins")
				_score_before = _total_exp(ProgressStore.new())  # 이 판 경험치 (새 저장)
				shot("boost_ready")
				click_control(button)
				next_step()
		2:
			if step_time > 1.5:
				var store: ProgressStore = ProgressStore.new()
				var gained: int = _score_before
				expect(gained > 0 and _total_exp(store) == gained * 2, "the run experience once more (%d, run %d)" % [_total_exp(store), gained])
				expect(store.boost.count == 1, "one charge used (%d)" % store.boost.count)
				var button: Button = _result().get_node("%BoostButton")
				expect(button.disabled and _result().boost_text() == "경험치 2배 적용", "once per game (%s)" % _result().boost_text())
				expect((_result().get_node("%LevelLabel") as Label).text.begins_with("Lv %d" % store.level), "level shown after the bonus")
				shot("boost_used")
				click_control(button)
				next_step()
		3:
			if step_time > 0.3:
				expect(ProgressStore.new().boost.count == 1, "pressing again does nothing")
				click_control(_result().get_node("%MainMenuButton"))
				controller = null
				next_step()
		4:
			if in_scene("MainMenu", 0.4):
				expect((current_scene as MainMenu).shown_boosts() == 1, "main shows one filled cell (%d)" % (current_scene as MainMenu).shown_boosts())
				expect((current_scene as MainMenu).boost_timer_text().begins_with("다음 충전 4:5"), "time to the next charge under the cells (%s)" % (current_scene as MainMenu).boost_timer_text())
				var cells: Rect2 = (node("%BoostCells") as Control).get_global_rect()
				var timer: Rect2 = (node("%BoostTimer") as Control).get_global_rect()
				expect(timer.position.x >= cells.end.x and absf(timer.get_center().y - cells.get_center().y) < 2.0, "right of the gauge, on the same line")
				shot("boost_menu")
				finish()


## 계정이 지금까지 모은 경험치 합.
func _total_exp(store: ProgressStore) -> int:
	var total: int = store.experience
	for lv: int in range(1, store.level):
		total += progression.exp_to_next(lv)
	return total


func _tick_timeout() -> void:
	var panel: RevivePanel = node("RevivePanel") as RevivePanel
	match step:
		0:
			if playing():
				flow().request_move(Vector2i.UP)
				next_step()
		1:
			if flow().state == S.REVIVE:
				next_step()
		2:
			if flow().is_revive_ready() and step_time > config.revive_ready_time + 0.2:
				expect(panel.visible and panel.gauge_ratio() < 1.0 and panel.gauge_ratio() > 0.0, "gauge runs down (%.2f)" % panel.gauge_ratio())
				shot("revive_gauge")
				next_step()
		3:
			if flow().state == S.RESULT and step_time > 0.1:
				expect(not panel.visible, "window closed on timeout")
				expect(ProgressStore.new().diamonds == 30, "diamonds kept")
				finish()
			elif step_time > 5.0:
				fail("revive did not time out")
				finish()


func _tick_ad() -> void:
	var panel: RevivePanel = node("RevivePanel") as RevivePanel
	var ad: RewardedAd = node("RewardedAd") as RewardedAd
	match step:
		0:
			if playing():
				flow().request_move(Vector2i.UP)
				next_step()
		1:
			if flow().state == S.REVIVE and flow().is_revive_ready():
				expect((panel.get_node("%ReviveButton") as Button).disabled, "no diamonds → only the ad")
				click_control(panel.get_node("%AdReviveButton"))
				next_step()
		2:
			if step_time > 0.3:
				expect(ad.is_showing() and (ad.get_node("%RewardButton") as Button).disabled, "the ad place opens, no reward yet")
				click_control(ad.get_node("%CloseButton"))
				next_step()
		3:
			if step_time > 0.2:
				expect(not ad.is_showing() and flow().state == S.REVIVE, "closing early gives nothing")
				click_control(panel.get_node("%AdReviveButton"))
				next_step()
		4:
			if step_time > 1.3:
				expect(flow().state == S.REVIVE and panel.gauge_ratio() > 0.5, "the decision time waits for the ad (%.2f)" % panel.gauge_ratio())
				shot("revive_ad")
				click_control(ad.get_node("%RewardButton"))
				next_step()
		5:
			if step_time > 0.3:
				expect(flow().state == S.PLAYING and not ad.is_showing() and not panel.visible, "revived by the ad")
				expect(session().remaining_time() > 9.0 and ProgressStore.new().diamonds == 0, "+10 s for free (%.1f)" % session().remaining_time())
				session().take_time(100.0, 0.0)
				next_step()
		6:
			if step_time > 0.3:
				expect(flow().state == S.RESULT, "one revive per game")
				finish()


func _tick_debug() -> void:
	match step:
		0:
			if in_scene("OptionsMenu"):
				var panel: DebugPanel = node("%DebugPanel") as DebugPanel
				expect(panel.visible, "debug panel in a dev build")
				(node("SafeArea/Content/Page/Scroll") as ScrollContainer).ensure_control_visible(panel.get_node("%GrantButton"))  # 스크롤 아래쪽
				next_step()
		1:
			if step_time > 0.3:
				click_control(node("%DebugPanel").get_node("%GrantButton"))
				next_step()
		2:
			if step_time > 0.3:
				var store: ProgressStore = ProgressStore.new()
				expect(store.coins == 1000 and store.diamonds == 100, "grant saved (%d, %d)" % [store.coins, store.diamonds])
				var panel: DebugPanel = node("%DebugPanel") as DebugPanel
				expect(panel.status_text().contains("● 1000"), "status updated (%s)" % panel.status_text())
				shot("debug_panel")
				finish()

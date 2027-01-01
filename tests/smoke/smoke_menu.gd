extends "res://tests/smoke/smoke_base.gd"
## 메뉴 화면 (기획서 8.1장, E38). 모드:
## - intro : 인트로 실제 클릭 → 메인(위 줄·아래 줄·BEST) → 레벨 버튼 실제 클릭 → 레벨 탑(아래가 Lv1, 지금 레벨이 보이게 스크롤,
##           선택권은 큰 칸, 다음 레벨 기둥이 경험치만큼) → 뒤로 → 메인
## - swipe : 아래 줄 블록을 실제 터치로 위로 밀면 게임 시작
## - tap   : 아래 줄 블록을 그냥 누르면 캐릭터 화면, 다시 누르면 메인, 상점 → 위 줄 레벨 → 뒤로 → 상점
## - sheet : 캐릭터 화면 → 장착 → 화살표로 넘김 → 미보유 캐릭터의 튜토리얼 / 체험 → 건너뛰면 캐릭터 화면, 장착은 그대로
## - show : 캐릭터 화면의 캐릭터를 실제로 누르면 둘레의 블록을 받아먹고 능력 움직임 · 요리를 이어서 보여 준다. 넘기면 멈춘 그림으로 (E72)
## - trial_quit : 체험 판 일시정지 → 메뉴 실제 클릭 → 캐릭터 화면, 플레이 기록 없음
const Grade = CharacterData.Grade
const LEVEL: int = 12

var _pos: Vector2 = Vector2.ZERO
## 시작 버튼이 올라가는 동안 옆으로 벗어난 가장 큰 거리 (E62).
var _sideways: float = 0.0
## 캐릭터가 보여 준 움직임 (CharacterActor.Pose).
var _seen: Dictionary = {}


func _setup() -> void:
	keep_stages = mode == "intro"  # 레벨 보상 문구를 본다 (체험 판은 단계 없이 아래 짧은 시간으로)
	config.game_duration = 2.0
	match mode:
		"intro":
			var progress: ProgressStore = ProgressStore.new()
			progress.set_level(LEVEL)
			progress.add_currency(340, 25)
			change_scene_to_file("res://scenes/intro.tscn")
		"swipe", "tap":
			change_scene_to_file("res://scenes/main_menu.tscn")
		"sheet":
			ProgressStore.new().add_ticket(Grade.RARE)
			ProgressStore.new().unlock(&"gardener")
			change_scene_to_file("res://scenes/character_select.tscn")
		"show":
			ProgressStore.new().unlock(&"bomber")
			CharacterStore.new().select(&"bomber")
			change_scene_to_file("res://scenes/character_select.tscn")
		"trial_quit":
			TrialRequest.character_id = &"clock"
			change_scene_to_file("res://scenes/main.tscn")
		_:
			fail("unknown mode " + mode)
			finish()


func _tick() -> void:
	match mode:
		"intro":
			_tick_intro()
		"swipe":
			_tick_swipe()
		"tap":
			_tick_tap()
		"sheet":
			_tick_sheet()
		"show":
			_tick_show()
		"trial_quit":
			_tick_trial_quit()


func _tick_show() -> void:
	if not in_scene("CharacterSelect", 0.0):
		return
	var carousel: CharacterCarousel = node("%Carousel") as CharacterCarousel
	var info: CharacterInfo = carousel.current_page()
	var show: CharacterShow = info.show_stage()
	var still: CanvasItem = info.get_node("%InfoBlock") as CanvasItem
	match step:
		0:
			if step_time > 0.5:
				expect(info.character.id == &"bomber" and not show.is_on_stage(), "the equipped character first")
				show.encore_chance = 1.0
				show.ability_share = 1.0
				click_control(info.get_node("%ShowButton"))
				next_step()
		1:
			if step_time > 0.25 and _seen.is_empty():
				expect(show.is_playing() and still.modulate.a == 0.0, "the moving character takes the place of the picture")
				shot("show_blocks")
				_seen["blocks"] = true
			if show.pose() != CharacterActor.Pose.IDLE:
				_seen[show.pose()] = true
			if not show.is_playing():
				expect(_seen.has(CharacterActor.Pose.MATCH) and _seen.has(CharacterActor.Pose.ABILITY), "eats the blocks, then its ability")
				expect(show.is_on_stage(), "stays on the stage")
				show.ability_share = 0.0
				click_control(info.get_node("%ShowButton"))
				next_step()
			elif step_time > 8.0:
				fail("the show does not end")
				finish()
		2:
			if show.dish_rows() > 0 and step_time > 1.0:
				shot("show_dishes")
				expect(show.encore() == CharacterShow.Encore.RECIPE, "a finished recipe")
				click_control(node("%RightButton"))
				next_step()
			elif step_time > 6.0:
				fail("no dishes")
				finish()
		3:
			if step_time > 0.8:
				expect(info.character.id != &"bomber" and not show.is_on_stage() and still.modulate.a == 1.0, "the next character is a picture again")
				finish()


func _tick_intro() -> void:
	match step:
		0:
			if in_scene("Intro", 0.5):
				shot("intro")
				click_control(node("TapArea"))
				next_step()
		1:
			if in_scene("MainMenu", 0.4):
				expect((node("%TopBar/%LevelLabel") as Label).text == "Lv %d" % LEVEL, "level button")
				expect((node("%TopBar/%WalletLabel") as WalletView).text == "340  25", "wallet (%s)" % (node("%TopBar/%WalletLabel") as WalletView).text)
				expect((node("%BestLabel") as Label).text == "0", "best score")
				expect(not (node("%BottomNav/%ShopButton") as Button).disabled and not (node("%BottomNav/%AchievementsButton") as Button).disabled, "shop and achievements open")
				expect((current_scene as MainMenu).shows_swipe_hint(), "swipe hint for new players")
				shot("menu")
				click_control(node("%TopBar/%LevelButton"))
				next_step()
		2:
			if in_scene("LevelRewards", 0.6):
				var screen: LevelRewardsScreen = current_scene as LevelRewardsScreen
				var rows: Array[LevelRewardRow] = screen.rows()
				expect(rows.size() == 40, "40 levels (%d)" % rows.size())
				expect(rows[0].level == 40 and rows[rows.size() - 1].level == 1, "Lv1 at the bottom")
				expect(rows[rows.size() - 1].rewards_text() == "시작 보드 / 3색, 족보 2칸", "Lv1 reward (%s)" % rows[rows.size() - 1].rewards_text())
				expect(rows[40 - 10].rewards_text().contains("영웅 선택권") and rows[40 - 10].has_ticket(), "Lv10 hero ticket")
				expect(not rows[40 - 9].has_ticket(), "normal level: coins")
				var current: LevelRewardRow = screen.current_row()
				expect(current != null and current.level == LEVEL, "current level row")
				var view: Rect2 = (node("%Scroll") as Control).get_global_rect()
				expect(view.grow(0.5).encloses(current.get_global_rect()), "scrolled to the current level")
				expect(rows[40 - LEVEL - 1].level == LEVEL + 1 and rows[40 - LEVEL - 1].stem_ratio() == 0.0, "no exp yet")
				expect(current.stem_ratio() == 1.0 and rows[0].stem_ratio() == 0.0, "stems full below, empty above")
				expect((node("%SummaryLabel") as Label).text == "레벨 %d" % LEVEL, "level (%s)" % (node("%SummaryLabel") as Label).text)
				shot("level_rewards")
				click_control(node("%BackButton"))
				next_step()
		3:
			if in_scene("MainMenu"):
				finish()


## 실제 터치로 블록을 위로 민다: 손을 떼기 전에는 시작하지 않고, 덜 밀고 놓으면 제자리, 끝까지 밀고 놓으면 시작 (E43).
func _tick_swipe() -> void:
	var gesture: Control = null if current_scene == null or current_scene.name != "MainMenu" else node("%BottomNav/%BlockGesture")
	match step:
		0:
			if in_scene("MainMenu", 0.5):
				_pos = gesture.get_global_rect().get_center()
				touch(_pos, true)
				next_step()
		1:
			if step_time > 0.03:
				_pos += Vector2.UP * 30.0
				drag(_pos)
				step_time = 0.0
				if _pos.y < gesture.get_global_rect().get_center().y - 60.0:  # 반쯤만
					touch(_pos, false)
					next_step()
		2:
			if step_time > 0.4:
				expect(current_scene.name == "MainMenu", "half a swipe does not start")
				expect(absf((node("%BottomNav") as BottomNav).block().get_global_rect().get_center().y - gesture.get_global_rect().get_center().y) < 1.0, "the block goes back")
				_pos = gesture.get_global_rect().get_center()
				touch(_pos, true)
				next_step()
		3:
			if step_time > 0.03:
				_pos += Vector2.UP * 60.0
				drag(_pos)
				step_time = 0.0
				if _pos.y < gesture.get_global_rect().get_center().y - 200.0:
					next_step()
		4:
			if step_time > 0.2 and _pos.y > (node("%StartSlot") as Control).get_global_rect().get_center().y - 300.0:
				_pos += Vector2.UP * 80.0  # 시작 칸보다 위까지 계속 끈다
				drag(_pos)
				step_time = 0.1
			elif step_time > 0.6:
				var block_y: float = (node("%BottomNav") as BottomNav).block().get_global_rect().get_center().y
				expect(absf(block_y - (node("%StartSlot") as Control).get_global_rect().get_center().y) < 2.0, "the block follows the finger up to the start slot and stops there (%.0f)" % block_y)
				shot("swipe_held")
				expect(current_scene.name == "MainMenu", "still holding → no start yet")
				touch(_pos, false)
				next_step()
		5:
			if current_scene != null and current_scene.name == "MainMenu":
				var block: Rect2 = (node("%BottomNav") as BottomNav).block().get_global_rect()
				_sideways = maxf(_sideways, absf(block.get_center().x - (node("%StartSlot") as Control).get_global_rect().get_center().x))
			if current_scene != null and current_scene.name == "Main":
				expect(_sideways < 1.0, "the start button flies straight up (%.1f px sideways)" % _sideways)
				finish()
			elif step_time > 2.0:
				fail("releasing did not start the game")
				finish()


func _tick_tap() -> void:
	match step:
		0:
			if in_scene("MainMenu", 0.5):
				click_control(node("%BottomNav/%CharactersButton"))
				next_step()
		1:
			if in_scene("CharacterSelect", 0.6):
				click_control(node("%BottomNav/%CharactersButton"))  # 지금 화면 버튼을 다시 → 메인
				next_step()
		2:
			if in_scene("MainMenu", 0.4):
				click_control(node("%BottomNav/%AchievementsButton"))
				next_step()
		3:
			if in_scene("Achievements", 0.4):
				click_control(node("%TopBar/%OptionsButton"))  # 톱니바퀴는 메뉴 화면마다
				next_step()
		4:
			if in_scene("OptionsMenu", 0.4):
				click_control(node("%CloseButton"))
				next_step()
		5:
			if in_scene("Achievements", 0.4):  # 연 화면으로 돌아온다
				click_control(node("%BottomNav/%ShopButton"))
				next_step()
		6:
			if in_scene("Shop", 0.4):
				expect((current_scene as ShopScreen).tab == ShopScreen.Tab.GACHA, "the shop opens on gacha")
				var nav: BottomNav = node("%BottomNav") as BottomNav
				expect(nav.is_popped(MenuUnlocks.Entry.SHOP) and not nav.is_popped(MenuUnlocks.Entry.PUZZLES), "this screen's button pops out")
				shot("nav_shop")
				click_control(node("%TopBar/%LevelButton"))
				next_step()
		7:
			if in_scene("LevelRewards", 0.4):
				click_control(node("%BackButton"))
				next_step()
		8:
			if in_scene("Shop", 0.3):
				click_control(node("%BottomNav/%BlockGesture"))  # 다른 화면의 가운데 버튼은 홈 (E63)
				next_step()
		9:
			if in_scene("MainMenu", 0.4):
				click_control(node("%BottomNav/%BlockGesture"))  # 메인에서는 눌러도 시작하지 않는다 (밀어야 시작)
				next_step()
		10:
			if step_time > 0.8:
				expect(current_scene.name == "MainMenu", "tapping the home button does not start the game")
				finish()


func _page() -> CharacterInfo:
	return (current_scene as CharacterSelect).carousel().current_page()


func _skip_button() -> Control:
	return (node("Tutorial") as TutorialDirector).spotlight.get_node("%SkipButton")


func _tick_sheet() -> void:
	var select: CharacterSelect = current_scene as CharacterSelect
	match step:
		0:
			if in_scene("CharacterSelect", 0.7):
				expect(select.shown_character().id == &"basic", "opens on the equipped character")
				select.show_character(&"gardener")
				next_step()
		1:
			if step_time > 0.2:
				expect(_page().shown_actions() == PackedStringArray(["장착하기", "튜토리얼 / 체험"]), "owned → equip (%s)" % [_page().shown_actions()])
				expect((_page().get_node("%CharacterBestLabel") as Label).text == "0", "character best")
				click_control(_page().get_node("%EquipButton"))
				next_step()
		2:
			if step_time > 0.3:
				expect(CharacterStore.new().selected_id == &"gardener", "equipped")
				expect(_page().shown_actions() == PackedStringArray(["장착 중", "튜토리얼 / 체험"]) and (_page().get_node("%EquipButton") as Button).disabled, "equipped button")
				expect(_page().get_node("%EquipButton").theme_type_variation == &"DoneButton", "green equipped button")
				shot("sheet_equipped")
				click_control(node("%RightButton"))
				next_step()
		3:
			if step_time > 0.5:
				expect(select.shown_character().id != &"gardener", "arrow turns the page")
				select.show_character(&"clock")
				next_step()
		4:
			if step_time > 0.2:
				expect(_page().character.id == &"clock", "clock page")
				expect(_page().shown_actions() == PackedStringArray(["미보유", "튜토리얼 / 체험"]) and (_page().get_node("%EquipButton") as Button).disabled, "unowned: no equip, no unlock (%s)" % [_page().shown_actions()])
				expect(ProgressStore.new().ticket_count(Grade.RARE) == 1, "ticket stays for the shop")
				click_control(_page().get_node("%LessonButton"))
				next_step()
		5:
			if playing(0.5):
				expect(controller.is_trial() and controller.is_lesson() and session().character.id == &"clock", "trial = the character tutorial")
				click_control(_skip_button())
				controller = null
				next_step()
		6:
			if in_scene("CharacterSelect", 0.4):
				expect(CharacterStore.new().selected_id == &"gardener", "trial does not change the equipped character")
				var progress: ProgressStore = ProgressStore.new()
				expect(progress.coins == 0 and progress.experience == 0 and not progress.is_unlocked(&"clock"), "no rewards, no unlock")
				expect(BestScoreStore.new().best == 0 and smoke_log_rows().is_empty(), "no best score or playtest row")
				finish()

func _tick_trial_quit() -> void:
	match step:
		0:
			if playing(0.5):
				expect(controller.is_trial(), "trial game")
				auto_resume = false
				flow().request_move(Vector2i.UP)
				flow().pause()
				next_step()
		1:
			if step_time > 0.3:
				click_control(node("PauseOverlay/%MainMenuButton"))
				controller = null
				next_step()
		2:
			if in_scene("CharacterSelect", 0.3):
				expect(smoke_log_rows().is_empty(), "abandoned trial not logged")
				finish()

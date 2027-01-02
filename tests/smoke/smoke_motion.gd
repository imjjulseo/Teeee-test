extends "res://tests/smoke/smoke_base.gd"
## 화면 전환 · 누르는 손맛 · 코인 날아가기 · 창 여닫기 (E75). 움직이는 동안을 찍고, 끝난 뒤 제자리인지 본다. 모드:
## - start  : 홈 → 게임: 블록이 화면을 덮었다 걷히고, 판 깔기는 걷힐 때 시작한다 → 일시정지에서 홈으로도 같다
## - menus  : 상점 → 캐릭터 → 업적: 내용이 옮겨 간 쪽에서 들어와 제자리에 선다, 버튼은 누르는 동안 눌려 있고 놓으면 돌아온다
## - coins  : 레벨 보상 받기: 코인이 지갑으로 날아가고 숫자가 차오른다
## - revive : 0초 → 부활 창: 처음에는 눌러도 아무 일도 없고, 한 박자 뒤에 눌린다
## - reduce : 효과 줄이기면 위의 움직임이 모두 없다

var _shots: Dictionary[String, bool] = {}
var _coins_before: int = 0
var _menus: Array[String] = ["%ShopButton", "%CharactersButton", "%AchievementsButton"]
var _names: Array[String] = ["Shop", "CharacterSelect", "Achievements"]


func _setup() -> void:
	match mode:
		"reduce":
			var options: OptionsStore = OptionsStore.new()
			options.set_reduce_motion(true)
		"coins":
			var progress: ProgressStore = ProgressStore.new()
			progress.apply_rewards(RunRewards.compute(4000, 70.0, 60.0, 0, 1, 0, progression))
			change_scene_to_file("res://scenes/level_rewards.tscn")
			return
		"revive":
			config.game_duration = 1.0
			ProgressStore.new().add_currency(0, 50)
			change_scene_to_file("res://scenes/main.tscn")
			return
	change_scene_to_file("res://scenes/main_menu.tscn")


func _tick() -> void:
	match mode:
		"start":
			_tick_start()
		"menus":
			_tick_menus()
		"coins":
			_tick_coins()
		"revive":
			_tick_revive()
		"reduce":
			_tick_reduce()


func _tick_start() -> void:
	match step:
		0:
			if in_scene("MainMenu", 0.8):
				(node("%BottomNav") as BottomNav).start_swiped.emit()
				next_step()
		1:
			if not changing_scene() and current_scene.name == "Main" and step_time > 1.2:
				expect(_shots.size() >= 3, "the blocks covered the screen on the way (%d)" % _shots.size())
				expect(root.global_canvas_transform == Transform2D.IDENTITY, "nothing left behind")
				_shot_once("start_done")
				auto_resume = false
				flow().pause()
				next_step()
			elif changing_scene():
				_film("start")
		2:
			if step_time > 0.7:
				click_control(node("PauseOverlay/%MainMenuButton"))
				controller = null
				next_step()
		3:
			if in_scene("MainMenu", 1.2):
				expect(_shots.keys().filter(func(k: String) -> bool: return k.begins_with("leave")).size() >= 3, "and on the way back")
				finish()
			elif changing_scene():
				_film("leave")


## 전환하는 동안 몇 장.
func _film(prefix: String) -> void:
	for at: float in [0.1, 0.25, 0.4, 0.55, 0.7]:
		if step_time >= at:
			_shot_once("%s_%d" % [prefix, roundi(at * 100.0)])


func _tick_menus() -> void:
	if step >= _menus.size():
		finish()
		return
	if current_scene.name != _names[step]:
		if step_time > 0.5 and not changing_scene():
			var button: BaseButton = node("%BottomNav/" + _menus[step]) as BaseButton
			if not button.button_pressed and not _shots.has("press_%d" % step):
				press_control(button)
				_shots["press_%d" % step] = true
				step_time = 0.55
			elif step_time > 0.75:
				expect(button.offset_transform_scale.x < 0.99, "pressed in (%.2f)" % button.offset_transform_scale.x)
				release_mouse()
				step_time = -0.5
		return
	if step_time < 0.0:
		step_time = 0.0
	_shot_once("menu_%s_a" % _names[step])
	if step_time > 0.15:
		_shot_once("menu_%s_b" % _names[step])
	if step_time > 1.2:
		var box: Control = node("SafeArea/Content/Layout/Page/Box") as Control
		for child: Node in box.get_children():
			if child is Control and (child as Control).offset_transform_enabled:
				fail("%s is still on its way" % child.name)
		next_step()


func _tick_coins() -> void:
	var screen: LevelRewardsScreen = current_scene as LevelRewardsScreen
	match step:
		0:
			if in_scene("LevelRewards", 1.0):
				_coins_before = ProgressStore.new().coins
				for row: LevelRewardRow in screen.rows():
					if row.is_claimable():
						click_control(row.claim_button())
						next_step()
						return
				fail("nothing to claim")
				finish()
		1:
			for at: float in [0.15, 0.35, 0.6]:
				if step_time >= at:
					_shot_once("coins_%d" % roundi(at * 100.0))
			if step_time > 0.2 and not _shots.has("count"):
				_shots["count"] = true
				expect((node("%TopBar/%WalletLabel/%CoinAmount") as Label).text == str(_coins_before), "the number waits for the coins")
			if step_time > 1.6:
				var coins: int = ProgressStore.new().coins
				expect(coins > _coins_before and (node("%TopBar/%WalletLabel/%CoinAmount") as Label).text == str(coins), "then it shows what is saved (%d)" % coins)
				finish()


func _tick_revive() -> void:
	match step:
		0:
			if playing(0.4):
				flow().request_move(Vector2i.UP)
				next_step()
		1:
			if flow().state == S.REVIVE:
				next_step()
		2:
			for at: float in [0.1, 0.3, 0.55, 0.8]:
				if step_time >= at:
					_shot_once("revive_%d" % roundi(at * 100.0))
			if step_time > 0.8 and not _shots.has("early"):
				_shots["early"] = true
				click_control(node("RevivePanel/%EndButton"))
			if step_time > 1.0 and step_time < config.revive_ready_time:
				expect(flow().state == S.REVIVE, "a press in the first moment does nothing (E75)") if not _shots.has("held") else null
				_shots["held"] = true
			if step_time > config.revive_ready_time + 0.3:
				_shot_once("revive_ready")
				click_control(node("RevivePanel/%ReviveButton"))
				next_step()
		3:
			if step_time > 0.05:
				_shot_once("revive_leaving")
			if step_time > 0.4:
				expect(flow().state == S.PLAYING and ProgressStore.new().diamonds == 30, "then the chosen button works")
				finish()


func _tick_reduce() -> void:
	match step:
		0:
			if in_scene("MainMenu", 0.3):
				expect(not (node("SafeArea/Content/Layout/Page/Column/BoostStrip") as Control).offset_transform_enabled, "nothing slides in")
				var button: BaseButton = node("%BottomNav/%ShopButton") as BaseButton
				click_control(button)
				expect(not button.offset_transform_enabled, "buttons stay still")
				next_step()
		1:
			expect(not changing_scene(), "no transition") if step_time < 0.02 else null
			if in_scene("Shop", 0.2):
				finish()


func _shot_once(shot_name: String) -> void:
	if not _shots.has(shot_name):
		_shots[shot_name] = true
		shot(shot_name)

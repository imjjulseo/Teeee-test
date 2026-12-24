extends "res://tests/smoke/smoke_base.gd"
## 화면 비율·안전 영역별 배치. 창 크기는 --resolution으로 준다. 모드: plain | notch (가상 노치 위 90 / 아래 40)
## 조작은 가상 방향키(가장 빡빡한 배치)로 확인한다. wide = 태블릿 + 스와이프의 넓은 배치 (판이 커지고 캐릭터 줄·안내 칸이 판 아래, E60).
## 예: godot --path . --resolution 360x780 -s tests/smoke/smoke_layout.gd -- notch

const NOTCH: Vector4 = Vector4(0, 135, 0, 60)


func _setup() -> void:
	if mode == "notch":
		SafeArea.debug_insets = NOTCH
	if mode == "wide":
		ProgressStore.new().unlock(&"joker")  # 족보 다섯 칸 + 와일드 칸: 줄이 가장 길다
		CharacterStore.new().select(&"joker")
	OptionsStore.new().set_control_mode(OptionsStore.ControlMode.SWIPE if mode == "wide" else OptionsStore.ControlMode.DPAD)
	change_scene_to_file("res://scenes/main.tscn")


func _tick() -> void:
	match step:
		0:
			if mode == "wide":
				_tick_wide()
			elif in_scene("Main", 0.8):
				_check_game()
				var vp: Vector2 = root.get_visible_rect().size
				shot("%dx%d_%s" % [vp.x, vp.y, mode])
				controller = null
				change_scene_to_file("res://scenes/character_select.tscn")
				next_step()
		1:
			if in_scene("CharacterSelect", 0.4):
				_inside_safe("SafeArea/Content/Layout/TopBar", "character top bar")
				_inside_safe("%Carousel", "character page")
				_inside_safe("SafeArea/Content/Layout/BottomNav", "character bottom nav")
				var page: CharacterInfo = (current_scene as CharacterSelect).carousel().current_page()
				expect(page.get_global_rect().end.y <= (node("SafeArea/Content/Layout/BottomNav") as Control).get_global_rect().position.y + 0.5, "page above the nav")
				change_scene_to_file("res://scenes/options.tscn")
				next_step()
		2:
			if in_scene("OptionsMenu", 0.4):
				_inside_safe("%Window", "options window")
				_inside_safe("%CloseButton", "options close button")
				change_scene_to_file("res://scenes/main_menu.tscn")
				next_step()
		3:
			if in_scene("MainMenu", 0.4):
				_inside_safe("SafeArea/Content/Layout/TopBar", "menu level and wallet")
				_inside_safe("SafeArea/Content/Layout/BottomNav", "menu bottom buttons")
				var center: Rect2 = (node("SafeArea/Content/Layout/Page/Column/Center") as Control).get_global_rect()
				expect(center.position.y >= (node("SafeArea/Content/Layout/TopBar") as Control).get_global_rect().end.y, "menu center below the top bar")
				expect(center.end.y <= (node("SafeArea/Content/Layout/BottomNav") as Control).get_global_rect().position.y + 0.5, "menu center above the bottom bar")
				expect((node("SafeArea/Content/Layout/Page/Column/Center") as Control).get_combined_minimum_size().y <= center.size.y + 0.5, "menu content fits")
				change_scene_to_file("res://scenes/level_rewards.tscn")
				next_step()
		4:
			if in_scene("LevelRewards", 0.4):
				_inside_safe("%BackButton", "level close")
				_inside_safe("%ExpBar", "level bar")
				change_scene_to_file("res://scenes/puzzle_menu.tscn")
				next_step()
		5:
			if in_scene("PuzzleMenu", 0.4):
				var card: PuzzleBoardCard = (current_scene as PuzzleMenuScreen).cards()[0]
				expect(card.get_combined_minimum_size().y <= card.size.y + 0.5, "puzzle card fits its window")
				_inside_safe("%Window", "puzzle card")
				expect((node("%Window") as Control).get_global_rect().end.y <= (node("%BottomNav") as Control).get_global_rect().position.y + 0.5, "puzzle card above the nav")
				change_scene_to_file("res://scenes/puzzle_play.tscn")
				next_step()
		6:
			if in_scene("PuzzlePlay", 0.4):
				_check_puzzle()
				finish()


## 퍼즐 화면: 판이 위 칸과 아래 칸 사이에 있다.
func _check_puzzle() -> void:
	var board: BoardView = node("BoardView")
	var half: float = (board.board_extent() / 2.0 + board.theme_data.board_frame_padding) * board.scale.x
	var top: Rect2 = (node("UI/SafeArea/Content/Top/TopBox") as Control).get_global_rect()
	var tip: Rect2 = (node("UI/SafeArea/Content/Bottom/BottomBox/Tip") as Control).get_global_rect()
	expect(board.scale.x > 0.5 and board.global_position.y - half >= top.end.y - 0.5, "puzzle board below the info (%.0f, %.0f)" % [board.global_position.y - half, top.end.y])
	expect(board.global_position.y + half <= tip.position.y + 0.5, "puzzle board above the tip (%.0f, %.0f)" % [board.global_position.y + half, tip.position.y])
	_inside_safe("UI/SafeArea/Content/Bottom/BottomBox/ExitButton", "puzzle exit")


func _tick_wide() -> void:
	if not in_scene("Main", 0.8):
		return
	if session().ability.status_pips().x == 0:
		_check_wide("waiting")
		flow().request_move(Vector2i.LEFT)
		session().trigger_ability()
		return
	if step_time > 1.4:
		_check_wide("pips and message")
		expect((node("Hud") as Hud).message_text() != "", "message in the hint panel")
		expect(not (node("Hud/%ModeLabel") as Control).visible, "one text at a time in the short panel")
		shot("wide")
		finish()


func _check_wide(what: String) -> void:
	var board: BoardView = node("BoardView")
	var half: float = (board.board_extent() / 2.0 + board.theme_data.board_frame_padding) * board.scale.x
	var board_rect: Rect2 = Rect2(board.global_position - Vector2.ONE * half, Vector2.ONE * half * 2.0)
	var plate: Rect2 = (node("Hud/%InfoPlate") as Control).get_global_rect()
	var row: Rect2 = (node("Hud/%CharacterRow") as Control).get_global_rect()
	var hint: Rect2 = (node("Hud/%HintPanel") as Control).get_global_rect()
	expect(board.scale.x > 1.2, "%s: the board grows on a tablet (%.2f)" % [what, board.scale.x])
	expect(plate.end.y <= board_rect.position.y, "%s: plate above the board" % what)
	expect(row.position.y >= board_rect.end.y and hint.position.y >= board_rect.end.y, "%s: row and hint below the board" % what)
	expect(row.end.x <= hint.position.x, "%s: row and hint side by side (%s, %s)" % [what, row, hint])
	for path: String in ["Hud/%InfoPlate", "Hud/%CharacterRow", "Hud/%HintPanel", "Hud/SafeArea/Content/MessageLabel"]:
		_inside_safe(path, "%s: %s" % [what, path])


func _safe_rect() -> Rect2:
	var vp: Rect2 = root.get_visible_rect()
	var i: Vector4 = SafeArea.debug_insets
	return Rect2(vp.position + Vector2(i.x, i.y), vp.size - Vector2(i.x + i.z, i.y + i.w))


func _inside_safe(path: String, what: String) -> void:
	var r: Rect2 = (node(path) as Control).get_global_rect()
	expect(_safe_rect().grow(0.5).encloses(r), "%s inside safe area" % what)


func _check_game() -> void:
	var vp: Vector2 = root.get_visible_rect().size
	var board: BoardView = node("BoardView")
	var half: float = board.board_extent() * board.scale.x / 2.0
	var board_rect: Rect2 = Rect2(board.global_position - Vector2.ONE * half, Vector2.ONE * half * 2.0)
	var recipes: Rect2 = (node("Hud/%Recipes") as Control).get_global_rect()
	var pad: Rect2 = (node("VirtualDpad/SafeArea/Content/Pad") as Control).get_global_rect()
	var area: Rect2 = (node("LayoutLayer/GameLayout/SafeArea/Column/BoardArea") as Control).get_global_rect()
	print("  viewport %s board %s scale %.2f" % [vp, board_rect, board.scale.x])
	expect(board.scale.x > 0.5, "board visible (scale %.2f)" % board.scale.x)
	expect(absf(board.global_position.x - vp.x / 2.0) < 1.0, "board centered")
	expect(area.grow(0.5).encloses(board_rect), "board inside BoardArea")
	expect(board_rect.position.y >= recipes.end.y, "board below recipes")
	expect(board_rect.end.y <= pad.position.y, "board above d-pad")
	expect(absf(pad.get_center().x - vp.x / 2.0) < 1.0, "d-pad centered")
	_inside_safe("Hud/%PauseButton", "pause button")
	_inside_safe("Hud/%Records", "score/coins/time")
	_inside_safe("Hud/SafeArea/Content/MessageLabel", "message line")
	var message: Rect2 = (node("Hud/SafeArea/Content/MessageLabel") as Control).get_global_rect()
	expect(message.position.y >= pad.end.y, "message line below the d-pad")
	_inside_safe("Hud/%Recipes", "recipes")
	_inside_safe("VirtualDpad/SafeArea/Content/Pad", "d-pad")

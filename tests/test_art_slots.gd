extends "res://tests/framework/test_case.gd"
## 디자인 이미지 자리 (한 장 이미지): 비어 있으면 지금 그림, 있으면 이미지. 블록 이미지는 문양 포함이라 능력이 색을 바꾸는 동안은 그림으로.

const DUMMY: String = "res://icon.svg"


func _texture() -> Texture2D:
	return load(DUMMY) as Texture2D


func _theme_with_art() -> BoardTheme:
	var theme: BoardTheme = (load("res://resources/board_theme.tres") as BoardTheme).duplicate() as BoardTheme
	var art: Texture2D = _texture()
	theme.block_textures = [art, art, art, art] as Array[Texture2D]
	theme.seed_texture = art
	theme.coin_texture = art
	theme.player_texture = art
	theme.mark_textures = {BoardMark.Kind.FLAG: art} as Dictionary[int, Texture2D]
	theme.chest_closed_texture = art
	return theme


func _cell() -> CellView:
	var cell: CellView = (load("res://scenes/cell_view.tscn") as PackedScene).instantiate() as CellView
	cell.notification(Node.NOTIFICATION_READY)
	return cell


func test_shipped_play_screen_art() -> void:
	var theme: BoardTheme = load("res://resources/board_theme.tres") as BoardTheme
	assert_eq([theme.block_textures.size(), theme.recipe_textures.size(), theme.recipe_card_colors.size()], [4, 4, 4], "block and recipe images one per color, card colors for 2~5 steps")
	assert_true(not theme.block_textures.has(null) and not theme.recipe_textures.has(null), "every color has its image")
	assert_true(theme.player_texture != null and theme.coin_texture != null and theme.recipe_card_texture != null)
	assert_true((load("res://resources/ui_assets.tres") as UiAssets).coin_icon != null, "coin icon")


## 족보 칸은 전용 이미지, 없으면 블록 이미지. 능력이 색을 바꾸는 동안은 블록처럼 그림으로.
## 카드 색은 족보 길이마다 정해져 있다 (E60: 2칸 노랑 · 3칸 빨강 · 4칸 초록 · 5칸 파랑). 흑백이면 회색.
func test_recipe_art_and_card_color() -> void:
	var theme: BoardTheme = (load("res://resources/board_theme.tres") as BoardTheme).duplicate() as BoardTheme
	assert_eq(theme.recipe_art(1), theme.recipe_textures[1])
	for length: int in [2, 3, 4, 5]:
		assert_eq(theme.recipe_card_color(length), theme.recipe_card_colors[length - 2], "%d steps" % length)
	assert_eq(theme.recipe_card_color(9), theme.recipe_card_colors[3], "longer recipes keep the last color")
	var merged: DisplayStyle = DisplayStyle.new()
	merged.color_alias = {1: 0} as Dictionary[int, int]
	assert_true(theme.recipe_art(1, merged) == null, "drawn while colors change")
	assert_eq(theme.recipe_card_color(3, merged), theme.recipe_card_colors[1], "merging block colors leaves the card color")
	var gray_style: DisplayStyle = DisplayStyle.new()
	gray_style.monochrome = true
	var gray: Color = theme.recipe_card_color(3, gray_style)
	assert_true(is_equal_approx(gray.r, gray.g) and is_equal_approx(gray.g, gray.b), "gray while monochrome")
	theme.recipe_textures = [] as Array[Texture2D]
	assert_eq(theme.recipe_art(1), theme.block_textures[1], "falls back to the block image")
	theme.recipe_card_colors = PackedColorArray()
	assert_eq(theme.recipe_card_color(3), theme.recipe_card_bg)


## 화면 높이에 따라 HUD 배치가 바뀌어도 판이 디자인 크기(틀 포함 1008)로 들어간다. 넓은 화면(태블릿, 스와이프)에서는 더 커진다.
func test_hud_layout_leaves_room_for_the_board() -> void:
	var hud: Hud = (load("res://scenes/hud.tscn") as PackedScene).instantiate() as Hud
	var layout: HudLayout = hud.get_node("%Content") as HudLayout
	var space: Dictionary[String, float] = {}
	layout.space_changed.connect(func(height: float) -> void: space["top"] = height)
	layout.bottom_space_changed.connect(func(height: float) -> void: space["bottom"] = height)
	layout.size = Vector2(1080, 1920)
	layout.notification(Node.NOTIFICATION_READY)
	# [화면 크기, 조작, 배치, 들어가야 하는 판 크기]
	var swipe: OptionsStore.ControlMode = OptionsStore.ControlMode.SWIPE
	for case: Array in [
		[Vector2(1080, 1920), swipe, HudLayout.Shape.COMPACT, 1008.0],
		[Vector2(1080, 2145), swipe, HudLayout.Shape.NORMAL, 1008.0],
		[Vector2(1080, 2340), swipe, HudLayout.Shape.NORMAL, 1008.0],
		[Vector2(1440, 1920), OptionsStore.ControlMode.DPAD, HudLayout.Shape.COMPACT, 1008.0],
		[Vector2(1440, 1920), swipe, HudLayout.Shape.WIDE, 1300.0],
		[Vector2(1260, 1920), swipe, HudLayout.Shape.WIDE, 1188.0],
	]:
		layout.size = case[0]
		layout.set_control_mode(case[1])
		assert_eq(layout.shape(), case[2], "shape at %s" % case[0])
		assert_eq((layout.get_node("%TitleLabel") as Control).visible, case[2] == HudLayout.Shape.NORMAL, "title only on tall screens")
		var room: float = case[0].y - space["top"] - space["bottom"]
		assert_true(room >= case[3], "board fits at %s (%d)" % [case[0], room])
	hud.free()


## 튜토리얼 설명 칸이 화면 아래를 덮는 동안 안내 칸이 밑으로 비치지 않는다.
func test_hint_hides_under_the_tutorial_caption() -> void:
	var hud: Hud = (load("res://scenes/hud.tscn") as PackedScene).instantiate() as Hud
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	var layout: HudLayout = hud.get_node("SafeArea/Content") as HudLayout
	layout.size = Vector2(1080, 2340)
	layout.notification(Node.NOTIFICATION_READY)
	var hint: Control = layout.get_node("%HintPanel") as Control
	var caption: Control = layout.get_node("%StartCaption") as Control
	assert_true(hint.visible and caption.visible, "shown before the first move")
	layout.set_covered(true)
	assert_false(hint.visible or caption.visible, "hidden under the caption")
	layout.set_covered(false)
	assert_true(hint.visible and caption.visible, "back after the caption closes")
	hud.free()


## 큰 점수도 칸 안에 들어가게 글자가 줄고, 짧아지면 원래 크기로 돌아온다.
func test_fit_label_shrinks_long_numbers() -> void:
	var label: FitLabel = FitLabel.new()
	label.full_size = 78
	label.size = Vector2(230, 90)
	label.show_text("825")
	assert_eq(label.get_theme_font_size("font_size"), 78)
	label.show_text("12845000")
	assert_true(label.get_theme_font_size("font_size") < 78, "shrunk")
	label.show_text("0")
	assert_eq(label.get_theme_font_size("font_size"), 78)
	label.free()


func test_block_art_falls_back_while_colors_change() -> void:
	var theme: BoardTheme = _theme_with_art()
	assert_true(theme.block_art(2) != null)
	assert_true(theme.block_art(7) == null, "unknown color")
	var reveal: DisplayStyle = DisplayStyle.new()
	reveal.reveal_seeds = true
	assert_true(theme.block_art(2, reveal) != null, "seer keeps block art")
	var merged: DisplayStyle = DisplayStyle.new()
	merged.color_alias = {1: 0} as Dictionary[int, int]
	assert_true(theme.block_art(2, merged) == null, "colorblind / vampire: every block drawn (art has the color baked in)")
	var mono: DisplayStyle = DisplayStyle.new()
	mono.monochrome = true
	assert_true(theme.block_art(0, mono) == null, "retro: drawn in gray")
	assert_true(theme.mark_art(BoardMark.Kind.FLAG) != null and theme.mark_art(BoardMark.Kind.ZONE) == null)


func test_cell_uses_art_only_when_given() -> void:
	var cell: CellView = _cell()
	var plain: BoardTheme = _theme_with_art()
	plain.block_textures = [] as Array[Texture2D]
	cell.display(Board.CellType.COLOR_BLOCK, 2, plain)
	assert_false(cell.shows_art(), "no art → color + glyph")
	var theme: BoardTheme = _theme_with_art()
	cell.display(Board.CellType.COLOR_BLOCK, 2, theme)
	assert_true(cell.shows_art(), "block image")
	cell.display(Board.CellType.PLAYER, Board.NO_COLOR, theme)
	assert_true(cell.shows_art(), "player image")
	var mono: DisplayStyle = DisplayStyle.new()
	mono.monochrome = true
	cell.display(Board.CellType.COLOR_BLOCK, 2, theme, null, mono)
	assert_false(cell.shows_art(), "retro → drawn")
	cell.show_coin(true, theme)
	assert_true(cell.has_coin_marker(), "coin image counts as the coin marker")
	cell.free()


func test_character_portrait_slot() -> void:
	var character: CharacterData = (load("res://resources/character_roster.tres") as CharacterRoster).find(&"clock").duplicate() as CharacterData
	var portrait: PortraitRect = PortraitRect.new()
	assert_false(portrait.show_character(character), "no portrait yet")
	character.portrait = _texture()
	assert_true(portrait.show_character(character))
	assert_false(portrait.show_character(character, true), "hidden character stays veiled")
	portrait.free()
	var cell: CellView = _cell()
	cell.display(Board.CellType.PLAYER, Board.NO_COLOR, load("res://resources/board_theme.tres") as BoardTheme, character)
	assert_true(cell.shows_art(), "the character image on the board")
	cell.free()


func test_image_panel_style() -> void:
	var style: UiStyle = (load(UiThemeBuilder.SPEC_PATH) as UiThemeSpec).styles[0].duplicate() as UiStyle
	style.texture = _texture()
	style.texture_margins = Vector4(12, 10, 12, 14)
	var box: StyleBoxTexture = UiThemeBuilder.style_box(style, load(UiThemeBuilder.TOKENS_PATH) as DesignTokens) as StyleBoxTexture
	assert_true(box != null and box.texture == style.texture, "image panel")
	assert_eq([box.texture_margin_left, box.texture_margin_top, box.texture_margin_bottom], [12.0, 10.0, 14.0])
	assert_eq(box.get_content_margin(SIDE_LEFT), style.template.get_content_margin(SIDE_LEFT), "content margins from the template")


func test_wallet_icons() -> void:
	var wallet: WalletView = (load("res://scenes/wallet_view.tscn") as PackedScene).instantiate() as WalletView
	wallet.assets = UiAssets.new()
	wallet.show_amounts(340, 25)
	assert_eq(wallet.text, "● 340  ◆ 25", "no icons → symbols")
	wallet.free()
	var with_icons: WalletView = (load("res://scenes/wallet_view.tscn") as PackedScene).instantiate() as WalletView
	var assets: UiAssets = UiAssets.new()
	assets.coin_icon = _texture()
	assets.diamond_icon = _texture()
	with_icons.assets = assets
	with_icons.show_amounts(340, 25)
	assert_eq(with_icons.text, "340  25", "icons replace the symbols")
	with_icons.free()


func test_ui_image_shows_art_or_fallback() -> void:
	var assets: UiAssets = UiAssets.new()
	var fallback: Label = Label.new()
	var image: UiImage = UiImage.new()
	image.assets = assets
	image.slot = &"lock_icon"
	image.fallback = fallback
	image.refresh()
	assert_eq([image.visible, fallback.visible], [false, true], "no image → the text")
	assets.lock_icon = _texture()
	image.refresh()
	assert_eq([image.visible, fallback.visible], [true, false], "image replaces the text")
	image.free()
	fallback.free()


func test_every_ui_image_slot_exists() -> void:
	var assets: UiAssets = UiAssets.new()
	var names: Array[StringName] = []
	for property: Dictionary in assets.get_property_list():
		names.append(StringName(property["name"]))
	var dir: DirAccess = DirAccess.open("res://scenes")
	for file: String in dir.get_files():
		if not file.ends_with(".tscn"):
			continue
		var state: SceneState = (load("res://scenes/" + file) as PackedScene).get_state()
		for i: int in state.get_node_count():
			for p: int in state.get_node_property_count(i):
				var value: Variant = state.get_node_property_value(i, p)
				if state.get_node_property_name(i, p) == &"slot" and value is StringName:  # 족보 칸의 slot은 번호
					assert_true(names.has(value), "%s: slot %s" % [file, value])


func test_star_row_uses_art_when_given() -> void:
	var stars: StarRow = (load("res://scenes/star_row.tscn") as PackedScene).instantiate() as StarRow
	stars.show_stars(2)
	assert_eq(stars.shown_text(), "★★☆")
	assert_true((stars.get_node("%StarsLabel") as Control).visible, "no art → text")
	var assets: UiAssets = UiAssets.new()
	assets.star_on = _texture()
	assets.star_off = _texture()
	stars.assets = assets
	stars.show_stars(1)
	assert_false((stars.get_node("%StarsLabel") as Control).visible, "art replaces the text")
	assert_true((stars.get_node("%Star0") as Control).visible)
	stars.free()


func test_chest_image() -> void:
	var chest: GachaChest = (load("res://scenes/gacha_chest.tscn") as PackedScene).instantiate() as GachaChest
	chest.notification(Node.NOTIFICATION_READY)
	assert_false(chest.uses_art(), "drawn chest by default")
	chest.free()
	var art_chest: GachaChest = (load("res://scenes/gacha_chest.tscn") as PackedScene).instantiate() as GachaChest
	art_chest.theme_data = _theme_with_art()
	art_chest.notification(Node.NOTIFICATION_READY)
	assert_true(art_chest.uses_art(), "closed chest image")
	art_chest.free()

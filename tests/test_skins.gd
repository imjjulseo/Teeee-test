extends "res://tests/framework/test_case.gd"
## 주방 컨셉의 캐릭터 모습 (E65): 32명의 스킨이 모두 갖춰져 있고, 등급이 높을수록 크고 화려하며, 색을 바꾸는 능력도 재료 그림이 있다.

const COLORS: int = 4


func _roster() -> CharacterRoster:
	return load("res://resources/character_roster.tres") as CharacterRoster


func _theme() -> BoardTheme:
	return load("res://resources/board_theme.tres") as BoardTheme


func _anim(frames: int, fps: float, ping_pong: bool) -> SpriteAnim:
	var anim: SpriteAnim = SpriteAnim.new()
	anim.frame_count = frames
	anim.fps = fps
	anim.ping_pong = ping_pong
	return anim


# --- 움직임 --------------------------------------------------------------------

func test_sprite_anim_frames() -> void:
	var once: SpriteAnim = _anim(3, 10.0, false)
	assert_eq([once.frame_at(0.0), once.frame_at(0.25), once.frame_at(0.3)], [0, 2, -1], "plays once")
	assert_near(once.duration(), 0.3)
	var loop: SpriteAnim = _anim(3, 10.0, true)
	var frames: Array[int] = []
	for i: int in 6:
		frames.append(loop.frame_at(i * 0.1 + 0.05))
	assert_eq(frames, [0, 1, 2, 1, 0, 1] as Array[int], "back and forth")
	var belt: SpriteAnim = _anim(3, 10.0, false)
	belt.loops = true
	assert_eq([belt.frame_at(0.25), belt.frame_at(0.35), belt.frame_at(0.75)], [2, 0, 1], "round and round")


func test_sprite_anim_regions() -> void:
	var grid: SpriteAnim = _anim(5, 10.0, false)
	grid.frame_size = Vector2(20, 30)
	grid.columns = 3
	grid.offset = Vector2(-10, -30)
	assert_eq([grid.region(4), grid.origin(4)], [Rect2(20, 30, 20, 30), Vector2(-10, -30)], "a plain grid")
	var packed: SpriteAnim = _anim(2, 10.0, false)
	packed.regions = PackedInt32Array([0, 0, 5, 6, 1, 2, 5, 0, 7, 8, 3, 4])
	packed.offset = Vector2(-10, -30)
	packed.pixel_scale = 2.0
	assert_eq([packed.region(1), packed.origin(1)], [Rect2(5, 0, 7, 8), Vector2(-4, -22)], "trimmed frames keep their place")


# --- 스킨 ---------------------------------------------------------------------

func test_every_character_has_a_complete_skin() -> void:
	for character: CharacterData in _roster().characters:
		var skin: CharacterSkin = character.load_skin()
		if skin == null:
			assert_true(false, "%s has no skin" % character.id)
			continue
		for anim: SpriteAnim in [skin.idle, skin.match_anim, skin.ability] as Array[SpriteAnim]:
			assert_true(anim != null and anim.texture != null and anim.frame_count > 0, "%s moves" % character.id)
		assert_true(skin.idle.ping_pong or skin.idle.loops, "%s idles without a jump" % character.id)
		assert_eq(skin.blocks.size(), COLORS, "%s blocks" % character.id)
		assert_false(skin.blocks.has(null), "%s blocks" % character.id)
		assert_true(skin.dish != null and skin.effect != null and skin.body.has_area(), "%s dish, effect, body" % character.id)
		assert_true(character.portrait != null, "%s face" % character.id)


## 능력이 색을 바꿔 보이는 캐릭터는 그 모습의 재료 그림도 있다 (없으면 단색 칸으로 떨어진다).
func test_color_changing_abilities_have_their_block_art() -> void:
	var roster: CharacterRoster = _roster()
	var gray: DisplayStyle = DisplayStyle.new()
	gray.monochrome = true
	var retro: CharacterSkin = roster.find(&"retro").load_skin()
	var colorblind: CharacterSkin = roster.find(&"colorblind").load_skin()
	for color: int in COLORS:
		assert_true(retro.block_art(color, gray) != null, "gray %d" % color)
		for shown: int in COLORS:
			if shown != color:
				assert_true(colorblind.alias_blocks.has(Vector2i(color, shown)), "%d shown as %d" % [color, shown])
	assert_true(retro.block_art(COLORS) == null and retro.block_art(-1) == null, "no such color")


# --- 등급 ---------------------------------------------------------------------

func test_grade_looks_grow_with_the_grade() -> void:
	var theme: BoardTheme = _theme()
	var last: GradeLook = null
	for grade: int in [CharacterData.Grade.BASIC, CharacterData.Grade.RARE, CharacterData.Grade.HERO, CharacterData.Grade.LEGEND, CharacterData.Grade.MYTH]:
		var look: GradeLook = theme.grade_look(grade)
		assert_true(look != null, "grade %d" % grade)
		if last != null:
			assert_true(look.effect_size > last.effect_size and look.effect_amount > last.effect_amount, "effects grow at grade %d" % grade)
			assert_true(look.overflow_side >= last.overflow_side and look.overflow_top >= last.overflow_top)
		last = look
	assert_true(theme.grade_look(CharacterData.Grade.HIDDEN) != null)


## 기본 · 희귀는 옆 칸에 닿지 않는다: 칸 사이 틈의 절반까지만.
func test_low_grades_stay_inside_their_cell() -> void:
	var theme: BoardTheme = _theme()
	for character: CharacterData in _roster().characters:
		var look: GradeLook = theme.grade_look(character.grade)
		var skin: CharacterSkin = character.load_skin()
		var fit: float = skin.fit_scale(theme.cell_size, theme.actor_foot, look)
		var moved: Vector2 = skin.centering(theme.cell_size, theme.actor_foot, look)
		assert_true(fit > 0.0 and fit <= 1.0)
		var half: float = theme.cell_size * 0.5 + look.overflow_side + 0.01
		assert_true(skin.core.size.x * fit <= half * 2.0, "%s side" % character.id)
		assert_true(skin.body.position.x * fit + moved.x >= -half - look.overflow_part, "%s left part" % character.id)
		assert_true(skin.body.end.x * fit + moved.x <= half + look.overflow_part, "%s right part" % character.id)
		var top: float = theme.actor_foot + skin.body.position.y * fit + moved.y
		assert_true(top >= -theme.cell_size - look.overflow_top - look.overflow_part - 0.01, "%s top" % character.id)
		if character.grade <= CharacterData.Grade.RARE:
			assert_true(look.overflow_side + look.overflow_part <= theme.cell_gap and look.overflow_top + look.overflow_part <= theme.cell_gap, "%s does not reach the next cell" % character.id)


## 손잡이 · 숟가락이 한쪽에 있어도 몸통 가운데가 칸 가운데에 온다 (E67). 칸보다 작은 몸통은 세로로도.
func test_the_main_part_sits_in_the_middle_of_the_cell() -> void:
	var theme: BoardTheme = _theme()
	for character: CharacterData in _roster().characters:
		var look: GradeLook = theme.grade_look(character.grade)
		var skin: CharacterSkin = character.load_skin()
		assert_true(skin.core.has_area(), "%s core" % character.id)
		var fit: float = skin.fit_scale(theme.cell_size, theme.actor_foot, look)
		var moved: Vector2 = skin.centering(theme.cell_size, theme.actor_foot, look)
		assert_near(skin.core.get_center().x * fit + moved.x, 0.0)
		if skin.core.size.y * fit <= theme.cell_size:
			var middle: float = theme.actor_foot + skin.core.get_center().y * fit + moved.y
			assert_true(absf(middle + theme.cell_size * 0.5) <= 5.0, "%s is %.1f away from the middle" % [character.id, middle + theme.cell_size * 0.5])


# --- 이펙트 --------------------------------------------------------------------

## 상시형이 움직임을 시작하는 신호(업적 지표)가 그 능력이 실제로 남기는 이름이어야 한다.
func test_effect_cues_are_metrics_of_the_ability() -> void:
	for character: CharacterData in _roster().characters:
		var effect: CharacterEffect = character.load_skin().effect
		if character.ability == null:
			continue
		var names: Array = (character.ability.get_script() as GDScript).get_script_constant_map().values()
		for metric: StringName in effect.cue_metrics:
			assert_true(names.has(metric), "%s: %s" % [character.id, metric])
		assert_true(character.has_recipe() or not effect.cue_metrics.is_empty() or effect.cue_on_recipe, "%s ability motion can start" % character.id)

extends "res://tests/framework/test_case.gd"
## 캐릭터 화면의 능력 미리보기 (E65): 대본이 맞게 적혀 있고, 실제 규칙으로 두었을 때 능력이 정말 나온다.

const STEP: float = 1.0 / 30.0


func _book() -> SkillDemoBook:
	return load("res://resources/skill_demos.tres") as SkillDemoBook


func test_color_letters() -> void:
	assert_eq([SkillDemo.color_of("A", 2, 4), SkillDemo.color_of("B", 2, 4), SkillDemo.color_of("d", 2, 4)], [2, 0, 3], "A is the color of the ability, the rest in order")


func test_scripts_are_valid() -> void:
	var book: SkillDemoBook = _book()
	assert_eq(book.validate(), PackedStringArray())
	var broken: SkillDemo = SkillDemo.new()
	broken.rows = PackedStringArray(["AAAAA"])
	assert_false(broken.validate(book.board_size).is_empty(), "a board with missing rows")


## 발동형은 능력이 한 번 이상 발동하고, 상시형은 매치하거나 능력이 지표를 남기며, 정한 시간 안에 끝난다.
func test_every_character_shows_its_ability() -> void:
	var book: SkillDemoBook = _book()
	var config: GameConfig = load("res://resources/game_config.tres") as GameConfig
	for character: CharacterData in (load("res://resources/character_roster.tres") as CharacterRoster).characters:
		if character.ability == null:
			continue
		var player: SkillDemoPlayer = SkillDemoPlayer.new(character, book, config)
		var seen: Dictionary[String, int] = {"trigger": 0, "ability": 0}
		var metrics: Array = (character.ability.get_script() as GDScript).get_script_constant_map().values()
		player.session.ability_triggered.connect(func(_message: String) -> void: seen["trigger"] += 1)
		player.session.matched.connect(func(_center: Vector2i, _color: int, _cells: Array[Vector2i]) -> void: seen["ability"] += 1)
		player.session.metrics.changed.connect(func(metric: StringName, _amount: int) -> void: seen["ability"] += int(metrics.has(metric)))
		var time: float = 0.0
		while not player.is_done() and time < 20.0:
			player.advance(STEP)
			time += STEP
		assert_true(player.is_done() and time <= book.max_time + 1.0, "%s ends (%.1fs)" % [character.id, time])
		assert_true(seen["ability"] > 0, "%s does something" % character.id)
		if character.has_recipe():
			assert_true(seen["trigger"] > 0, "%s triggers" % character.id)


func test_character_page_has_a_preview() -> void:
	var info: CharacterInfo = (load("res://scenes/character_info.tscn") as PackedScene).instantiate() as CharacterInfo
	assert_true(info.preview() == null or info.preview() is SkillPreview)
	assert_true(info.get_node("%SkillPreview") is SkillPreview and info.get_node("%PreviewButton") is Button)
	info.free()

extends "res://tests/framework/test_case.gd"
## 캐릭터 화면의 움직이는 캐릭터 (E72): 받아먹은 뒤 가끔 능력 움직임이나 족보 완성을 이어서 보여 준다.

const DRAWS: int = 2000


func _show() -> CharacterShow:
	var show: CharacterShow = (load("res://scenes/character_show.tscn") as PackedScene).instantiate() as CharacterShow
	show.rng.seed = 7
	return show


func _count(show: CharacterShow, has_ability: bool) -> Dictionary[int, int]:
	var counts: Dictionary[int, int] = {CharacterShow.Encore.NONE: 0, CharacterShow.Encore.ABILITY: 0, CharacterShow.Encore.RECIPE: 0}
	for i: int in DRAWS:
		counts[show.draw_encore(has_ability)] += 1
	return counts


func test_encores_come_by_chance() -> void:
	var show: CharacterShow = _show()
	show.encore_chance = 0.5
	show.ability_share = 0.4
	var counts: Dictionary[int, int] = _count(show, true)
	assert_near(float(counts[CharacterShow.Encore.NONE]) / DRAWS, 0.5, 0.05, "only eats")
	assert_near(float(counts[CharacterShow.Encore.ABILITY]) / DRAWS, 0.2, 0.05, "ability")
	assert_near(float(counts[CharacterShow.Encore.RECIPE]) / DRAWS, 0.3, 0.05, "recipe")
	show.free()


func test_no_ability_no_ability_motion() -> void:
	var show: CharacterShow = _show()
	assert_eq(_count(show, false)[CharacterShow.Encore.ABILITY], 0)
	show.free()


func test_character_page_has_the_show() -> void:
	var info: CharacterInfo = (load("res://scenes/character_info.tscn") as PackedScene).instantiate() as CharacterInfo
	var show: CharacterShow = info.get_node("%CharacterShow") as CharacterShow
	assert_true(show != null and show.still == info.get_node("%InfoBlock"), "stands where the picture is")
	assert_true(info.get_node("%ShowButton") is Button)
	info.free()

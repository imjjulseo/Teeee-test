extends "res://tests/smoke/smoke_base.gd"
## 설문에 쓰는 게임 그림을 다시 찍는다 (검사가 아니라 도구, 목록에는 없다). 플레이 화면 디자인이 바뀌면 한 번 돌린다:
##   godot --path . --resolution 1080x2340 -s tests/smoke/smoke_survey_pictures.gd -- shoot
## assets/survey/에 play(플레이 화면) · board(판) · card_mixed · card_short · card_long(족보 카드)를 적고, 누르는 자리(resources/survey.tres의 area)를 로그에 적는다.
## 퍼즐 그림(puzzle)과 화살표(swipe_*)는 여기서 찍지 않는다.

const FOLDER: String = "res://assets/survey"
const PLAY_WIDTH: int = 540
const BOARD_WIDTH: int = 480
const BOARD_MARGIN: float = 30.0
const TARGETS: PackedStringArray = ["coin", "score", "time", "cards", "chr"]

var _step: int = 0
var _dealt: bool = false


func _setup() -> void:
	var progress: ProgressStore = ProgressStore.new()
	progress.set_level(6)
	progress.unlock(&"gardener")
	progress.save()
	CharacterStore.new().select(&"gardener")
	TutorialStore.new().mark_character_seen(&"gardener")
	config.initial_seed = 77
	config.max_frame_delta = 0.001
	change_scene_to_file("res://scenes/main.tscn")


func _tick() -> void:
	if not _dealt:
		if not playing(1.0):
			return
		_dealt = true
		session().request_move(Vector2i.RIGHT, 0)
		session().recipes.replace_all([PackedInt32Array([2, 3]), PackedInt32Array([0, 3, 3]), PackedInt32Array([3, 0, 3, 2])] as Array[PackedInt32Array], PackedInt32Array([0, 1, 0]))
		controller.hud_channel.recipes_updated.emit(session().recipes, RecipeSet.ClearOutcome.new())
		step_time = 0.0
		return
	if step_time < 1.5:
		return
	_shoot()
	finish()


func _shoot() -> void:
	var picture: Image = root.get_texture().get_image()
	var hud: Hud = controller.get_node("../Hud") as Hud
	var board: Rect2 = (controller.get_node("../BoardView") as BoardView).cells_rect([Vector2i.ZERO, Vector2i(8, 8)] as Array[Vector2i])
	var whole: Rect2 = Rect2(0.0, 0.0, root.get_visible_rect().size.x, board.end.y + BOARD_MARGIN)  # 판 아래 안내 칸은 뺀다
	_save(picture, whole, "play", PLAY_WIDTH)
	_save(picture, board, "board", BOARD_WIDTH)
	var cards: Array[Rect2] = hud.target_rects("cards")
	for i: int in 3:
		_save(picture, cards[i], ["card_short", "card_mixed", "card_long"][i], roundi(cards[i].size.x))
	for target: String in TARGETS:
		var area: Rect2 = hud.target_rects(target)[0]
		for rect: Rect2 in hud.target_rects(target):
			area = area.merge(rect)
		_print_area(target, area, whole)
	_print_area("board", board, whole)


func _save(picture: Image, area: Rect2, picture_name: String, width: int) -> void:
	var part: Image = picture.get_region(Rect2i(area))
	part.resize(width, roundi(area.size.y * width / area.size.x), Image.INTERPOLATE_LANCZOS)
	part.convert(Image.FORMAT_RGB8)
	expect(part.save_png(ProjectSettings.globalize_path("%s/%s.png" % [FOLDER, picture_name])) == OK, "saved %s %s" % [picture_name, part.get_size()])


func _print_area(target: String, area: Rect2, whole: Rect2) -> void:
	print("  area %s = Rect2(%.3f, %.3f, %.3f, %.3f)" % [target, area.position.x / whole.size.x, area.position.y / whole.size.y, area.size.x / whole.size.x, area.size.y / whole.size.y])

extends "res://tests/smoke/smoke_base.gd"
## 캐릭터 모습 (주방 컨셉, E65): 캐릭터마다 판을 열어 능력을 한 번 일으키고, 판 위 캐릭터가 능력 움직임과 이펙트를 보이는지,
## 등급 한도 안의 크기인지, 능력 배너가 판을 가리지 않는지 본다.
## 인자: <id[,id…] 또는 all> [film] — film이면 장면을 시각별로 찍는다 (user://smoke_shots/smoke_skins_<id>_<n>.png).
## 캐릭터마다 게임 씬을 새로 연다. 렌더링은 찍을 때만 켜서 빠르게 돈다.

const FILM_AT: Array[float] = [0.08, 0.25, 0.45, 0.7, 1.0]
## 능력 움직임을 기다리는 시간(초).
const PATIENCE: float = 1.5

var _started: bool = false
## 능력 움직임이 시작된 뒤 지난 시간 (음수 = 아직).
var _since: float = -1.0


func _setup() -> void:
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://scenes/main_menu.tscn")


func _tick() -> void:
	if not _started:
		_started = true
		_run_all()


func _run_all() -> void:
	var roster: CharacterRoster = load("res://resources/character_roster.tres")
	for character: CharacterData in roster.characters:
		if mode == "all" or String(character.id) in mode.split(","):
			next_step()
			await _run(character)
	finish()


func _run(character: CharacterData) -> void:
	ProgressStore.new().unlock(character.id)
	CharacterStore.new().select(character.id)
	TutorialStore.new().mark_character_seen(character.id)
	controller = null
	_since = -1.0
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(0.8)
	var look: GradeLook = (view().theme_data as BoardTheme).grade_look(character.grade)
	var actor: CharacterActor = view().player_actor()
	expect(actor != null and actor.visible, "%s stands on the board" % character.id)
	var body: Rect2 = actor.body_rect()
	var cell: float = view().theme_data.cell_size
	var side: float = look.overflow_side + look.overflow_part + 0.5
	expect(body.position.x >= -side and body.end.x <= cell + side
		and body.position.y >= -look.overflow_top - look.overflow_part - 0.5, "%s fits its grade (%s)" % [character.id, body])
	expect(absf(actor.core_rect().get_center().x - cell / 2.0) < 0.5, "%s stands in the middle of its cell" % character.id)
	if not character.has_ability():
		await _film(character.id)
		return
	await _fire(character)
	var waited: float = 0.0
	while _since < 0.0 and waited < PATIENCE:
		waited += await _frame()
	expect(_since >= 0.0, "%s plays its ability on the board" % character.id)
	expect(controller.get_node("../Hud").banner_title() == "", "%s: no banner over the board" % character.id)
	await _film(character.id)
	await _after(character.id)


## 능력 움직임이 시작됐는지 매 프레임 본다.
func _frame() -> float:
	await process_frame
	var delta: float = root.get_process_delta_time()
	var actor: CharacterActor = view().player_actor() if current_scene != null and current_scene.name == "Main" else null
	if _since >= 0.0:
		_since += delta
	elif actor != null and actor.pose() == CharacterActor.Pose.ABILITY:
		_since = 0.0
	return delta


func _wait(seconds: float) -> void:
	var time: float = 0.0
	while time < seconds:
		time += await _frame()


func view() -> BoardView:
	return current_scene.get_node("BoardView") as BoardView


func _keys(key: Key, count: int = 1) -> void:
	for i: int in count:
		press_key(key)
		await _wait(0.12)


## dir 쪽 칸을 둘러싼 네 칸을 color로 칠한다 (판을 다시 만들지 않고 그 칸만 다시 그린다).
func _cross(dir: Vector2i, color: int) -> void:
	var center: Vector2i = session().board.player_pos + dir
	var cells: Array[Vector2i] = [center]
	for side: Vector2i in Board.DIRECTIONS:
		if side != -dir:
			cells.append(center + side)
	_color(cells, color)


func _color(cells: Array[Vector2i], color: int) -> void:
	var board: Board = session().board
	var changed: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if board.is_inside(cell) and cell != board.player_pos:
			board.set_color_block(cell, color)
			changed.append(cell)
	controller.board_channel.coins_changed.emit(changed)


func _prime(color: int, progress: int) -> void:
	prime_recipe(0, color)
	session().recipes.recipes[0].progress = progress


## 능력이 한 번 일어나게 판을 꾸며 움직인다.
func _fire(character: CharacterData) -> void:
	var colors: PackedInt32Array = character.condition_colors
	for i: int in colors.size():
		var up: bool = i % 2 == 0
		_cross(Vector2i.UP if up else Vector2i.DOWN, colors[i])
		await _wait(0.1)
		press_key(KEY_UP if up else KEY_DOWN)
		if i < colors.size() - 1:
			await _wait(0.4)
	if not colors.is_empty():
		return
	match character.id:
		&"wall", &"navigator":
			await _keys(KEY_LEFT, 4)
			var y: int = session().board.player_pos.y
			_color([Vector2i(0, y - 1), Vector2i(0, y - 2), Vector2i(1, y - 1), Vector2i(8, y - 1)], 0)
			await _wait(0.1)
			press_key(KEY_UP)
		&"twins", &"arson":
			_prime(1, 0)
			await _match_up(1)
		&"artisan", &"ambi":
			if character.id == &"ambi":
				await _keys(KEY_UP)
			_prime(1, 1)
			await _match_up(1)
		&"marathon":
			await _match_up(1)
			await _wait(0.12)
			await _keys(KEY_LEFT, 4)
			await _keys(KEY_UP, 3)
		&"bounty":
			await _match_up((session().ability as BountyAbility).bounty_color)
		&"explorer":
			session().teleport_player((session().ability as ExplorerAbility).zone.position + Vector2i(1, 2))
			await _wait(0.1)
			await _match_up(1)
		&"mirror":
			await _keys(KEY_LEFT, 5)
		&"wanderer":
			for i: int in 6:
				await _keys(KEY_LEFT)
				await _keys(KEY_RIGHT)
		&"racer":
			press_key(KEY_UP)
			await _wait(0.3)  # 벽에 닿기 전에 꺾는다 (위아래 칸이 있어야 매치)
			press_key(KEY_RIGHT)
			await _wait(0.9)
			press_key(KEY_LEFT)
			await _wait(0.2)
			var here: Vector2i = session().board.player_pos
			_color([here + Vector2i(-3, 0), here + Vector2i(-2, 1), here + Vector2i(-2, -1), here + Vector2i(-2, 0), here + Vector2i(-1, 0)], 1)
		&"pachy":
			_color([Vector2i(4, 1), Vector2i(4, 0), Vector2i(3, 1), Vector2i(5, 1)], 1)
			await _wait(0.1)
			_hold(KEY_UP, true)
			await _wait(1.2)
			_hold(KEY_UP, false)


func _match_up(color: int) -> void:
	_cross(Vector2i.UP, color)
	await _wait(0.1)
	press_key(KEY_UP)


func _hold(key: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


# --- 찍기 ---------------------------------------------------------------------

func _film(id: StringName) -> void:
	if not args.has("film"):
		return
	for i: int in FILM_AT.size():
		while _since >= 0.0 and _since < FILM_AT[i]:
			await _frame()
		await _snap("%s_%d" % [id, i])


func _snap(shot_name: String) -> void:
	if not args.has("film"):
		return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	shot(shot_name)
	RenderingServer.render_loop_enabled = false


## 발동 뒤에 이어지는 장면 (길 그리기 · 끈 · 연쇄 · 끝).
func _after(id: StringName) -> void:
	match id:
		&"photo":
			var photo: PhotoAbility = session().ability as PhotoAbility
			var start: Vector2i = session().board.player_pos
			for key: Key in [KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_DOWN, KEY_LEFT] as Array[Key]:
				await _keys(key)
			await _wait(0.2)
			var gap: Vector2 = view().player_actor().shift / (view().theme_data.cell_size + view().theme_data.cell_gap)
			expect(gap.distance_to(Vector2(photo.plan_path[-1] - start)) < 0.1, "photo: the character stands at the end of the path, not at the start")
			await _snap("photo_plan")
			while photo.planning:
				await _frame()
			await _wait(0.06)
			await _snap("photo_melt")
			await _wait(1.0)
			expect(view().player_actor().shift == Vector2.ZERO, "photo: back on its cell after the run")
		&"sewer":
			for key: Key in [KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_LEFT, KEY_UP] as Array[Key]:
				await _keys(key)
			await _snap("sewer_loop")
			await _keys(KEY_UP)
			await _snap("sewer_close")
		&"bomber":
			_color([Vector2i(7, 3), Vector2i(8, 3), Vector2i(7, 4), Vector2i(8, 4), Vector2i(8, 2), Vector2i(7, 2), Vector2i(6, 2)], 0)
			_cross(Vector2i.RIGHT, 0)
			await _keys(KEY_RIGHT)
			for i: int in 3:
				await _wait(0.1)
				await _snap("bomber_pop%d" % i)
		&"fever":
			for i: int in 4:
				_cross(Vector2i.LEFT if i % 2 == 0 else Vector2i.RIGHT, i)
				await _keys(KEY_LEFT if i % 2 == 0 else KEY_RIGHT)
				await _wait(0.2)
			await _snap("fever_foam")
		&"arson":
			var arson: ArsonAbility = session().ability as ArsonAbility
			arson.water = 4
			_color([Vector2i(2, 6), Vector2i(3, 6), Vector2i(6, 6), Vector2i(6, 7), Vector2i(1, 1), Vector2i(7, 1), Vector2i(2, 7)], arson.fire_color)
			await _wait(0.3)
			await _snap("arson_fire")
			arson.on_long_press(session())
			await _wait(0.25)
			await _snap("arson_douse")
		&"madan":
			await _keys(KEY_RIGHT)
			await _snap("madan_shot")

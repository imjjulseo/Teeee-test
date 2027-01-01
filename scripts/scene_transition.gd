class_name SceneTransition
extends CanvasLayer
## 화면 전환 연출 (기획서 7.2장, E61, 피그마 프로토타입 수치·곡선 OUT_CUBIC): 지금 화면을 그림 한 장으로 떠서 새 화면 위에 얹고,
## 서서히 바꾸거나(DISSOLVE) 새 화면과 함께 밀어내거나(PUSH) 블록이 화면을 덮었다 걷는다(TILES, 게임을 시작하고 끝낼 때, E75). SceneNavigator가 씬을 바꾸기 직전에 begin을 부른다.
## 새 화면은 바로 살아 있다 — 연출은 표현일 뿐이고 입력을 막지 않는다. 효과 줄이기, 헤드리스에서는 아무것도 하지 않는다.
## 블록이 덮는 동안 새 화면은 가려져 있으므로, 새 화면의 등장 연출은 time_until_shown만큼 늦게 시작한다.
## 밀기는 뷰포트의 global_canvas_transform으로 모든 CanvasLayer를 한꺼번에 옮긴다 (씬 구조와 상관없이).

enum Kind {
	NONE,
	DISSOLVE,          ## 메뉴 화면끼리, 설정
	TILES_UP,          ## 게임 시작 (아래에서부터 덮는다)
	TILES_DOWN,        ## 게임에서 메뉴로 (위에서부터)
	PUSH_FROM_LEFT,    ## 뒤로 (퍼즐 선택으로, 레벨 보상에서)
	PUSH_FROM_RIGHT,   ## 앞으로 (퍼즐 시작)
}

## 새 화면이 들어오는 쪽 (화면 크기의 배수).
const SIDES: Dictionary[Kind, Vector2] = {
	Kind.PUSH_FROM_LEFT: Vector2.LEFT, Kind.PUSH_FROM_RIGHT: Vector2.RIGHT,
}
## 모든 화면 위.
const TOP_LAYER: int = 100
const MOTION: MotionTheme = preload("res://resources/motion.tres")
const GROUP: StringName = &"scene_transition"

var kind: Kind = Kind.NONE
## 전환 시간 (BoardTheme의 Transition 그룹).
var theme_data: BoardTheme
var _elapsed: float = 0.0
var _picture: TextureRect
var _tiles: TileWipe
var _scene_ready: bool = false


## 지금 화면을 떠서 전환을 시작한다. 이어서 씬을 바꾸면 된다. 연출을 하지 않으면 null.
static func begin(tree: SceneTree, p_kind: Kind, p_theme: BoardTheme) -> SceneTransition:
	for running: Node in tree.get_nodes_in_group(GROUP):  # 앞 전환이 남아 있으면 바로 끝낸다
		(running as SceneTransition).finish()
	if p_kind == Kind.NONE or DisplayServer.get_name() == "headless" or OptionsStore.new().reduce_motion:
		return null
	var image: Image = tree.root.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	var transition: SceneTransition = SceneTransition.new()
	transition.kind = p_kind
	transition.theme_data = p_theme
	transition.layer = TOP_LAYER
	transition.add_to_group(GROUP)
	transition._picture = TextureRect.new()
	transition._picture.texture = ImageTexture.create_from_image(image)
	transition._picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	transition._picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition.add_child(transition._picture)
	if p_kind == Kind.TILES_UP or p_kind == Kind.TILES_DOWN:
		transition._add_tiles()
	tree.root.add_child(transition)
	tree.scene_changed.connect(transition._on_scene_changed, CONNECT_ONE_SHOT)
	return transition


func _add_tiles() -> void:
	_tiles = TileWipe.new()
	_tiles.theme_data = theme_data
	_tiles.motion = MOTION
	_tiles.from_bottom = kind == Kind.TILES_UP
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tiles)


func _ready() -> void:
	_picture.size = get_viewport().get_visible_rect().size
	if _tiles != null:
		_tiles.size = _picture.size


## 새 화면이 보이기 시작할 때까지 남은 시간(초). 전환이 없거나 바로 보이는 전환이면 0.
static func time_until_shown(tree: SceneTree) -> float:
	for running: Node in tree.get_nodes_in_group(GROUP):
		var transition: SceneTransition = running as SceneTransition
		if transition._tiles != null:
			return maxf(MOTION.tiles_cover_time - transition._elapsed, 0.0)
	return 0.0


func _on_scene_changed() -> void:
	_scene_ready = true
	_show(0.0)


func _process(delta: float) -> void:
	if not _scene_ready:
		return
	_elapsed += minf(delta, theme_data.transition_max_step)
	var t: float = clampf(_elapsed / time_of(kind, theme_data), 0.0, 1.0)
	_show(t if _tiles != null else 1.0 - pow(1.0 - t, 3.0))
	if t >= 1.0:
		finish()


## 그 전환에 걸리는 시간(초).
static func time_of(p_kind: Kind, p_theme: BoardTheme) -> float:
	match p_kind:
		Kind.NONE:
			return 0.0
		Kind.DISSOLVE:
			return p_theme.transition_dissolve_time
		Kind.TILES_UP, Kind.TILES_DOWN:
			return MOTION.tiles_cover_time + MOTION.tiles_clear_time
		_:
			return p_theme.transition_push_time


## amount(0~1)만큼 새 화면으로 넘어간 모습.
func _show(amount: float) -> void:
	if kind == Kind.DISSOLVE:
		_picture.modulate.a = 1.0 - amount
		return
	if _tiles != null:
		var covering: float = MOTION.tiles_cover_time / time_of(kind, theme_data)
		_picture.visible = amount < covering
		_tiles.show_wipe(clampf(amount / covering, 0.0, 1.0), clampf((amount - covering) / (1.0 - covering), 0.0, 1.0))
		return
	var side: Vector2 = SIDES[kind]
	_picture.position = -side * _picture.size
	get_viewport().global_canvas_transform = Transform2D(0.0, side * _picture.size * (1.0 - amount))


## 연출을 끝내고 화면을 제자리로.
func finish() -> void:
	get_viewport().global_canvas_transform = Transform2D.IDENTITY
	remove_from_group(GROUP)
	set_process(false)
	queue_free()

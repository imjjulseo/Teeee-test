class_name KeyboardRoom
extends MarginContainer
## 폰 키보드가 올라오면 그만큼 아래를 비운다: 글을 쓰는 칸이 있는 창을 이 안에 두면 키보드 위로 올라온다.

## 0보다 크면 실제 키보드 대신 이 높이(뷰포트 px)를 쓴다 (스모크용).
static var debug_height: float = 0.0

## 키보드가 없을 때의 위아래 여백.
@export var margin: int = 40

var _height: float = -1.0


func _ready() -> void:
	add_theme_constant_override("margin_top", margin)
	_make_room(0.0)


func _process(_delta: float) -> void:
	var height: float = KeyboardRoom.current_height(get_viewport()) if is_visible_in_tree() else 0.0
	if not is_equal_approx(height, _height):
		_make_room(height)


func _make_room(height: float) -> void:
	_height = height
	add_theme_constant_override("margin_bottom", roundi(height) + margin)
	if height > 0.0:
		_show_focused.call_deferred()


## 좁아진 창 안에서 지금 쓰는 칸이 보이게 스크롤한다.
func _show_focused() -> void:
	await get_tree().process_frame
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var node: Node = focused
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	if node != null and is_ancestor_of(node):
		(node as ScrollContainer).ensure_control_visible(focused)


## 지금 키보드가 덮는 높이 (뷰포트 px).
static func current_height(viewport: Viewport) -> float:
	if debug_height > 0.0:
		return debug_height
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	var window: float = DisplayServer.window_get_size().y
	return DisplayServer.virtual_keyboard_get_height() * viewport.get_visible_rect().size.y / window if window > 0.0 else 0.0

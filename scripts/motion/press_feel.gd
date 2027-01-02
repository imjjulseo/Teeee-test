class_name PressFeel
extends Node
## 이 씬의 모든 버튼에 누르는 손맛을 준다 (기획서 7.2장, E75): 누르면 살짝 눌리고, 놓으면 튕기며 돌아온다. 씬마다 하나 놓는다.
## 나중에 생기는 버튼(목록 줄)도 저절로 따라온다. 보이는 모양만 바꾸므로(offset_transform) 자리 · 눌리는 곳은 그대로다. 효과 줄이기면 아무것도 하지 않는다.

const MOTION: MotionTheme = preload("res://resources/motion.tres")
## 화면의 이만큼을 덮는 버튼은 막이나 바탕이라 움직이지 않는다.
const BACKDROP_SHARE: float = 0.35


func _ready() -> void:
	if OptionsStore.new().reduce_motion:
		return
	_watch_all(get_parent())
	get_tree().node_added.connect(_on_node_added)


func _watch_all(node: Node) -> void:
	_watch(node)
	for child: Node in node.get_children(true):
		_watch_all(child)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and get_parent().is_ancestor_of(node):
		_watch(node)


func _watch(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button == null or button.button_down.is_connected(_press.bind(button)):
		return
	button.button_down.connect(_press.bind(button))
	button.button_up.connect(_release.bind(button))


func _press(button: BaseButton) -> void:
	if _is_backdrop(button):
		return
	button.offset_transform_enabled = true
	button.offset_transform_pivot_ratio = Vector2.ONE / 2.0
	_play(button, MOTION.press_scale, MOTION.press_time, KeyframeAnim.LINEAR)


func _release(button: BaseButton) -> void:
	if button.offset_transform_enabled and button.is_inside_tree():
		_play(button, 1.0, MOTION.release_time, MOTION.release_curve)


func _play(button: BaseButton, to: float, time: float, curve: Vector4) -> void:
	var from: float = button.offset_transform_scale.x
	if button.has_meta(&"press_tween") and button.get_meta(&"press_tween") != null:
		(button.get_meta(&"press_tween") as Tween).kill()
	button.set_meta(&"press_tween", KeyframeAnim.run(button, time,
		func(t: float) -> void: button.offset_transform_scale = Vector2.ONE * lerpf(from, to, t), curve))


static func _is_backdrop(button: BaseButton) -> bool:
	var screen: Vector2 = button.get_viewport_rect().size
	return button.size.x * button.size.y > screen.x * screen.y * BACKDROP_SHARE

class_name WindowGhost
extends CanvasLayer
## 닫힌 창의 모습이 작아지며 흐려지는 연출 한 번. 창을 그대로 베낀 그림일 뿐이라(스크립트 · 신호 없음) 눌리지 않고, 끝나면 스스로 사라진다.

var _card: Control
var _backdrops: Array[CanvasItem] = []
var _motion: MotionTheme
var _elapsed: float = 0.0


static func appear(card: Control, backdrops: Array[CanvasItem], motion: MotionTheme) -> void:
	var ghost: WindowGhost = WindowGhost.new()
	ghost._motion = motion
	var source: CanvasLayer = card.get_canvas_layer_node()
	ghost.layer = source.layer if source != null else 1
	for backdrop: CanvasItem in backdrops:
		if backdrop is Control and backdrop.is_visible_in_tree():
			ghost._backdrops.append(ghost._copy(backdrop as Control))
	ghost._card = ghost._copy(card)
	ghost._card.pivot_offset = card.size / 2.0
	card.get_tree().root.add_child(ghost)


## 지금 자리에 같은 크기로 베낀다. 스크립트를 떼어 아무 일도 하지 않게 한다.
func _copy(source: Control) -> Control:
	var rect: Rect2 = source.get_global_rect()
	var copy: Control = source.duplicate(0) as Control
	copy.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_mute(copy)
	add_child(copy)
	copy.position = rect.position
	copy.size = rect.size
	return copy


func _mute(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_mute(child)


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / _motion.leave_time, 0.0, 1.0)
	_card.scale = Vector2.ONE * lerpf(1.0, _motion.leave_to, t * t)
	_card.modulate.a = 1.0 - t
	for backdrop: CanvasItem in _backdrops:
		backdrop.modulate.a = 1.0 - t
	if t >= 1.0:
		queue_free()

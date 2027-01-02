class_name OverlayIn
extends RefCounted
## 창(결과 · 일시정지 · 부활 · 확인 · 설명 · 설문 …)이 나타나고 사라지는 연출 (기획서 7.2장, E75).
## 나타날 때: 뒤 막이 짙어지고, 창이 아래쪽을 기준으로 커지며 살짝 넘쳤다 돌아오고, 안의 칸들이 위에서부터 차례로 따라 나온다.
## 사라질 때: 창은 바로 닫히고(규칙은 기다리지 않는다), 그 모습만 남아 작아지며 흐려진다 (WindowGhost).
## 효과 줄이기면 바로 보이고 바로 사라진다. 수치는 resources/motion.tres.

const MOTION: MotionTheme = preload("res://resources/motion.tres")
## 늦게 뜨는 창은 그동안 뒤의 화면(마지막 판)이 그대로 보이다가 이만큼 지나서 막이 짙어진다.
const BACKDROP_WAIT: float = 0.6
const RUNNING: StringName = &"overlay_in_tween"


## delay초 뒤에 card가 나타난다 (그동안은 보이지 않는다). backdrops = 창 뒤에서 함께 짙어질 막.
static func play(card: Control, backdrops: Array[CanvasItem] = [] as Array[CanvasItem], delay: float = 0.0) -> void:
	if card == null:
		return
	if card.has_meta(RUNNING) and card.get_meta(RUNNING) != null:
		(card.get_meta(RUNNING) as Tween).kill()
		card.remove_meta(RUNNING)
	var items: Array[Control] = _items(card)
	var total: float = delay + maxf(MOTION.window_time, MOTION.item_gap * (1 + mini(items.size(), MOTION.item_max)) + MOTION.item_time)
	if not card.is_inside_tree() or OptionsStore.new().reduce_motion:
		_show(card, backdrops, items, total, 0.0)
		return
	card.set_meta(RUNNING, KeyframeAnim.run(card, total,
		func(t: float) -> void: _show(card, backdrops, items, t * total, delay), KeyframeAnim.LINEAR))


## time초가 지난 순간의 모습.
static func _show(card: Control, backdrops: Array[CanvasItem], items: Array[Control], time: float, delay: float) -> void:
	for backdrop: CanvasItem in backdrops:
		if is_instance_valid(backdrop):
			backdrop.modulate.a = clampf((time - delay * BACKDROP_WAIT) / MOTION.backdrop_time, 0.0, 1.0)
	_grow(card, (time - delay) / MOTION.window_time, MOTION.window_from, MOTION.window_pivot)
	for i: int in items.size():
		if is_instance_valid(items[i]):
			_grow(items[i], (time - delay - MOTION.item_gap * (1 + mini(i, MOTION.item_max))) / MOTION.item_time, MOTION.item_from, 0.5)


static func _grow(item: Control, progress: float, from: float, pivot: float) -> void:
	var t: float = clampf(progress, 0.0, 1.0)
	item.pivot_offset = item.size * Vector2(0.5, pivot)  # 자리가 늦게 정해져도 맞게 매번 잰다
	item.scale = Vector2.ONE * lerpf(from, 1.0, KeyframeAnim.bezier(MOTION.window_curve, t))
	item.modulate.a = clampf(t * 2.2, 0.0, 1.0)


## 창이 사라진 모습만 잠깐 남긴다. 부른 쪽은 이어서 바로 숨기면 된다.
static func leave(card: Control, backdrops: Array[CanvasItem] = [] as Array[CanvasItem]) -> void:
	if card == null or not card.is_inside_tree() or not card.is_visible_in_tree() or OptionsStore.new().reduce_motion:
		return
	WindowGhost.appear(card, backdrops, MOTION)


## 창 안에서 차례로 나올 칸: 위에서 아래로 놓인 첫 칸 묶음(VBoxContainer)의 보이는 자식들. 없으면 창만 움직인다.
static func _items(card: Control) -> Array[Control]:
	var node: Control = card
	while node != null:
		var shown: Array[Control] = []
		for child: Node in node.get_children():
			if child is Control and (child as Control).visible:
				shown.append(child as Control)
		if node is VBoxContainer and shown.size() > 1:
			return shown
		node = shown[0] if not shown.is_empty() else null
	return [] as Array[Control]

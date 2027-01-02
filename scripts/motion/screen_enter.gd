class_name ScreenEnter
extends Node
## 메뉴 화면이 열릴 때 내용이 차례로 들어오는 연출 (기획서 7.2장, E75): 제목 · 탭 · 창이 아래 줄에서 옮겨 온 방향으로 조금씩 늦게 미끄러져 들어온다.
## 아래 줄 자리(place)를 기억해 오른쪽 화면으로 가면 오른쪽에서, 왼쪽으로 가면 왼쪽에서, 줄에 없는 화면(레벨 · 설정)은 아래에서 들어온다.
## 보이는 모양만 바꾸므로(offset_transform) 바로 누를 수 있다. 효과 줄이기면 아무것도 하지 않는다.

const MOTION: MotionTheme = preload("res://resources/motion.tres")
## 아래 줄에 없는 화면.
const OFF_BAR: int = -1

## 바로 앞에 본 메뉴 화면의 아래 줄 자리.
static var last_place: int = OFF_BAR

## 이 화면의 아래 줄 자리 (왼쪽부터 0, 없으면 -1).
@export var place: int = OFF_BAR
## 차례로 들어올 칸들. 비어 있으면 column의 자식들.
@export var items: Array[Control] = []
@export var column: Control
## 창 안에서 한 줄씩 따라 나올 목록들 (처음 보이는 줄까지만).
@export var lists: Array[Control] = []
@export var list_rows: int = 9

var _from: Vector2 = Vector2.DOWN
var _time: float = 0.0
var _shown: Array[Control] = []
var _rows: Array[Control] = []


func _ready() -> void:
	if place != OFF_BAR and last_place != OFF_BAR and place != last_place:
		_from = Vector2.RIGHT if place > last_place else Vector2.LEFT
	last_place = place
	set_process(false)
	if not OptionsStore.new().reduce_motion:
		_begin.call_deferred()  # 화면이 목록 줄을 다 만든 뒤


func _begin() -> void:
	_shown = items.duplicate()
	if _shown.is_empty() and column != null:
		_shown.assign(ScreenEnter.visible_children(column))
	for list: Control in lists:
		for row: Control in ScreenEnter.visible_children(list):
			if _rows.size() < list_rows:
				_rows.append(row)
	_time = -maxf(SceneTransition.time_until_shown(get_tree()), MOTION.enter_wait)  # 앞 화면과 겹쳐 보이지 않게
	set_process(true)
	_show()


func _process(delta: float) -> void:
	_time += minf(delta, 0.05)  # 화면을 여느라 멈춘 시간은 세지 않는다
	_show()
	if _time >= MOTION.enter_time + MOTION.enter_gap * (_shown.size() + _rows.size()):
		set_process(false)


func _show() -> void:
	for i: int in _shown.size():
		_slide(_shown[i], _time - MOTION.enter_gap * i, _from * MOTION.enter_slide)
	for i: int in _rows.size():
		_slide(_rows[i], _time - MOTION.enter_gap * (1 + i), Vector2.DOWN * MOTION.enter_slide * 0.6)


func _slide(item: Control, time: float, from: Vector2) -> void:
	if not is_instance_valid(item):
		return
	var t: float = clampf(time / MOTION.enter_time, 0.0, 1.0)
	item.offset_transform_enabled = t < 1.0
	item.offset_transform_position = from * (1.0 - KeyframeAnim.bezier(MOTION.enter_curve, t))
	item.self_modulate.a = 1.0
	item.modulate.a = clampf(t * 2.5, 0.0, 1.0)


static func visible_children(parent: Control) -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in parent.get_children():
		if child is Control and (child as Control).visible:
			found.append(child as Control)
	return found

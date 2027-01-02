class_name FlowGate
extends CanvasLayer
## 첫 안내(튜토리얼 흐름)가 끝날 때까지 지금 누를 곳 하나만 밝히고 나머지는 어둡게, 눌리지 않게 막는다 (기획서 8.8장, E62 · E75).
## 화면이 hold(누를 곳, 함께 밝힐 곳, 밝히지 않지만 눌리는 곳)를 부르면 그 자리를 따라다니며 노란 고리와 손 그림으로 가리킨다. 다음 단계면 다시 hold, 끝나면 release.
## 무엇을 누를 차례인지는 화면과 TutorialFlow가 정하고, 여기서는 막고 가리키기만 한다. 막힌 곳을 누르면 손이 한 번 더 크게 가리킨다.

## 손이 흉내 내는 동작: 누르기 · 위로 밀기(게임 시작) · 옆으로 밀기(넘겨 보기, 넓은 자리라 고리는 두르지 않는다).
enum Gesture { TAP, SWIPE_UP, SWIPE_SIDE }

const MOTION: MotionTheme = preload("res://resources/motion.tres")
## 손 너비의 이만큼보다 넓은 버튼은 글을 가리지 않는 오른쪽을 짚는다.
const WIDE_TARGET: float = 3.0

## 손이 누르는 시늉을 하는 주기, 움직이는 거리, 막힌 곳을 눌렀을 때 커지는 배율.
@export var hand_period: float = 1.1
@export var hand_travel: float = 26.0
@export var nudge_scale: float = 1.35
@export var nudge_time: float = 0.45
## 손으로 밀어야 하는 곳이면 위로 / 옆으로 미는 거리.
@export var swipe_travel: float = 190.0
@export var side_travel: float = 420.0

var _target: Control
var _lit: Array[Control] = []
var _open: Array[Control] = []
var _gesture: Gesture = Gesture.TAP
## 대상의 보이는 그림이 누를 자리보다 낮을 때 위에서 뺄 높이 (아래 줄 버튼).
var _inset: float = 0.0
var _time: float = 0.0
var _nudged: float = -1.0
var _still: bool = false

@onready var _dim: SpotlightDim = %GateDim
@onready var _blocker: HoleBlocker = %GateBlocker
@onready var _ring: GlowRing = %GateRing
@onready var _hand: TextureRect = %GateHand


## target만 누를 수 있게 막는다. lit = 밝히기만 하는 곳(이름표 · 안내 글 · 구경하는 곳), open = 함께 눌리는 곳(설정). top_inset = 밝힐 때 위에서 뺄 높이.
func hold(target: Control, lit: Array[Control] = [] as Array[Control], open: Array[Control] = [] as Array[Control], gesture: Gesture = Gesture.TAP, top_inset: float = 0.0) -> void:
	if target == null:
		release()
		return
	if _target == target:
		return
	_target = target
	_lit = lit
	_open = open
	_gesture = gesture
	_inset = top_inset
	_time = 0.0
	_still = OptionsStore.new().reduce_motion
	_blocker.visible = true
	_ring.follow(target if gesture != Gesture.SWIPE_SIDE else null, top_inset)
	_measure()
	_dim.show_holes(_lit_rects())


func release() -> void:
	if _target == null:
		return
	_target = null
	_blocker.visible = false
	_hand.modulate.a = 0.0
	_ring.follow(null)
	_dim.hide_holes()


## 지금 누를 수 있게 열어 둔 곳 (없으면 null).
func target() -> Control:
	return _target


func is_holding() -> bool:
	return _target != null


func _process(delta: float) -> void:
	if _target == null:
		return
	if not is_instance_valid(_target) or not _target.is_visible_in_tree():
		release()
		return
	_time += delta
	_measure()
	_dim.follow(_lit_rects())
	_point()


func _measure() -> void:
	var holes: Array[Rect2] = [_target.get_global_rect().grow(8.0)]
	for control: Control in _open:
		if is_instance_valid(control) and control.is_visible_in_tree():
			holes.append(control.get_global_rect())
	_blocker.holes = holes
	_blocker.quiet = _lit_rects()


func _lit_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [_seen_rect()]
	for control: Control in _lit:
		if is_instance_valid(control) and control.is_visible_in_tree():
			rects.append(control.get_global_rect())
	return rects


## 대상이 보이는 자리.
func _seen_rect() -> Rect2:
	return _target.get_global_rect().grow_side(SIDE_TOP, -_inset)


## 손끝이 누를 곳을 톡톡 두드린다: 큰 버튼은 오른쪽 아래를, 작은 버튼은 그림을 가리지 않게 아래에서, 화면 맨 아래면 위에서 뒤집혀 (밀 곳이면 위로 · 옆으로 민다).
func _point() -> void:
	var rect: Rect2 = _seen_rect()
	var tip: Vector2 = Vector2(_hand.size.x * 0.383, _hand.size.y * 0.08)
	var screen: Vector2 = _blocker.size
	var phase: float = 0.0 if _still else fposmod(_time / hand_period, 1.0)
	var beat: float = hand_travel * (0.5 - 0.5 * cos(phase * TAU))
	var above: bool = _gesture == Gesture.TAP and rect.end.y + _hand.size.y * 0.8 > screen.y
	var spot: Vector2 = Vector2(rect.get_center().x, rect.end.y - rect.size.y * 0.06 + beat)
	_hand.modulate.a = 1.0
	if _gesture != Gesture.TAP:
		phase = 0.0 if _still else fposmod(_time / (hand_period * 1.5), 1.0)
		var pushed: float = smoothstep(0.15, 0.7, phase)
		above = false
		if _gesture == Gesture.SWIPE_UP:
			spot = rect.get_center() + Vector2(rect.size.x * 0.1, rect.size.y * 0.1 - swipe_travel * pushed)
		else:
			spot = rect.get_center() + Vector2(side_travel * (0.5 - pushed), rect.size.y * 0.12)
		_hand.modulate.a = smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.78, 0.98, phase)) if not _still else 1.0
	elif rect.size.x > _hand.size.x * WIDE_TARGET:
		above = false
		spot = rect.get_center() + Vector2(minf(rect.size.x * 0.3, 260.0), rect.size.y * 0.2 + beat)
	elif above:
		spot.y = rect.position.y - beat
	_hand.pivot_offset = tip
	_hand.position = spot - tip
	_hand.rotation = PI if above else 0.0
	_hand.scale = Vector2.ONE * _nudge()


## 막힌 곳을 누른 직후 손이 커졌다 돌아오는 배율.
func _nudge() -> float:
	if _nudged < 0.0:
		return 1.0
	_nudged += get_process_delta_time()
	if _nudged >= nudge_time:
		_nudged = -1.0
		return 1.0
	return 1.0 + (nudge_scale - 1.0) * sin(_nudged / nudge_time * PI)


## 막힌 곳을 눌렀다 (flow_gate.tscn에서 연결).
func _on_blocked() -> void:
	Records.event("안내 밖 누름", String(_target.name) if _target != null else "")
	if not _still:
		_nudged = 0.0

class_name BoxOpening
extends Control
## 뽑기 상자를 여는 화면 (피그마 08 · 08B, E71): 커터를 위로 밀면 상자가 갈라지고 뚜껑이 젖혀지며 캐릭터가 튀어나온다.
## 순서: begin(가격) → 커터를 cut_drag만큼 밀면 cut (이때 ShopScreen이 코인을 쓰고 결과를 정한다) → play(캐릭터) → 다 보여 주면 opened.
## 밀기 전에는 취소할 수 있다 (cancelled, 코인을 쓰지 않는다). 덜 밀고 놓으면 커터가 처음 자리로 돌아간다.
## 시간표(초)는 피그마 모션의 값. apply(시각)이 그 순간의 모습을 모두 정하므로 프레임과 상관없다.

signal cut
signal cancelled
signal opened

enum Phase { CLOSED, READY, OPENING }

const MOTION: MotionTheme = preload("res://resources/motion.tres")

## 여기까지 밀면 열린다 (그림 px), 커터 끝이 다 올라가는 거리.
@export var cut_drag: float = 156.0
@export var cut_distance: float = 1144.0
@export_group("Timeline")
@export var open_time: float = 2.0
@export var cut_span: Vector2 = Vector2(0.0, 0.36)
@export var cutter_exit_span: Vector2 = Vector2(0.36, 0.49)
@export var flap_span: Vector2 = Vector2(0.37, 1.02)
## 오른쪽 뚜껑이 늦게 열리는 시간.
@export var flap_delay: float = 0.038
@export var glow_span: Vector2 = Vector2(0.41, 1.43)
@export var burst_span: Vector2 = Vector2(0.68, 1.65)
@export var prize_span: Vector2 = Vector2(0.79, 1.74)
@export var sheen_span: Vector2 = Vector2(1.30, 1.64)
@export_group("Motion")
@export var flap_angle: float = 111.0
@export var glow_end: float = 1.41
@export var cutter_exit: float = 326.0
@export var prize_rise: float = 590.0
## 캐릭터 크기: 처음 → 가장 클 때(prize_peak 지점) → 1.
@export var prize_scale: Vector2 = Vector2(0.12, 1.22)
@export var prize_peak: float = 0.72
@export var sheen_travel: float = 745.0
## 화살표가 깜빡이는 주기(초).
@export var arrow_period: float = 1.2

var phase: Phase = Phase.CLOSED
var _time: float = 0.0
var _dragged: float = 0.0
var _dragging: bool = false
var _drag_start: float = 0.0
## 커터 · 캐릭터 · 빛 띠의 처음 자리 (씬에 놓인 자리).
var _cutter_rest: Vector2
var _prize_rest: Vector2
var _sheen_rest: Vector2

@onready var _fit: FitBox = %Fit
@onready var _box: BoxArt = %Box
@onready var _cutter: Control = %Cutter
@onready var _arrow: Control = %Arrow
@onready var _burst: BoxBurst = %Burst
@onready var _prize: Control = %Prize
@onready var _prize_block: CharacterBlockView = %PrizeBlock
@onready var _sheen: Control = %Sheen
@onready var _guide: Control = %Guide
@onready var _cost_label: Label = %CostLabel
@onready var _cancel_button: Button = %CancelButton


func _ready() -> void:
	_cutter_rest = _cutter.position
	_prize_rest = _prize.position
	_sheen_rest = _sheen.position
	close()


## 닫힌 상자와 커터를 보인다. price = 열 때 쓰는 코인, cancellable = 열지 않고 돌아갈 수 있는지.
func begin(price: int, cancellable: bool = true) -> void:
	_cost_label.text = "상자를 열 때 %s 코인을 써요" % NumberText.with_commas(price)
	phase = Phase.READY
	_time = 0.0
	_dragging = false
	_dragged = 0.0
	_box.reset()
	_burst.progress = 0.0
	_prize.visible = false
	_cutter.modulate.a = 1.0
	_show_guide(true)
	_cancel_button.visible = cancellable
	_show_drag()
	visible = true


## 결과를 받아 여는 모습을 보인다. instant = 효과 줄이기 (바로 opened).
func play(character: CharacterData, instant: bool) -> void:
	phase = Phase.OPENING
	_time = 0.0
	_prize_block.show_character(character)
	_show_guide(false)
	if instant:
		_finish()
	else:
		apply(0.0)


func close() -> void:
	phase = Phase.CLOSED
	visible = false
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP


## 튀어나온 캐릭터가 화면에서 차지하는 자리 (획득 카드로 이어 날아갈 출발점).
func prize_rect() -> Rect2:
	var at: Transform2D = _prize_block.get_global_transform()
	return Rect2(at.origin, _prize_block.size * at.get_scale())


## 캐릭터를 넘겨주고 상자 화면이 걷힌다.
func fade_out() -> void:
	_prize.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(self, "modulate:a", 0.0, MOTION.box_fade_time)
	await get_tree().create_timer(MOTION.box_fade_time).timeout
	close()


## 커터를 밀어야 하는 거리 (화면 px, 테스트·스모크용).
func drag_distance() -> float:
	return cut_drag * _fit.fit_scale()


## 커터 (테스트·스모크용).
func cutter() -> Control:
	return _cutter


## 여는 모습의 time초 순간.
func apply(time: float) -> void:
	var cut_now: float = lerpf(cut_drag / cut_distance, 1.0, _ease_out(_part(time, cut_span)))
	_box.cut = cut_now
	var exit: float = _part(time, cutter_exit_span)
	_cutter.position = _cutter_rest + Vector2(cutter_exit * exit, -cut_distance * cut_now)
	_cutter.modulate.a = 1.0 - exit
	var left: float = smoothstep(0.0, 1.0, _part(time, flap_span))
	var right: float = smoothstep(0.0, 1.0, _part(time - flap_delay, flap_span))
	_box.flap_angles = Vector2(left, right) * flap_angle
	var glow: float = _part(time, glow_span)
	_box.glow_alpha = sin(glow * PI)
	_box.glow_scale = glow_end * _ease_out(glow)
	_burst.progress = _part(time, burst_span)
	_show_prize(_part(time, prize_span))
	_sheen.position = _sheen_rest + Vector2(sheen_travel * _part(time, sheen_span), 0.0)


func _process(delta: float) -> void:
	advance(delta)


func _gui_input(event: InputEvent) -> void:
	handle_input(event)


## 시간을 delta만큼 보낸다 (테스트가 직접 부른다).
func advance(delta: float) -> void:
	match phase:
		Phase.READY:
			_time += delta
			_arrow.modulate.a = 0.65 + 0.35 * cos(_time / arrow_period * TAU)
		Phase.OPENING:
			_time += delta
			apply(_time)
			if _time >= open_time:
				_finish()


## 커터 밀기 (화면 어디를 잡고 밀어도 된다, 테스트가 직접 부른다).
func handle_input(event: InputEvent) -> void:
	if phase != Phase.READY:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_dragging = button.pressed
		_drag_start = button.position.y
		if not button.pressed:
			_dragged = 0.0
			_show_drag()
	elif event is InputEventMouseMotion and _dragging:
		_dragged = clampf((_drag_start - (event as InputEventMouseMotion).position.y) / _fit.fit_scale(), 0.0, cut_drag)
		_show_drag()
		if _dragged >= cut_drag:
			_dragging = false
			cut.emit()


## 커터가 손가락을 따라 올라가고 그만큼 상자가 갈라진다.
func _show_drag() -> void:
	_cutter.position = _cutter_rest - Vector2(0.0, _dragged)
	_box.cut = _dragged / cut_distance
	_arrow.visible = _dragged <= 0.0


## 캐릭터가 반 바퀴 돌며 커졌다가 제 크기로, 위로 올라온다. 뒷면이 보이는 동안에는 그림이 없다.
func _show_prize(progress: float) -> void:
	_prize.visible = progress > 0.0
	var grow: float = clampf(progress / prize_peak, 0.0, 1.0)
	var settle: float = clampf((progress - prize_peak) / (1.0 - prize_peak), 0.0, 1.0)
	var side: float = lerpf(prize_scale.x, prize_scale.y, _ease_out(grow)) if settle <= 0.0 else lerpf(prize_scale.y, 1.0, smoothstep(0.0, 1.0, settle))
	var turn: float = -cos(PI * smoothstep(0.0, 1.0, grow))
	_prize.scale = Vector2(maxf(absf(turn), 0.02), 1.0) * side
	_prize_block.visible = turn > 0.0
	_prize.position = _prize_rest - Vector2(0.0, prize_rise * _ease_out(progress))


func _show_guide(on: bool) -> void:
	_guide.visible = on
	_arrow.visible = on
	_cancel_button.visible = on


func _finish() -> void:
	phase = Phase.CLOSED
	opened.emit()


func _on_cancel_button_pressed() -> void:
	close()
	cancelled.emit()


## span(시작, 끝) 안에서 지난 비율 (0~1).
static func _part(time: float, span: Vector2) -> float:
	return clampf((time - span.x) / maxf(span.y - span.x, 0.001), 0.0, 1.0)


static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)

class_name RevealMotion
extends Node
## 획득 카드가 나타나는 연출 (기획서 8.5장, E75): 카드가 아래에서 부드럽게 떠오르고, 캐릭터가 카드의 제자리로 내려앉아 살짝 눌렸다 펴지고, 이름 · 능력 · 확인 버튼이 차례로 따라 나온다.
## 뽑기는 상자에서 나온 캐릭터(from)가 그 자리 그 크기에서 출발해 날아가 앉고, 그 밖(선택권 · 구매 · 히든)은 카드 위쪽에서 내려온다.
## show_at(시각)이 그 순간의 모습을 모두 정하므로 프레임과 상관없다. finish()를 부르면 바로 마지막 모습.

signal finished

const MOTION: MotionTheme = preload("res://resources/motion.tres")

## 떠오르는 카드, 캐릭터가 앉을 자리, 날아가는 캐릭터, 그 뒤를 차례로 따라 나올 칸들 (gacha_reveal.tscn에서 지정).
@export var card: Control
@export var seat: Control
@export var flyer: CharacterBlockView
@export var followers: Array[Control] = []

var _time: float = 0.0
var _start: Rect2
## 카드가 놓일 자리 (씬에 놓인 높이).
var _card_top: float = 0.0


func _ready() -> void:
	set_process(false)
	_card_top = card.offset_top


## character가 from에서 날아와 앉는다. from이 비었으면 자리 위에서 내려온다.
func play(character: CharacterData, from: Rect2) -> void:
	flyer.show_character(character)
	_start = from
	_time = 0.0
	set_process(true)
	show_at(0.0)


func finish() -> void:
	if not is_processing():
		return
	set_process(false)
	show_at(total_time())
	finished.emit()


func is_playing() -> bool:
	return is_processing()


func total_time() -> float:
	return MOTION.fly_time + MOTION.item_gap * followers.size() + maxf(MOTION.land_time, MOTION.item_time)


func _process(delta: float) -> void:
	_time += delta
	if _time >= total_time():
		finish()
	else:
		show_at(_time)


## time초가 지난 순간의 모습.
func show_at(time: float) -> void:
	var risen: float = KeyframeAnim.bezier(MOTION.rise_curve, clampf(time / MOTION.rise_time, 0.0, 1.0))
	card.modulate.a = clampf(time / MOTION.rise_time * 1.6, 0.0, 1.0)
	card.position.y = _card_top + MOTION.rise_distance * (1.0 - risen)
	_fly(clampf(time / MOTION.fly_time, 0.0, 1.0))
	_land(clampf((time - MOTION.fly_time) / MOTION.land_time, 0.0, 1.0))
	for i: int in followers.size():
		var t: float = clampf((time - MOTION.fly_time - MOTION.item_gap * i) / MOTION.item_time, 0.0, 1.0)
		followers[i].pivot_offset = followers[i].size / 2.0
		followers[i].scale = Vector2.ONE * lerpf(MOTION.item_from, 1.0, KeyframeAnim.bezier(MOTION.window_curve, t))
		followers[i].modulate.a = clampf(t * 2.0, 0.0, 1.0)


## 날아가는 캐릭터: 앉을 자리(움직이는 카드 위)를 따라가며 위로 살짝 휘어 난다.
func _fly(progress: float) -> void:
	flyer.visible = progress < 1.0
	var rest: Rect2 = Rect2(seat.global_position if seat.scale == Vector2.ONE else seat.get_parent_control().global_position + seat.position, seat.size)
	var from: Rect2 = _start if _start.has_area() else \
		Rect2(rest.position - Vector2(0.0, MOTION.drop_height) + rest.size * 0.2, rest.size * 0.6)
	var t: float = KeyframeAnim.bezier(MOTION.fly_curve, progress)
	flyer.size = from.size.lerp(rest.size, t)
	flyer.global_position = from.position.lerp(rest.position, t) - Vector2(0.0, MOTION.fly_arc * sin(progress * PI))
	flyer.modulate.a = 1.0 if _start.has_area() else clampf(progress * 3.0, 0.0, 1.0)


## 앉은 뒤: 눌렸다 펴진다.
func _land(progress: float) -> void:
	seat.visible = not flyer.visible
	seat.pivot_offset = seat.size * Vector2(0.5, 1.0)
	var squash: float = MOTION.land_squash * sin(progress * TAU * 1.25) * pow(1.0 - progress, 1.5)
	seat.scale = Vector2(1.0 + squash, 1.0 - squash)

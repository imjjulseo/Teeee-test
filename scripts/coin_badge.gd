class_name CoinBadge
extends TextureRect
## 블록 오른쪽 위에 붙은 코인: 붙을 때 톡 튀어나오고, 가끔 한 바퀴 돌아 눈에 띈다 (E75). 효과 줄이기면 가만히 있다.

const MOTION: MotionTheme = preload("res://resources/motion.tres")

## 도는 간격과 한 바퀴 시간(초).
@export var spin_every: float = 2.6
@export var spin_time: float = 0.7

var _age: float = 0.0
var _offset: float = 0.0


func show_coin(art: Texture2D, still: bool) -> void:
	if visible == (art != null) and texture == art:
		return
	texture = art
	visible = art != null
	_age = 0.0
	_offset = fposmod(get_global_transform().origin.x * 0.013, spin_every) if is_inside_tree() else 0.0
	scale = Vector2.ONE
	set_process(visible and not still)


func _process(delta: float) -> void:
	_age += delta
	pivot_offset = size / 2.0
	var grown: float = KeyframeAnim.bezier(MOTION.release_curve, clampf(_age / 0.4, 0.0, 1.0))
	var turn: float = clampf(fposmod(_age + _offset, spin_every) / spin_time, 0.0, 1.0)
	scale = Vector2(maxf(absf(cos(turn * PI)), 0.08), 1.0) * grown

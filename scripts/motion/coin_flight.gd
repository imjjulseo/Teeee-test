class_name CoinFlight
extends Control
## 받은 코인이 누른 자리에서 튀어 올라 지갑으로 날아가는 연출 한 번 (기획서 7.2장, E75). 첫 코인이 닿으면 landed, 끝나면 스스로 사라진다.
## 표현일 뿐이라 코인은 이미 들어와 있다. 효과 줄이기면 부르지 않는다.

signal landed

const MOTION: MotionTheme = preload("res://resources/motion.tres")

var _art: Texture2D
var _from: Vector2
var _to: Vector2
var _count: int = 0
var _time: float = 0.0
var _has_landed: bool = false


## parent 위에 띄운다. from · to는 화면 좌표.
static func launch(parent: Node, art: Texture2D, from: Vector2, to: Vector2, coins: int) -> CoinFlight:
	var flight: CoinFlight = CoinFlight.new()
	flight._art = art
	flight._from = from
	flight._to = to
	flight._count = clampi(ceili(coins / 10.0), MOTION.coins_min, MOTION.coins_max)
	flight.top_level = true
	flight.z_index = 20
	flight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(flight)
	return flight


## 날아가는 코인 그림 수.
func coin_count() -> int:
	return _count


func _process(delta: float) -> void:
	_time += delta
	if not _has_landed and _time >= MOTION.coin_fly_time:
		_has_landed = true
		landed.emit()
	if _time >= MOTION.coin_fly_time + MOTION.coin_gap * _count:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i: int in _count:
		var t: float = (_time - MOTION.coin_gap * i) / MOTION.coin_fly_time
		if t <= 0.0 or t >= 1.0:
			continue
		var burst: Vector2 = Vector2.UP.rotated((float(i) / maxi(_count - 1, 1) - 0.5) * 2.4) * MOTION.coin_burst
		var spread: Vector2 = _from + burst * (1.0 - pow(1.0 - minf(t / 0.35, 1.0), 3.0))
		var at: Vector2 = spread.lerp(_to, KeyframeAnim.bezier(MOTION.fly_curve, clampf((t - 0.25) / 0.75, 0.0, 1.0)))
		var side: float = MOTION.coin_size * lerpf(1.0, 0.7, t)
		var turn: float = maxf(absf(cos(t * TAU * 1.5 + i)), 0.15)
		var shown: Vector2 = Vector2(side * turn, side)
		draw_texture_rect(_art, Rect2(at - shown / 2.0, shown), false)

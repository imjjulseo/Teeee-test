class_name LightningEffect
extends CharacterEffect
## 번개 닭 (제우스): 흡수할 때 노랑 블록마다 번개가 꽂히고, 낙뢰 한 번마다 족보 쪽으로 번개가 친다.

const BOLT_TIME: float = 0.15
## 번개가 꺾이는 마디 수와 흔들리는 폭.
const JOINTS: int = 6
const JITTER: float = 26.0

@export var bolt_color: Color = Color("ffb800")
@export var core_color: Color = Color("fff6b0")
@export var glow_color: Color = Color("ffe14d")


class Bolt:
	var from: Vector2
	var to: Vector2
	var age: float = 0.0


var _bolts: Array[Bolt] = []
var _strikes_left: int = 0


func reset() -> void:
	super()
	_bolts.clear()
	_strikes_left = 0


func on_block_blasted(fx: BoardFx, cell: Vector2i, texture: Texture2D, _color: Color, order: int) -> void:
	var wait: float = minf(order * 0.014, 0.5)
	_strike(fx, fx.at(cell), wait)
	fx.eat_block(cell, texture, fx.here() + Vector2(0, -20), 0.24, wait + 0.05)


func follow(fx: BoardFx, delta: float) -> void:
	super(fx, delta)
	for i: int in range(_bolts.size() - 1, -1, -1):
		_bolts[i].age += delta
		if _bolts[i].age > BOLT_TIME:
			_bolts.remove_at(i)
	var zeus: ZeusAbility = fx.ability as ZeusAbility
	var left: int = zeus.strikes_left if zeus.active else 0
	if left < _strikes_left:
		_strike(fx, Vector2(fx.rng.randf_range(0.2, 0.8) * fx.extent(), -190.0), 0.0)
	_strikes_left = left


func draw_front(fx: BoardFx, canvas: CanvasItem) -> void:
	super(fx, canvas)
	for bolt: Bolt in _bolts:
		if bolt.age >= 0.0:
			_draw_bolt(fx, canvas, bolt)


func _strike(fx: BoardFx, to: Vector2, delay: float) -> void:
	var bolt: Bolt = Bolt.new()
	bolt.from = fx.here() + Vector2(0, -70)
	bolt.to = to
	bolt.age = -delay
	_bolts.append(bolt)


func _draw_bolt(fx: BoardFx, canvas: CanvasItem, bolt: Bolt) -> void:
	var points: PackedVector2Array = PackedVector2Array([bolt.from])
	var side: Vector2 = (bolt.to - bolt.from).orthogonal().normalized()
	for i: int in range(1, JOINTS):
		points.append(bolt.from.lerp(bolt.to, float(i) / JOINTS) + side * fx.rng.randf_range(-JITTER, JITTER))
	points.append(bolt.to)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_polyline(points, bolt_color, 17.0)
	canvas.draw_polyline(points, core_color, 7.0)
	fx.stamp(canvas, FxBits.Kind.GLOW, bolt.to, 170.0, glow_color)

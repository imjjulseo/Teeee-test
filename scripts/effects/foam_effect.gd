class_name FoamEffect
extends CharacterEffect
## 콜라 로켓 (축제꾼): 피버 동안 거품이 아래에서 차오르고(스택만큼), 끝나면 한꺼번에 솟구친다.

@export var foam_color: Color = Color(1.0, 0.95, 0.84, 0.24)
@export var bubble_interval: float = 0.09
## 스택 하나에 거품이 차오르는 높이 (칸)와 더 오르지 않는 스택 수.
@export var rise_per_stack: float = 0.42
@export var full_stacks: int = 10

var _stacks: int = 0
var _bubble_wait: float = 0.0


func reset() -> void:
	super()
	_stacks = 0


func follow(fx: BoardFx, delta: float) -> void:
	super(fx, delta)
	var on: bool = timer_left(fx) >= 0.0
	_stacks = (fx.ability as FeverAbility).stacks if on else 0
	_bubble_wait -= delta
	if on and _bubble_wait <= 0.0:
		_bubble_wait = bubble_interval
		var bubble: FxBits.Bit = fx.bit(FxBits.Kind.BUBBLE, Vector2(fx.rng.randf() * fx.extent(), fx.extent() + 10.0), 1.3, 18.0,
			fx.rng.randf_range(34.0, 62.0), Color(1, 1, 1, 0.85))
		bubble.velocity = Vector2(fx.rng.randf_range(-30, 30), fx.rng.randf_range(-620, -340))


func on_timer_end(fx: BoardFx) -> void:
	super(fx)
	fx.toss(FxBits.Kind.BUBBLE, Vector2(fx.extent() / 2.0, fx.extent() * 0.8), 26, 1000.0, 84.0, Color.WHITE, 1.0, 1300.0, 1.2)


func draw_back(fx: BoardFx) -> void:
	super(fx)
	if timer_left(fx) < 0.0:
		return
	var wide: float = fx.extent()
	var top: float = wide + 10.0 - mini(_stacks, full_stacks) * fx.step() * rise_per_stack
	fx.draw_rect(Rect2(0.0, top, wide, maxf(wide - top, 0.0)), foam_color)
	for i: int in 15:
		fx.stamp(fx, FxBits.Kind.BUBBLE, Vector2(i * wide / 14.0, top + 6.0 * sin(fx.time * 4.0 + i * 1.9)), 66.0 + 14.0 * sin(i * 2.3),
			Color(1, 1, 1, 0.95 if _stacks == 0 else 0.62))
	for i: int in 11:
		fx.stamp(fx, FxBits.Kind.BUBBLE, Vector2(i * wide / 10.0, wide + 22.0 + 5.0 * sin(fx.time * 3.0 + i * 2.7)), 92.0 + 16.0 * sin(i * 2.9 + 1.0))

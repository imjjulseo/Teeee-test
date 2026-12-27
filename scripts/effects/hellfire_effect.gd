class_name HellfireEffect
extends CharacterEffect
## 불닭 불사조 (뱀파이어): 핵매운맛 동안 판 아래에서 불길이 치솟고 불티가 날린다.

@export var ember_interval: float = 0.07
@export var ember_color: Color = Color("ffb13b")

var _ember_wait: float = 0.0


func follow(fx: BoardFx, delta: float) -> void:
	super(fx, delta)
	_ember_wait -= delta
	if timer_left(fx) < 0.0 or _ember_wait > 0.0:
		return
	_ember_wait = ember_interval
	var ember: FxBits.Bit = fx.bit(FxBits.Kind.CRUMB, Vector2(fx.rng.randf() * fx.extent(), fx.extent()), 1.0, 20.0, 5.0, ember_color, 0.0, true)
	ember.velocity = Vector2(fx.rng.randf_range(-60, 60), fx.rng.randf_range(-760, -380))


func draw_back(fx: BoardFx) -> void:
	super(fx)
	if timer_left(fx) < 0.0:
		return
	for i: int in fx.board.size + 1:
		fx.stamp(fx, FxBits.FLAMES[(int(fx.time * 10.0) + i * 2) % 3], Vector2(i * fx.step() - 4.0, fx.extent() + 16.0), 96.0 + 12.0 * sin(fx.time * 8.0 + i * 1.7))

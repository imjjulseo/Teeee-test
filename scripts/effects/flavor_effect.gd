class_name FlavorEffect
extends CharacterEffect
## 문방구 슬러시 (현상금 사냥꾼): 오늘의 맛(현상금 색)으로 테두리를 두르고, 그 색 블록이 반짝인다.

@export var twinkle_interval: float = 0.16

var _twinkle_wait: float = 0.0


func on_ability(fx: BoardFx, _from: Vector2i) -> void:
	var flavor: Color = timer_color(fx).lightened(0.35)
	fx.ring(fx.here(), 340.0, flavor)
	fx.toss(FxBits.Kind.SNOW, fx.here(), 9, 430.0, 46.0, flavor)


func follow(fx: BoardFx, delta: float) -> void:
	super(fx, delta)
	_twinkle_wait -= delta
	if _twinkle_wait > 0.0:
		return
	_twinkle_wait = twinkle_interval
	var cell: Vector2i = Vector2i(fx.rng.randi_range(0, fx.board.size - 1), fx.rng.randi_range(0, fx.board.size - 1))
	if fx.board.get_cell_type(cell) == Board.CellType.COLOR_BLOCK and fx.board.get_color(cell) == (fx.ability as BountyAbility).bounty_color:
		fx.bit(FxBits.Kind.SNOW, fx.at(cell) + Vector2(fx.rng.randf_range(-24, 24), fx.rng.randf_range(-24, 24)), 0.6, 8.0, 40.0)


func timer_color(fx: BoardFx) -> Color:
	return fx.theme_data.color_for((fx.ability as BountyAbility).bounty_color) if fx.ability is BountyAbility else Color.WHITE

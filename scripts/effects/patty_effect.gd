class_name PattyEffect
extends CharacterEffect
## 게살버거 (건축가): 패티가 판 위 족보 쪽으로 날아가 얹힌다.

@export var patties: int = 2
@export var patty_size: float = 92.0


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	for i: int in patties:
		fx.fly(FxBits.Kind.PATTY, fx.here() + Vector2(0, -40), Vector2(fx.extent() / 2.0, -210.0), 0.5, patty_size, 40.0, Color.WHITE, 0.12 + i * 0.14).spin = 6.0

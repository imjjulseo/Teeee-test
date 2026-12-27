class_name DashEffect
extends CharacterEffect
## 철가방 오토바이 (레이서): 같은 쪽으로 이어 달릴수록 바람이 세지고 먼지가 남는다.

@export var wind_from_streak: int = 2
@export var full_streak: float = 6.0


func on_moved(fx: BoardFx, from: Vector2i, to: Vector2i) -> void:
	if fx.ability is RacerAbility and (fx.ability as RacerAbility).streak >= wind_from_streak:
		var dust: FxBits.Bit = fx.bit(FxBits.Kind.POOF, fx.at(from) + Vector2(0, 34), 0.3, 26.0, 60.0, Color(1, 1, 1, 0.7))
		dust.velocity = -Vector2(to - from).limit_length(1.0) * 90.0


func draw_back(fx: BoardFx) -> void:
	super(fx)
	var racer: RacerAbility = fx.ability as RacerAbility
	if racer.streak >= wind_from_streak:
		_draw_wind(fx, Vector2(racer.direction), minf(racer.streak / full_streak, 1.0))

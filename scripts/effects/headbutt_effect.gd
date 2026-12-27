class_name HeadbuttEffect
extends CharacterEffect
## 절구 (파키케팔로사우르스): 돌진하는 동안 바람과 먼지, 쿵덕 하면 판이 흔들린다.


func on_moved(fx: BoardFx, from: Vector2i, _to: Vector2i) -> void:
	if fx.ability is PachyAbility and (fx.ability as PachyAbility).dashing:
		fx.bit(FxBits.Kind.POOF, fx.at(from), 0.28, 40.0, 84.0, Color(1, 1, 1, 0.8))


func draw_back(fx: BoardFx) -> void:
	super(fx)
	var pachy: PachyAbility = fx.ability as PachyAbility
	if pachy.dashing:
		_draw_wind(fx, Vector2(pachy.hold_dir), minf(0.4 + pachy.steps * 0.2, 1.0))

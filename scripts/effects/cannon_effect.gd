class_name CannonEffect
extends CharacterEffect
## 타코야키 전함 (마탄): 이동한 자리에서 타코야키를 쏘아 터뜨리고, 남은 알이 둘레를 돈다.

var _fired_from: Vector2i = Vector2i.ZERO


func on_moved(_fx: BoardFx, from: Vector2i, _to: Vector2i) -> void:
	_fired_from = from


func on_block_blasted(fx: BoardFx, cell: Vector2i, texture: Texture2D, _color: Color, _order: int) -> void:
	fx.break_block(cell, texture, 0.16, 0.06)
	fx.fly(FxBits.Kind.TAKO, fx.at(_fired_from), fx.at(cell), 0.08, 62.0, 0.0).spin = 14.0
	fx.bit(FxBits.Kind.POOF, fx.at(cell), 0.34, 40.0, 150.0, Color.WHITE, 0.07, true)
	fx.ring(fx.at(cell), 240.0, Color("ffb35c"), 0.32, 0.07)


func orbit_count(fx: BoardFx) -> int:
	var madan: MadanAbility = fx.ability as MadanAbility
	return madan.shots - madan.shots_used if madan.armed else 0

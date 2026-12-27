class_name VanishEffect
extends CharacterEffect
## 돈두르마 카트 (떠돌이): 있던 자리에서 펑 사라져 아이스크림이 날아간 자리에 나타난다.


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	fx.bit(FxBits.Kind.POOF, fx.at(from), 0.45, 70.0, 150.0, Color.WHITE, 0.0, true)
	fx.bit(FxBits.Kind.POOF, fx.here(), 0.4, 150.0, 60.0, Color.WHITE, 0.16, true).fade = 0.5
	for i: int in 3:  # 잔상처럼 뒤따르는 아이스크림
		fx.fly(FxBits.Kind.CONE, fx.at(from), fx.here(), 0.34, 70.0 - i * 14.0, 150.0, Color(1, 1, 1, 1.0 - i * 0.25), i * 0.05).spin = 10.0

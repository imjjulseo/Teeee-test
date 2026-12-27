class_name DonutWrapEffect
extends CharacterEffect
## 도넛 가게 (항해사): 벽으로 굴러 나간 도넛이 반대편에서 굴러 들어온다.

@export var donut_size: float = 76.0


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	var cell: Vector2i = fx.board.player_pos
	for dir: Vector2i in Board.DIRECTIONS:
		if fx.board.is_inside(cell + dir):
			continue
		fx.fly(FxBits.Kind.DONUT, fx.here(), fx.here() + Vector2(dir) * 150.0, 0.34, donut_size, 0.0).spin = 9.0
		var other: Vector2 = fx.at(fx.board.step_from(cell, dir))
		fx.fly(FxBits.Kind.DONUT, other - Vector2(dir) * 100.0, other + Vector2(dir) * 170.0, 0.5, donut_size, 20.0, Color.WHITE, 0.26).spin = 9.0

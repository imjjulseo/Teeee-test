class_name PlateWrapEffect
extends CharacterEffect
## 회전초밥 (항해사): 벽 너머로 나간 초밥 접시가 레일을 돌아 반대편에서 들어온다.

@export var plate_size: float = 84.0


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	var cell: Vector2i = fx.board.player_pos
	for dir: Vector2i in Board.DIRECTIONS:
		if fx.board.is_inside(cell + dir):
			continue
		fx.fly(FxBits.Kind.SUSHI, fx.here(), fx.here() + Vector2(dir) * 150.0, 0.34, plate_size, 0.0)
		var other: Vector2 = fx.at(fx.board.step_from(cell, dir))
		fx.fly(FxBits.Kind.SUSHI, other - Vector2(dir) * 100.0, other + Vector2(dir) * 170.0, 0.5, plate_size, 0.0, Color.WHITE, 0.26)

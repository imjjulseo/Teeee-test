class_name WallSlapEffect
extends CharacterEffect
## 탄두르 화덕 (벽 타는 자): 벽 쪽으로 난을 철썩 붙이고, 벽을 따라 불꽃이 오른다.

@export var naan_size: float = 104.0
## 벽을 따라 오르는 불꽃 수 (홀수)와 크기.
@export var flames: int = 3
@export var flame_size: float = 72.0


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	for dir: Vector2i in Board.DIRECTIONS:
		if fx.board.is_inside(fx.board.player_pos + dir):
			continue
		var wall: Vector2 = fx.here() + Vector2(dir) * 58.0
		var naan: FxBits.Bit = fx.bit(FxBits.Kind.NAAN, fx.here(), 0.62, 60.0, naan_size, Color.WHITE, 0.0, true)
		naan.to = wall
		naan.fade = 0.8
		naan.rotation = Vector2(dir).angle() + PI / 2.0
		var side: Vector2 = Vector2(-dir.y, dir.x)
		for i: int in flames:
			var away: int = i - flames / 2
			fx.bit(FxBits.FLAMES[i % 3], wall + side * away * 58.0 - Vector2(dir) * 8.0, 0.5, 40.0, flame_size, Color.WHITE,
				0.1 + absi(away) * 0.05, true).fade = 0.7

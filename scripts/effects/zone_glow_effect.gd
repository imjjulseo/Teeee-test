class_name ZoneGlowEffect
extends CharacterEffect
## 구절판 (탐험가): 방금 쓴 아홉 칸이 캐릭터에서 가까운 칸부터 반짝인다.

## 능력이 구역을 치운 뒤에도 어디였는지 알도록 기억한다.
var _zone: Rect2i = Rect2i()


func reset() -> void:
	super()
	_zone = Rect2i()


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	for x: int in range(_zone.position.x, _zone.end.x):
		for y: int in range(_zone.position.y, _zone.end.y):
			var cell: Vector2i = Vector2i(x, y)
			var delay: float = Vector2(cell - fx.board.player_pos).length() * 0.05
			fx.bit(FxBits.Kind.GLOW, fx.at(cell), 0.5, 60.0, 170.0, Color(1, 1, 1, 0.6), delay)
			fx.bit(FxBits.Kind.SPARK, fx.at(cell), 0.4, 20.0, 70.0, Color.WHITE, delay, true)


func follow(fx: BoardFx, delta: float) -> void:
	super(fx, delta)
	var explorer: ExplorerAbility = fx.ability as ExplorerAbility
	if explorer.has_zone():
		_zone = explorer.zone

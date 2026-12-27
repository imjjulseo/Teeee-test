class_name WokFireEffect
extends CharacterEffect
## 짬뽕 용 (방화광): 불붙은(빨강) 칸마다 불꽃이 타오르고, 육수를 부으면 김을 내며 꺼진다.

@export var flame_size: float = 92.0
@export var spark_color: Color = Color("ffb13b")
@export var broth_color: Color = Color("6fb8ff")


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	for i: int in 6:
		fx.bit(FxBits.FLAMES[i % 3], fx.here() + Vector2.from_angle(TAU * i / 6.0) * 74.0, 0.45, 40.0, 96.0, Color.WHITE, i * 0.02).fade = 0.6


func on_cells_changed(fx: BoardFx, cells: Array[Vector2i], redraw: Callable) -> void:
	for i: int in cells.size():
		redraw.call(cells[i])
		fx.pop(cells[i])
		var center: Vector2 = fx.at(cells[i])
		if _burns(fx, cells[i]):
			fx.bit(FxBits.Kind.GLOW, center, 0.4, 80.0, 190.0, Color("ff8a2a"))
			fx.toss(FxBits.Kind.CRUMB, center, 5, 300.0, 16.0, spark_color, 0.5, 300.0, 0.8)
		else:
			fx.fly(FxBits.Kind.DROP, fx.here() + Vector2(0, -60), center, 0.24, 62.0, 90.0, broth_color, i * 0.015)
			fx.bit(FxBits.Kind.PUFF, center + Vector2(0, -10), 0.75, 50.0, 120.0, Color.WHITE, 0.2 + i * 0.015, true).velocity = Vector2(0, -110)


func draw_back(fx: BoardFx) -> void:
	super(fx)
	for cell: Vector2i in fx.board.positions_of_type(Board.CellType.COLOR_BLOCK):
		if _burns(fx, cell):
			var shift: int = cell.x * 7 + cell.y * 3  # 칸마다 다르게 일렁인다
			fx.stamp(fx, FxBits.FLAMES[(int(fx.time * 9.0) + shift) % 3], fx.at(cell) + Vector2(0, -16), flame_size + 6.0 * sin(fx.time * 11.0 + shift), Color(1, 1, 1, 0.94))


func _burns(fx: BoardFx, cell: Vector2i) -> bool:
	return fx.board.get_color(cell) == (fx.ability as ArsonAbility).fire_color

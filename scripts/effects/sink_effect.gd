class_name SinkEffect
extends CharacterEffect
## 버블티 (포세이돈): 파랑 블록이 펄처럼 위에서 아래로 가라앉고, 나머지는 제자리에서 튀어나온다.


func on_cells_changed(fx: BoardFx, cells: Array[Vector2i], redraw: Callable) -> void:
	for cell: Vector2i in cells:
		redraw.call(cell)
		if fx.board.get_color(cell) == (fx.ability as PoseidonAbility).sink_color:
			fx.drop(cell, (cell.y + 1) * fx.step() * 0.75, (fx.board.size - 1 - cell.y) * 0.022 + cell.x * 0.012)
		else:
			fx.pop(cell, fx.rng.randf() * 0.12)

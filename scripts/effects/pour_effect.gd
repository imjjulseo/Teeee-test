class_name PourEffect
extends CharacterEffect
## 에스프레소 머신 (연금술사): 커피 방울이 바뀔 칸으로 날아가고, 닿는 순간 그 칸이 새 색으로 튀어나온다.

@export var coffee_color: Color = Color("7a4326")
## 칸마다 날아가는 방울 수와 크기, 칸 사이 간격(초).
@export var drops: int = 2
@export var drop_size: float = 46.0
@export var cell_delay: float = 0.045
@export var splash: int = 4


func on_cells_changed(fx: BoardFx, cells: Array[Vector2i], redraw: Callable) -> void:
	for i: int in cells.size():
		var cell: Vector2i = cells[i]
		var wait: float = 0.1 + i * cell_delay
		for k: int in drops:
			fx.fly(FxBits.Kind.DROP, fx.here() + Vector2(0, -30), fx.at(cell), 0.3, drop_size - k * 12.0, 110.0, coffee_color, wait + k * 0.03)
		fx.later(wait + 0.27, _land.bind(fx, cell, redraw))


func _land(fx: BoardFx, cell: Vector2i, redraw: Callable) -> void:
	redraw.call(cell)
	fx.pop(cell)
	fx.toss(FxBits.Kind.DROP, fx.at(cell), splash, 330.0, 28.0, coffee_color, 0.45, 1400.0, 0.7)

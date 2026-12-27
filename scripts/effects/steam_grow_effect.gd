class_name SteamGrowEffect
extends CharacterEffect
## 밥솥 (정원사): 취사가 끝나 익은 칸마다 김이 오른다.

## 한 번에 이만큼 이상 다 자랐을 때만 (저절로 하나씩 자란 칸은 조용히).
@export var min_cells: int = 2
@export var steam_size: float = 84.0


func on_cells_grown(fx: BoardFx, cells: Array[Vector2i]) -> void:
	if cells.size() < min_cells:
		return
	for cell: Vector2i in cells:
		var delay: float = Vector2(cell - fx.board.player_pos).length() * 0.02
		var steam: FxBits.Bit = fx.bit(FxBits.Kind.PUFF, fx.at(cell) + Vector2(0, -16), 0.7, 40.0, steam_size, Color.WHITE, delay, true)
		steam.velocity = Vector2(0, -110)

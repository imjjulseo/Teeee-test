class_name FortuneEffect
extends CharacterEffect
## 포춘쿠키 (예지안): 예언으로 맞춘 칸마다 네 잎 클로버가 떠오른다.


func on_block_blasted(fx: BoardFx, cell: Vector2i, texture: Texture2D, _color: Color, order: int) -> void:
	fx.break_block(cell, texture, 0.2, order * 0.012)
	fx.bit(FxBits.Kind.CLOVER, fx.at(cell), 0.6, 40.0, 92.0, Color.WHITE, order * 0.012, true).velocity = Vector2(0, -90)

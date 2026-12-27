class_name PopcornEffect
extends CharacterEffect
## 뻥튀기 대포 (폭파범): 이어진 블록이 차례로 뻥 터져 튀밥이 되고, 장전된 동안 튀밥이 둘레를 돈다.

@export var popcorn_per_block: int = 3
@export var orbit_per_charge: int = 3


func on_block_blasted(fx: BoardFx, cell: Vector2i, texture: Texture2D, _color: Color, _order: int) -> void:
	fx.break_block(cell, texture, 0.16)
	fx.toss(FxBits.Kind.POPCORN, fx.at(cell), popcorn_per_block, 460.0, 58.0, Color.WHITE, 0.7, 1500.0, 0.9)
	fx.bit(FxBits.Kind.PUFF, fx.at(cell), 0.32, 50.0, 128.0, Color(1, 1, 1, 0.8))


func orbit_count(fx: BoardFx) -> int:
	return orbit_per_charge * (fx.ability as BomberAbility).charges

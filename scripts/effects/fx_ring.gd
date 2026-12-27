class_name FxRing
extends FxBurst
## 퍼지는 고리.

@export var size: float = 300.0
@export var life: float = 0.4


func play(fx: BoardFx, center: Vector2) -> void:
	fx.ring(center + offset, size, color, life, delay)

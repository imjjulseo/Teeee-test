class_name FxToss
extends FxBurst
## 사방으로 튀는 조각들.

@export var kind: FxBits.Kind = FxBits.Kind.PUFF
@export var count: int = 6
@export var speed: float = 300.0
@export var size: float = 50.0
@export var life: float = 0.6
## 음수면 떠오른다 (김).
@export var gravity: float = 900.0
## 위로 쏠리는 정도 (0 = 사방 고르게).
@export var up: float = 0.4
@export var front: bool = true


func play(fx: BoardFx, center: Vector2) -> void:
	fx.toss(kind, center + offset, count, speed, size, color, life, gravity, up, front, delay)

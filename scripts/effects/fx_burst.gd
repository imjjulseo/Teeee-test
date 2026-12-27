class_name FxBurst
extends Resource
## 이펙트 데이터 한 줄: 캐릭터 자리에서 한 번 터지는 것 (고리 FxRing, 튀는 조각 FxToss). CharacterEffect가 순서대로 틀어 준다.

## 캐릭터 칸 가운데에서 떨어진 자리(px), 늦게 시작하는 시간(초).
@export var offset: Vector2 = Vector2.ZERO
@export var delay: float = 0.0
@export var color: Color = Color.WHITE


## center(캐릭터 자리)에서 터뜨린다. 하위 클래스가 덮어쓴다.
func play(_fx: BoardFx, _center: Vector2) -> void:
	pass

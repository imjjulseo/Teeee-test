class_name PuzzlePager
extends SwipePager
## 퍼즐 선택의 좌우로 넘기는 판 카드 줄 (기획서 8.1장, E61): 넣은 카드를 한 장씩 옆으로 늘어놓는다. 넘기는 동작은 SwipePager.

## 카드 사이 간격(px).
@export var gap: float = 40.0


func _place_pages() -> void:
	for i: int in get_child_count():
		var card: Control = get_child(i) as Control
		var offset: float = (float(i) - _position) * (size.x + gap)
		card.visible = absf(offset) < size.x + gap
		card.position = Vector2(offset, 0.0)
		card.size = size

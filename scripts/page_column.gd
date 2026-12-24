class_name PageColumn
extends MarginContainer
## 화면 가운데의 세로 단: 안쪽 너비가 max_width를 넘지 않게 좌우 여백을 정한다 (폰은 디자인 여백 side_margin 그대로,
## 태블릿·웹처럼 넓은 화면은 max_width까지만 넓어지고 가운데에 놓인다, E61). 위·아래 여백은 씬에서 정한다.

@export var max_width: float = 1180.0
@export var side_margin: float = 47.0


func _ready() -> void:
	resized.connect(fit)
	fit()


## 지금 너비에 맞춰 좌우 여백을 정한다.
func fit() -> void:
	var margin: int = roundi(maxf(side_margin, (size.x - max_width) / 2.0))
	add_theme_constant_override("margin_left", margin)
	add_theme_constant_override("margin_right", margin)

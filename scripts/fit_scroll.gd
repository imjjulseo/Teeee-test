class_name FitScroll
extends ScrollContainer
## 창 안의 스크롤: 내용이 다 들어가면 창이 내용만큼만 커지고, 화면보다 길면 창은 화면 안에 머물고 안에서 스크롤한다 (설정 창, E61).

## 창이 놓이는 자리 (이 안을 넘지 않는다. 위아래 여백이 있는 MarginContainer면 여백을 뺀다).
@export var bounds: Control
## 크기가 정해지는 창 (스크롤을 뺀 나머지 높이를 잰다).
@export var frame: Control


func _ready() -> void:
	bounds.resized.connect(fit)
	for child: Node in get_children():
		if child is Control:
			(child as Control).minimum_size_changed.connect(fit)
	fit()


## 지금 내용과 자리에 맞춰 높이를 정한다.
func fit() -> void:
	var content: float = 0.0
	for child: Node in get_children():
		if child is Control and (child as Control).visible:
			content = maxf(content, (child as Control).get_combined_minimum_size().y)
	var room: float = bounds.size.y - bounds.get_theme_constant(&"margin_top") - bounds.get_theme_constant(&"margin_bottom")
	var rest: float = frame.get_combined_minimum_size().y - custom_minimum_size.y
	custom_minimum_size.y = maxf(minf(content, room - rest), 0.0)

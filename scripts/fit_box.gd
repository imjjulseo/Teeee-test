class_name FitBox
extends Control
## 고정 크기로 짠 그림(첫 번째 자식)을 자리에 맞게 통째로 줄이거나 늘려 가운데에 둔다 (뽑기 상자, E71).

@export var design_size: Vector2 = Vector2(1080, 2090)
@export var max_scale: float = 1.0


func _ready() -> void:
	resized.connect(_fit)
	_fit()


## 그림에 곱해진 배율 (화면 px을 그림 px로 바꿀 때 나눈다).
func fit_scale() -> float:
	return minf(minf(size.x / design_size.x, size.y / design_size.y), max_scale)


func _fit() -> void:
	var canvas: Control = get_child(0) as Control
	var ratio: float = maxf(fit_scale(), 0.01)
	canvas.size = design_size
	canvas.scale = Vector2.ONE * ratio
	canvas.position = (size - design_size * ratio) / 2.0

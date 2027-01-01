class_name DishServe
extends Node2D
## 완성 요리 (주방 컨셉, E65): 족보를 완성하면 그 칸 수만큼 요리가 캐릭터 위로 줄지어 솟았다가 사라진다. 다 끝나면 스스로 없어진다.
## 부모(판 칸들)의 좌표를 쓴다. 수치는 BoardTheme Kitchen 그룹.

## 캐릭터보다 앞에 그린다.
const LAYER: int = 8


## from = 요리가 나오는 자리, top = 줄이 멈추는 높이(y), extent = 판 너비(줄이 판 밖으로 나가지 않게, 0이면 제한 없음), delay = 여러 족보를 함께 완성했을 때의 늦춤(초).
func serve(texture: Texture2D, count: int, from: Vector2, top: float, extent: float, theme_data: BoardTheme, delay: float = 0.0) -> void:
	z_index = LAYER
	var gap: float = theme_data.dish_gap
	var half: float = (count - 1) * gap / 2.0
	var margin: float = theme_data.dish_scale * texture.get_width() / 2.0
	var middle: float = from.x if extent <= 0.0 else clampf(from.x, half + margin, maxf(half + margin, extent - half - margin))
	for i: int in count:
		var side: float = i - (count - 1) / 2.0
		var dish: Sprite2D = Sprite2D.new()
		dish.texture = texture
		dish.position = from
		dish.scale = Vector2.ONE * theme_data.dish_scale * 0.3
		dish.rotation_degrees = side * 8.0
		add_child(dish)
		_toss_up(dish, Vector2(middle + side * gap, top + absf(side) * 10.0), theme_data, delay + 0.05 + i * 0.045)
	var life: Tween = create_tween()
	life.tween_interval(delay + theme_data.dish_hold + 0.4)
	life.tween_callback(queue_free)


func _toss_up(dish: Sprite2D, to: Vector2, theme_data: BoardTheme, wait: float) -> void:
	var tween: Tween = dish.create_tween().set_parallel()
	tween.tween_property(dish, "position", to, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	tween.tween_property(dish, "scale", Vector2.ONE * theme_data.dish_scale, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	tween.tween_property(dish, "position:y", to.y - 26.0, 0.16).set_delay(theme_data.dish_hold)
	tween.tween_property(dish, "modulate:a", 0.0, 0.16).set_delay(theme_data.dish_hold)

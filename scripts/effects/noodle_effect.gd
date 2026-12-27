class_name NoodleEffect
extends CharacterEffect
## 파스타 기계 (수선사): 지나온 길을 따라 면이 이어지고, 안쪽 블록은 면에 감겨 빨려 온다.

@export var noodle_color: Color = Color("ffdf8a")
@export var shine_color: Color = Color("fff5d0")
@export var noodle_width: float = 18.0


func on_block_blasted(fx: BoardFx, cell: Vector2i, texture: Texture2D, _color: Color, order: int) -> void:
	fx.eat_block(cell, texture, fx.here(), 0.26, 0.02 * order)
	fx.bit(FxBits.Kind.NOODLE, fx.at(cell), 0.3, 104.0, 40.0, Color.WHITE, 0.0, true)


func draw_back(fx: BoardFx) -> void:
	super(fx)
	var sewer: SewerAbility = fx.ability as SewerAbility
	if sewer.armed and not sewer.path.is_empty():
		_draw_noodle(fx, sewer.path)


func _draw_noodle(fx: BoardFx, path: Array[Vector2i]) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in path.size():
		var to: Vector2 = fx.at(path[i])
		if i > 0:
			var from: Vector2 = fx.at(path[i - 1])
			var side: Vector2 = (to - from).orthogonal().normalized()
			for k: int in range(1, 12):  # 칸 사이를 살짝 물결치게
				var t: float = k / 12.0
				points.append(from.lerp(to, t) + side * 6.0 * sin(t * PI) * sin(t * TAU + fx.time * 5.0))
		points.append(to)
	if points.size() > 1:
		fx.draw_polyline(points, INK, noodle_width * 1.5, true)
		fx.draw_polyline(points, noodle_color, noodle_width, true)
		fx.draw_polyline(points, shine_color, noodle_width * 0.28)
	fx.stamp(fx, FxBits.Kind.NOODLE, fx.at(path[0]), 88.0 + 6.0 * sin(fx.time * 6.0))

class_name MixEffect
extends CharacterEffect
## 돌솥비빔밥 (조커): 네 색 고명이 소용돌이치며 비벼지고, 남은 와일드만큼 재료 블록이 둘레를 돈다.

@export var toppings: int = 9


func on_ability(fx: BoardFx, from: Vector2i) -> void:
	super(fx, from)
	for i: int in toppings:
		var angle: float = TAU * i / toppings
		var topping: FxBits.Bit = fx.fly(FxBits.Kind.CRUMB, fx.here() + Vector2.from_angle(angle) * 170.0, fx.here() + Vector2.from_angle(angle + 2.2) * 16.0,
			0.42, 34.0, 0.0, fx.theme_data.color_for(i % 4), i * 0.012)
		topping.spin = 7.0


func orbit_count(fx: BoardFx) -> int:
	return (fx.ability as WildAbility).charges


func draw_orbit_item(fx: BoardFx, canvas: CanvasItem, index: int, center: Vector2, size: float) -> void:
	var side: float = size * 0.84
	canvas.draw_set_transform(center, 0.0, Vector2.ONE)
	canvas.draw_texture_rect(fx.theme_data.block_art((index * 2 + 1) % 4), Rect2(-side / 2.0, -side / 2.0, side, side), false)

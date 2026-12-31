class_name BoxBurst
extends Control
## 상자가 열릴 때 가운데에서 튀어나와 흩어지는 네모 조각들 (피그마 모션 08B, E71). progress(0~1)만 바꾸면 그 순간을 그린다.

## 조각마다: 날아가는 방향(도), 거리(px), 한 변(px), 도는 각도(도), 색 토큰.
const PIECES: Array[Array] = [
	[-90, 620, 34, 120, &"block_yellow"], [-68, 540, 26, -90, &"block_red"], [-112, 560, 30, 80, &"block_blue"], [-46, 600, 22, 140, &"block_green"],
	[-134, 610, 24, -120, &"text_strip"], [-24, 480, 32, 60, &"block_yellow"], [-156, 500, 28, -70, &"block_green"], [-4, 440, 20, 100, &"block_blue"],
	[-176, 430, 38, -50, &"block_red"], [18, 460, 26, 150, &"text_strip"], [162, 470, 22, -140, &"block_yellow"], [44, 520, 30, 90, &"block_red"],
	[136, 530, 34, -100, &"block_blue"], [80, 380, 24, 110, &"block_green"],
]

## 떨어지는 정도 (px).
@export var gravity: float = 260.0

var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()


func _draw() -> void:
	if progress <= 0.0 or progress >= 1.0:
		return
	var reach: float = 1.0 - pow(1.0 - progress, 2.4)
	var alpha: float = clampf((1.0 - progress) / 0.35, 0.0, 1.0)
	for piece: Array in PIECES:
		var direction: Vector2 = Vector2.from_angle(deg_to_rad(piece[0]))
		var spot: Vector2 = size / 2.0 + direction * float(piece[1]) * reach + Vector2(0, gravity * progress * progress)
		draw_set_transform(spot, deg_to_rad(float(piece[3]) * progress))
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(get_theme_color(piece[4], DesignTokens.THEME_TYPE), alpha)
		var side: float = piece[2]
		box.set_corner_radius_all(roundi(side * 0.16))
		draw_style_box(box, Rect2(Vector2.ONE * -side / 2.0, Vector2.ONE * side))
	draw_set_transform(Vector2.ZERO)

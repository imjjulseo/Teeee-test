class_name VendingEffect
extends CharacterEffect
## 음료 자판기 (묘수꾼): 쉬는 시간 동안 머리 위에 남은 음료(= 남은 수)가 칸으로 떠 있다. 한 수마다 하나씩 꺼지고, 매치하면 다시 가득 찬다.
## 판의 블록을 가리지 않도록 자기 칸 위쪽에만 그린다.

@export var full_color: Color = Color(1.0, 0.82, 0.25, 1)
@export var spent_color: Color = Color(1, 1, 1, 0.2)
@export var plate_color: Color = Color(0.17, 0.13, 0.22, 0.94)
## 판(짙은 바탕) 크기와 칸 사이 간격 (칸 크기 비율), 머리에서 떨어진 거리(px).
@export var plate_size: Vector2 = Vector2(1.16, 0.2)
@export var gap: float = 0.03
@export var rise: float = 6.0

var _shape: StyleBoxFlat = StyleBoxFlat.new()


func draw_front(fx: BoardFx, canvas: CanvasItem) -> void:
	super(fx, canvas)
	var runner: RunnerAbility = fx.ability as RunnerAbility
	var actor: CharacterActor = fx.actor()
	if not runner.active or actor == null:
		return
	var size: Vector2 = plate_size * fx.step()
	var foot: Vector2 = fx.to_local(actor.global_position)  # 미끄러지는 동안에도 머리 위에 붙어 있다
	var plate: Rect2 = Rect2(foot - Vector2(size.x / 2.0, actor.height() + rise + size.y), size)
	_fill(canvas, plate, plate_color, size.y * 0.4)
	var space: float = gap * fx.step()
	var inner: Rect2 = plate.grow(-space * 1.6)
	var width: float = (inner.size.x + space) / runner.moves - space
	for i: int in runner.moves:
		var pip: Rect2 = Rect2(inner.position + Vector2((width + space) * i, 0.0), Vector2(width, inner.size.y))
		_fill(canvas, pip, full_color if i < runner.moves_left else spent_color, width * 0.35)


func _fill(canvas: CanvasItem, rect: Rect2, color: Color, radius: float) -> void:
	_shape.bg_color = color
	_shape.set_corner_radius_all(roundi(radius))
	canvas.draw_style_box(_shape, rect)

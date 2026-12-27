class_name TeatimeEffect
extends CharacterEffect
## 빅벤 찻주전자 (묘수꾼): 판 위에 큰 시계판이 떠서 남은 수만큼 눈금이 켜져 있다.

@export var face_color: Color = Color(1.0, 0.96, 0.86, 0.07)
@export var rim_color: Color = Color(1.0, 0.94, 0.82, 0.6)
@export var tick_color: Color = Color(1.0, 0.7, 0.42, 0.9)
@export var spent_color: Color = Color(1, 1, 1, 0.16)
@export var hand_color: Color = Color(1, 0.97, 0.9, 0.55)


func draw_back(fx: BoardFx) -> void:
	super(fx)
	var runner: RunnerAbility = fx.ability as RunnerAbility
	if runner.active:
		_draw_dial(fx, runner.moves_left, runner.moves)


func _draw_dial(fx: BoardFx, left: int, total: int) -> void:
	var center: Vector2 = fx.middle()
	var radius: float = fx.step() * 3.6
	var top: float = -PI / 2.0
	fx.draw_circle(center, radius + 16.0, face_color)
	fx.draw_arc(center, radius + 16.0, 0.0, TAU, 48, rim_color, 7.0)
	for i: int in total:
		var from: float = top + TAU * i / total
		fx.draw_arc(center, radius - 8.0, from + 0.06, from + TAU / total - 0.06, 8, tick_color if i < left else spent_color, 20.0)
	fx.draw_line(center, center + Vector2.from_angle(top + TAU * left / total) * radius * 0.78, hand_color, 12.0)
	fx.draw_line(center, center + Vector2.from_angle(top) * radius * 0.5, hand_color, 16.0)

class_name PauseEffect
extends CharacterEffect
## 전자레인지 (시계공): 시간이 멈춘 동안 캐릭터 둘레로 접시처럼 도는 호와 노란 불빛.

@export var dial_radius: float = 150.0
@export var dial_width: float = 9.0
@export var dial_color: Color = Color(1, 0.95, 0.7, 0.55)
@export var glow_color: Color = Color(1, 0.82, 0.25, 0.08)


func draw_back(fx: BoardFx) -> void:
	super(fx)
	if timer_left(fx) < 0.0:
		return
	fx.draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * fx.extent()), glow_color)
	for i: int in 4:
		var from: float = fx.time * 2.4 + i * TAU / 4.0
		fx.draw_arc(fx.here(), dial_radius, from, from + 1.05, 14, dial_color, dial_width)

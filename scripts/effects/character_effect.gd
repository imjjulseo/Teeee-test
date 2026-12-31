class_name CharacterEffect
extends Resource
## 캐릭터 한 명의 판 위 이펙트 (전략 객체, E65). 캐릭터마다 다른 모습은 하위 클래스가 아래 훅을 덮어써서 바꾸고,
## 고리 · 튀는 조각만 쓰는 캐릭터는 이 클래스에 데이터(ability_bursts)만 채운다. 값은 스킨 리소스(resources/skins/*.tres)에 있다.
## BoardFx가 판마다 duplicate()해서 쓰므로 실행 중 상태는 export하지 않은 멤버에 둔다. 능력 · 판은 읽기만 한다.
##
## 훅: on_ability(능력 발동) · on_block_blasted(능력이 터뜨린 블록) · on_cells_changed(능력이 바꾼 블록) · on_cells_grown(다 자란 씨앗)
## · on_moved(이동) · follow(매 프레임) · on_timer_end(지속 효과 끝) · draw_back / draw_front(계속 보이는 그림)
## · timer_left(테두리로 보일 남은 시간) · timer_color · orbit_count(캐릭터 둘레를 도는 그림 수) · draw_orbit_item

const INK: Color = Color("2a2236")

## 능력이 발동할 때 터지는 것 / 지속 효과가 끝날 때 터지는 것.
@export var ability_bursts: Array[FxBurst] = []
@export var end_bursts: Array[FxBurst] = []

@export_group("Cues")
## 상시형: 이 업적 지표가 오를 때마다 능력 움직임을 한다 (족보로 발동하지 않으므로).
@export var cue_metrics: Array[StringName] = []
## 족보를 완성할 때마다 능력 움직임을 한다.
@export var cue_on_recipe: bool = false
## 능력 움직임을 할 때 판을 흔든다.
@export var shakes_board: bool = false

@export_group("Timer")
## 지속 효과 동안 판 둘레에 남은 시간 테두리를 그리는 색 (투명이면 그리지 않는다).
@export var timer_frame_color: Color = Color(0, 0, 0, 0)
## 지속 효과 동안 캐릭터 위로 김이 오르는 간격(초). 0이면 없음.
@export var steam_interval: float = 0.0

@export_group("Orbit")
## 남은 횟수를 캐릭터 둘레를 도는 그림으로 보인다 (개수는 orbit_count).
@export var orbit_kind: FxBits.Kind = FxBits.Kind.SPARK

## 지속 효과가 켜진 뒤 지난 시간과 전체 길이.
var _timer_age: float = 0.0
var _timer_total: float = 1.0
var _timer_on: bool = false
var _steam_wait: float = 0.0


## 새 판: 상태를 처음으로.
func reset() -> void:
	_timer_age = 0.0
	_timer_total = 1.0
	_timer_on = false
	_steam_wait = 0.0


# --- 훅 -----------------------------------------------------------------------

## 능력이 발동했다. from = 바로 앞 이동을 시작한 칸.
func on_ability(fx: BoardFx, _from: Vector2i) -> void:
	_play(fx, ability_bursts)


## 능력이 블록을 터뜨렸다. texture = 터진 블록 그림, order = 이번에 몇 번째로 터졌는지.
func on_block_blasted(fx: BoardFx, cell: Vector2i, texture: Texture2D, color: Color, _order: int) -> void:
	fx.break_block(cell, texture, 0.18)
	fx.crumbs(cell, color)


## 능력이 블록을 바꿨다. redraw(칸)를 부르면 그 칸이 새 모습으로 바뀐다 (모든 칸에 한 번씩 불러야 한다).
func on_cells_changed(fx: BoardFx, cells: Array[Vector2i], redraw: Callable) -> void:
	for cell: Vector2i in cells:
		redraw.call(cell)
		fx.pop(cell)


## 씨앗이 다 자랐다.
func on_cells_grown(_fx: BoardFx, _cells: Array[Vector2i]) -> void:
	pass


## 플레이어가 움직였다.
func on_moved(_fx: BoardFx, _from: Vector2i, _to: Vector2i) -> void:
	pass


## 매 프레임. 덮어쓸 때 super를 부른다 (테두리 시간 · 김).
func follow(fx: BoardFx, delta: float) -> void:
	var left: float = timer_left(fx)
	var on: bool = left >= 0.0
	if on:
		_timer_age = _timer_age + delta if _timer_on else 0.0
		_timer_total = maxf(left, _timer_total if _timer_on else 0.0) if left != INF else 1.0
	elif _timer_on:
		on_timer_end(fx)
	_timer_on = on
	_steam_wait -= delta
	if on and steam_interval > 0.0 and _steam_wait <= 0.0:
		_steam_wait = steam_interval
		var steam: FxBits.Bit = fx.bit(FxBits.Kind.PUFF, fx.here() + Vector2(fx.rng.randf_range(-20, 20), -70), 0.8, 18.0, 50.0, Color(1, 1, 1, 0.75), 0.0, true)
		steam.velocity = Vector2(fx.rng.randf_range(-20, 20), -110)


## 지속 효과가 끝났다.
func on_timer_end(fx: BoardFx) -> void:
	_play(fx, end_bursts)


## 블록 뒤가 아니라 블록 위, 캐릭터 뒤에 계속 보이는 그림. 덮어쓸 때 super를 부른다 (테두리 · 도는 그림).
func draw_back(fx: BoardFx) -> void:
	var left: float = timer_left(fx)
	if left >= 0.0 and timer_color(fx).a > 0.0:
		_draw_timer_frame(fx, 1.0 if left == INF else clampf(left / _timer_total, 0.0, 1.0))
	_draw_orbit(fx, fx, false)


## 캐릭터보다 앞에 보이는 그림. 덮어쓸 때 super를 부른다.
func draw_front(fx: BoardFx, canvas: CanvasItem) -> void:
	_draw_orbit(fx, canvas, true)


## 지속 효과의 남은 시간 (없으면 음수, 끝을 모르면 INF).
func timer_left(fx: BoardFx) -> float:
	return fx.ability.effect_remaining()


func timer_color(_fx: BoardFx) -> Color:
	return timer_frame_color


## 캐릭터 둘레를 도는 그림 수 (남은 횟수).
func orbit_count(_fx: BoardFx) -> int:
	return 0


func draw_orbit_item(fx: BoardFx, canvas: CanvasItem, _index: int, center: Vector2, size: float) -> void:
	fx.stamp(canvas, orbit_kind, center, size)


# --- 공용 그림 ------------------------------------------------------------------

## 능력 이펙트 가운데 캐릭터 자리에서 터지는 것만 (판 없이 캐릭터만 보일 때).
func play_bursts(fx: BoardFx) -> void:
	_play(fx, ability_bursts)


func _play(fx: BoardFx, bursts: Array[FxBurst]) -> void:
	for burst: FxBurst in bursts:
		burst.play(fx, fx.here())


## 판 둘레를 위쪽 가운데부터 시계 방향으로 남은 시간만큼 두른다. 4분의 1 아래면 깜빡인다.
func _draw_timer_frame(fx: BoardFx, ratio: float) -> void:
	var color: Color = timer_color(fx)
	if ratio < 0.25:
		color.a *= 0.65 + 0.35 * sin(fx.time * 16.0)
	var rect: Rect2 = Rect2(Vector2.ZERO, Vector2.ONE * fx.extent()).grow(8.0)
	var top: Vector2 = Vector2(rect.get_center().x, rect.position.y)
	var corners: PackedVector2Array = [top, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position, top]
	var walk: float = rect.size.x * 4.0 * ratio
	for i: int in corners.size() - 1:
		if walk <= 0.0:
			return
		var length: float = corners[i].distance_to(corners[i + 1])
		var end: Vector2 = corners[i].lerp(corners[i + 1], minf(walk / length, 1.0))
		fx.draw_line(corners[i], end, color, 11.0)
		fx.draw_circle(end, 5.5, color)
		walk -= length


## 남은 횟수만큼 캐릭터 둘레를 돈다. 앞 절반은 앞에, 뒤 절반은 뒤에 그린다.
func _draw_orbit(fx: BoardFx, canvas: CanvasItem, front: bool) -> void:
	var count: int = orbit_count(fx)
	for i: int in count:
		var angle: float = fx.time * 2.2 + TAU * i / count
		if (sin(angle) >= 0.0) == front:
			draw_orbit_item(fx, canvas, i, fx.here() + Vector2(cos(angle) * 86.0, sin(angle) * 30.0 - 22.0), 50.0 + 8.0 * sin(angle))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 움직이는 방향 뒤로 흐르는 바람 줄 (질주 · 돌진). power 0~1.
func _draw_wind(fx: BoardFx, dir: Vector2, power: float) -> void:
	var side: Vector2 = dir.orthogonal()
	for i: int in 5:
		var run: float = fmod(fx.time * 5.0 + i * 0.37, 1.0)
		var from: Vector2 = fx.here() - dir * (46.0 + run * 50.0) + side * (i - 2) * 21.0
		fx.draw_line(from, from - dir * (50.0 + 120.0 * power), Color(1, 1, 1, 0.75 * power * (1.0 - run * 0.6)), 7.0)

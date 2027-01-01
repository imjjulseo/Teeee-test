class_name CaptionIcon
extends Control
## 튜토리얼 설명 칸 왼쪽 아이콘: 모을 모양(내 캐릭터 둘레 네 블록) · 족보 블록 · 코인 · 시계 · 씨앗.
## 판과 같은 그림을 쓴다 (블록 · 씨앗 · 빈칸 = BoardTheme, 코인 · 시계 = UiAssets). 뜰 때 톡 튀어나오고(pop), 떠 있는 동안 뜻에 맞게 움직인다 (E75):
## 네 블록이 차례로 모여들고, 족보는 순서대로 튀고, 코인은 돌고, 시곗바늘이 가고, 씨앗은 자라 블록이 된다. 효과 줄이기면 가만히 있는 그림.

enum Kind { NONE, SHAPE, DOTS, COIN, TIME, SEED }

const MOTION: MotionTheme = preload("res://resources/motion.tres")
## 내 둘레 네 칸 (3×3 칸 기준, 위부터 시계 방향).
const AROUND: Array[Vector2] = [Vector2(1, 0), Vector2(2, 1), Vector2(1, 2), Vector2(0, 1)]
## 족보 블록이 n개일 때의 자리 (2×2 칸 기준, 1개면 가운데).
const DOT_SPOTS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]

@export var theme_data: BoardTheme
@export var assets: UiAssets

var kind: Kind = Kind.NONE
var colors: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
## 튀어나오기 시작하기까지 남은 시간과 튀어나온 정도를 재는 시각.
var _pop_wait: float = 0.0
var _pop_time: float = 1.0
var _still: bool = false


func show_icon(p_kind: Kind, p_colors: PackedInt32Array = PackedInt32Array()) -> void:
	if kind != p_kind:
		_time = 0.0
	kind = p_kind
	colors = p_colors
	visible = kind != Kind.NONE
	queue_redraw()


## delay초 뒤에 톡 튀어나온다.
func pop(delay: float = 0.0) -> void:
	_still = OptionsStore.new().reduce_motion
	_pop_wait = delay
	_pop_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _still or not is_visible_in_tree():
		return
	_time += delta
	if _pop_wait > 0.0:
		_pop_wait -= delta
	elif _pop_time < MOTION.icon_pop_time:
		_pop_time += delta
	queue_redraw()


func _draw() -> void:
	var side: float = minf(size.x, size.y)
	var grown: float = 1.0
	if not _still and _pop_time < MOTION.icon_pop_time:
		grown = 0.0 if _pop_wait > 0.0 else KeyframeAnim.bezier(MOTION.window_curve, _pop_time / MOTION.icon_pop_time)
	draw_set_transform(size / 2.0, 0.0, Vector2.ONE * maxf(grown, 0.001))
	var box: Rect2 = Rect2(-Vector2.ONE * side / 2.0, Vector2.ONE * side)
	match kind:
		Kind.SHAPE:
			_draw_shape(box)
		Kind.DOTS:
			_draw_dots(box)
		Kind.COIN:
			_draw_coin(box, grown)
		Kind.TIME:
			_draw_clock(box)
		Kind.SEED:
			_draw_seed(box)


## 0 → 1 → 0으로 한 번 오르내린다. turn = 몇 번째 차례인지, turns = 한 바퀴의 차례 수.
func _beat(turn: int, turns: int) -> float:
	if _still:
		return 0.0
	var phase: float = fposmod(_time / MOTION.icon_period, 1.0) * turns - turn
	return sin(phase * PI) if phase > 0.0 and phase < 1.0 else 0.0


## 내 캐릭터 둘레의 네 블록: 차례로 나에게 다가온다.
func _draw_shape(box: Rect2) -> void:
	var cell: float = box.size.x / 3.0
	var color: int = colors[0] if not colors.is_empty() else 1
	var middle: Rect2 = Rect2(box.position + Vector2.ONE * cell, Vector2.ONE * cell)
	if theme_data.player_texture != null:
		draw_texture_rect(theme_data.player_texture, middle.grow(-cell * 0.02), false)
	for i: int in AROUND.size():
		var push: Vector2 = (Vector2.ONE - AROUND[i]) * cell * 0.16 * _beat(i, AROUND.size())
		_draw_block(Rect2(box.position + AROUND[i] * cell + push, Vector2.ONE * cell).grow(-cell * 0.03), color)
	_draw_character(middle)


## 지금 판의 캐릭터 (모습이 없으면 빈칸만).
func _draw_character(spot: Rect2) -> void:
	var idle: SpriteAnim = theme_data.skin.idle if theme_data.skin != null else null
	if idle == null or idle.texture == null:
		return
	var source: Rect2 = idle.region(0)
	var fit: float = minf(spot.size.x / source.size.x, spot.size.y / source.size.y) * 1.05
	var shown: Vector2 = source.size * fit
	draw_texture_rect_region(idle.texture, Rect2(spot.get_center() - shown / 2.0, shown), source)


## 족보의 블록들: 순서대로 튀어 오른다.
func _draw_dots(box: Rect2) -> void:
	var count: int = mini(colors.size(), DOT_SPOTS.size())
	var cell: float = box.size.x * (0.48 if count > 1 else 0.7)
	for i: int in count:
		var spot: Vector2 = DOT_SPOTS[i] if count > 2 else Vector2(i, 0.5)
		if count == 3 and i == 2:
			spot.x = 0.5
		var center: Vector2 = box.get_center() + (spot - Vector2.ONE / 2.0) * box.size.x * 0.52 if count > 1 else box.get_center()
		var side: float = cell * (1.0 + 0.2 * _beat(i, count + 1))
		_draw_block(Rect2(center - Vector2.ONE * side / 2.0, Vector2.ONE * side), colors[i])


## 코인: 한 바퀴씩 돌며 살짝 떠오른다.
func _draw_coin(box: Rect2, grown: float) -> void:
	var art: Texture2D = assets.coin_icon if assets != null else null
	if art == null:
		draw_circle(box.get_center(), box.size.x * 0.34, theme_data.coin_color)
		return
	var turn: float = _beat(0, 2)
	var width: float = 1.0 if _still else cos(clampf(fposmod(_time / MOTION.icon_period, 1.0) * 2.0, 0.0, 1.0) * TAU)
	draw_set_transform(size / 2.0 - Vector2(0.0, turn * box.size.y * 0.07), 0.0, Vector2(maxf(absf(width), 0.06), 1.0) * maxf(grown, 0.001))
	draw_texture_rect(art, box.grow(-box.size.x * 0.04), false)


## 시계: 판 그림 위에 바늘 둘. 긴 바늘이 한 칸씩 똑딱 간다.
func _draw_clock(box: Rect2) -> void:
	var art: Texture2D = assets.clock_face if assets != null else null
	if art != null:
		draw_texture_rect(art, box, false)
	var center: Vector2 = box.position + box.size * Vector2(0.5, 0.52)
	var ticks: float = _time / MOTION.icon_period * 4.0
	var tick: float = floorf(ticks) + KeyframeAnim.bezier(MOTION.release_curve, clampf((ticks - floorf(ticks)) / 0.45, 0.0, 1.0))
	var long: float = tick / 12.0 * TAU
	var ink: Color = Color("1c1d2d")
	_draw_hand(center, long / 12.0 + TAU * 0.3, box.size.x * 0.13, box.size.x * 0.06, ink)
	_draw_hand(center, long, box.size.x * 0.2, box.size.x * 0.05, Color("e2394f"))
	draw_circle(center, box.size.x * 0.045, ink, true, -1.0, true)


func _draw_hand(center: Vector2, angle: float, length: float, width: float, ink: Color) -> void:
	var tip: Vector2 = center + Vector2.UP.rotated(angle) * length
	draw_line(center, tip, ink, width, true)
	draw_circle(tip, width / 2.0, ink, true, -1.0, true)


## 씨앗: 빈 자리에서 자라 블록이 된다.
func _draw_seed(box: Rect2) -> void:
	if theme_data.player_texture != null:
		draw_texture_rect(theme_data.player_texture, box.grow(-box.size.x * 0.02), false)
	var phase: float = 0.35 if _still else fposmod(_time / (MOTION.icon_period * 1.5), 1.0)
	var inner: Rect2 = box.grow(-box.size.x * 0.07)
	if phase < 0.6 and theme_data.seed_texture != null:
		var grown: float = lerpf(theme_data.seed_scale.x, theme_data.seed_scale.y, phase / 0.6)
		draw_texture_rect(theme_data.seed_texture, Rect2(box.get_center() - inner.size * grown / 2.0, inner.size * grown), false)
		return
	var popped: float = KeyframeAnim.bezier(MOTION.release_curve, clampf((phase - 0.6) / 0.16, 0.0, 1.0))
	_draw_block(Rect2(box.get_center() - inner.size * popped / 2.0, inner.size * popped), colors[0] if not colors.is_empty() else 1)


## 판 · 족보와 같은 블록 그림 (없으면 단색 칸).
func _draw_block(rect: Rect2, color: int) -> void:
	var art: Texture2D = theme_data.block_art(color)
	if art != null:
		draw_texture_rect(art, rect, false)
	elif color >= 0 and color < theme_data.block_colors.size():
		draw_rect(rect, theme_data.block_colors[color])

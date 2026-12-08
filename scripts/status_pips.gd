class_name StatusPips
extends Control
## 캐릭터 줄의 칸 표시 (남은 와일드·물방울·탄·스택 등, Ability.status_pips): 전체 칸 중 채운 칸을 캐릭터 색으로.
## 채운 칸이 늘면 새로 찬 칸이 커졌다 돌아온다 (효과 줄이기면 바로). 로직을 읽기만 한다.

@export var theme_data: BoardTheme

var filled: int = 0
var total: int = 0
var _accent: Color = Color.WHITE
## 새로 찬 칸의 크기 배율 (1 = 보통).
var _pop: float = 1.0
var _pop_index: int = -1
var _pop_tween: Tween
var _reduce_motion: bool = false


func set_accent(color: Color) -> void:
	_accent = color
	queue_redraw()


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled


## 칸 수를 바꾼다. 채운 칸이 늘었으면 새로 찬 칸이 통통 튄다.
func show_pips(p_filled: int, p_total: int) -> void:
	var grew: bool = p_total == total and p_filled > filled
	filled = p_filled
	total = p_total
	visible = total > 0
	var step: float = theme_data.pip_size + theme_data.pip_gap
	custom_minimum_size = Vector2(maxf(step * total - theme_data.pip_gap, 0.0), theme_data.pip_size * theme_data.pip_pop_scale)
	if grew and not _reduce_motion and is_inside_tree():
		_pop_index = filled - 1
		if _pop_tween != null and _pop_tween.is_valid():
			_pop_tween.kill()
		_pop = theme_data.pip_pop_scale
		_pop_tween = create_tween()
		_pop_tween.tween_method(_set_pop, theme_data.pip_pop_scale, 1.0, theme_data.pip_pop_duration) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _set_pop(value: float) -> void:
	_pop = value
	queue_redraw()


func _draw() -> void:
	var size_px: float = theme_data.pip_size
	var step: float = size_px + theme_data.pip_gap
	var empty: Color = _accent
	empty.a = theme_data.pip_empty_alpha
	for i: int in total:
		var scale_k: float = _pop if i == _pop_index else 1.0
		var side: float = size_px * scale_k
		var center: Vector2 = Vector2(step * i + size_px / 2.0, size.y / 2.0)
		var rect: Rect2 = Rect2(center - Vector2.ONE * side / 2.0, Vector2.ONE * side)
		draw_rect(rect, _accent if i < filled else empty)

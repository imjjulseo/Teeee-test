class_name StatusPips
extends Control
## 캐릭터 줄의 칸 표시 (남은 와일드·물방울·탄·스택 등, Ability.status_pips): 전체 칸 중 채운 칸을 캐릭터 색으로.
## 칸은 가로로 긴 마디: 칸이 적으면 넓게(최대 pip_max_width), 많거나 줄이 좁으면 자기 너비(최대 pip_track_width) 안에 들어가게 좁아진다.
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
var _box: StyleBoxFlat = StyleBoxFlat.new()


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
	# 가장 좁을 때의 크기. 높이는 칸 높이만 (새로 찬 칸이 커질 때는 줄 밖으로 살짝 넘쳐 그린다)
	custom_minimum_size = Vector2(maxf((theme_data.pip_min_width + theme_data.pip_gap) * total - theme_data.pip_gap, 0.0), theme_data.pip_size)
	if grew and not _reduce_motion and is_inside_tree():
		_pop_index = filled - 1
		if _pop_tween != null and _pop_tween.is_valid():
			_pop_tween.kill()
		_pop = theme_data.pip_pop_scale
		_pop_tween = create_tween()
		_pop_tween.tween_method(_set_pop, theme_data.pip_pop_scale, 1.0, theme_data.pip_pop_duration) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


## 칸 하나의 너비 (칸 수와 줄 너비에 따라).
func pip_width() -> float:
	if total <= 0:
		return theme_data.pip_max_width
	var track: float = minf(theme_data.pip_track_width, maxf(size.x, custom_minimum_size.x))
	var fit: float = (track + theme_data.pip_gap) / total - theme_data.pip_gap
	return clampf(fit, theme_data.pip_min_width, theme_data.pip_max_width)


func _set_pop(value: float) -> void:
	_pop = value
	queue_redraw()


func _draw() -> void:
	var width: float = pip_width()
	var height: float = theme_data.pip_size
	var step: float = width + theme_data.pip_gap
	var empty: Color = _accent
	empty.a = theme_data.pip_empty_alpha
	_box.set_corner_radius_all(theme_data.pip_corner)
	for i: int in total:
		var scale_k: float = _pop if i == _pop_index else 1.0
		var side: Vector2 = Vector2(width, height) * scale_k
		var center: Vector2 = Vector2(step * i + width / 2.0, size.y / 2.0)
		_box.bg_color = _accent if i < filled else empty
		draw_style_box(_box, Rect2(center - side / 2.0, side))

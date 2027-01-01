class_name SpotlightDim
extends ColorRect
## 화면을 덮는 어두운 막과 밝은 자리(구멍, 셰이더 spotlight.gdshader). 설명(SpotlightOverlay)과 안내(FlowGate)가 함께 쓴다.
## 밝은 자리는 처음에는 넓게 열렸다가 볼 곳으로 좁혀 들어오고, 다음 볼 곳으로는 미끄러져 옮겨 간다. 막은 서서히 짙어지고 옅어진다 (E75).
## 움직이는 대상을 따라갈 때는 매 프레임 follow. 구멍이 없으면 막도 없다. 효과 줄이기면 바로 바뀐다.

const MOTION: MotionTheme = preload("res://resources/motion.tres")
## 구멍 최대 수 (셰이더 배열 크기).
const MAX_HOLES: int = 8

## 구멍 여백 · 모서리 · 가장자리 흐림 · 가장 작은 크기.
@export var hole_pad: float = 42.0
@export var hole_radius: float = 75.0
@export var hole_feather: float = 67.5
@export var hole_min: float = 106.0

var _from: Array[Rect2] = []
var _target: Array[Rect2] = []
var _shown: Array[Rect2] = []
var _moved: float = 1.0
## 막의 짙기 (0~1)와 향하는 값.
var _depth: float = 0.0
var _wanted: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: ShaderMaterial = material as ShaderMaterial
	shader.set_shader_parameter("dim_color", get_theme_color(&"spotlight_dim", DesignTokens.THEME_TYPE))
	shader.set_shader_parameter("radius", hole_radius)
	shader.set_shader_parameter("feather", hole_feather)
	shader.set_shader_parameter("min_size", hole_min)
	shader.set_shader_parameter("pad", hole_pad)
	resized.connect(_draw_holes)
	_apply()


## 밝은 자리를 바꾼다 (비면 막을 걷는다).
func show_holes(holes: Array[Rect2]) -> void:
	if holes.is_empty():
		hide_holes()
		return
	_target = holes.slice(0, MAX_HOLES)
	_from.clear()
	for i: int in _target.size():
		_from.append(_shown[i] if _wanted > 0.0 and i < _shown.size() else _target[i].grow(MOTION.hole_from))
	_moved = 0.0
	_wanted = 1.0
	if not _animates():
		_moved = 1.0
		_depth = 1.0
	_apply()


## 밝은 자리 없이 화면 전체를 어둡게 한다 (창만 보게).
func cover() -> void:
	_target.clear()
	_from.clear()
	_wanted = 1.0
	if not _animates():
		_depth = 1.0
	_apply()


## 보고 있는 자리가 움직였다 (수가 같으면 옮겨 가던 움직임은 이어진다).
func follow(holes: Array[Rect2]) -> void:
	if holes.size() != _target.size() or _wanted <= 0.0:
		show_holes(holes)
		return
	_target = holes.slice(0, MAX_HOLES)
	_apply()


## 막을 걷는다.
func hide_holes() -> void:
	_wanted = 0.0
	if not _animates():
		_depth = 0.0
	_apply()


## 밝히고 있는 자리 (화면 좌표, 걷는 중이면 빈 목록).
func holes() -> Array[Rect2]:
	return _target if _wanted > 0.0 else ([] as Array[Rect2])


func _animates() -> bool:
	return is_inside_tree() and DisplayServer.get_name() != "headless" and not OptionsStore.new().reduce_motion


func _process(delta: float) -> void:
	if _moved >= 1.0 and is_equal_approx(_depth, _wanted):
		return
	_moved = minf(_moved + delta / MOTION.hole_time, 1.0)
	_depth = move_toward(_depth, _wanted, delta / MOTION.dim_time)
	_apply()


func _apply() -> void:
	visible = _depth > 0.0 or _wanted > 0.0
	modulate.a = _depth
	var eased: float = KeyframeAnim.bezier(MOTION.hole_curve, _moved)
	_shown.clear()
	for i: int in _target.size():
		var from: Rect2 = _from[i] if i < _from.size() else _target[i]
		_shown.append(Rect2(from.position.lerp(_target[i].position, eased), from.size.lerp(_target[i].size, eased)))
	_draw_holes()


func _draw_holes() -> void:
	var shader: ShaderMaterial = material as ShaderMaterial
	if shader == null:
		return
	var packed: Array[Vector4] = []
	for i: int in MAX_HOLES:
		packed.append(Vector4(_shown[i].position.x, _shown[i].position.y, _shown[i].size.x, _shown[i].size.y) if i < _shown.size() else Vector4.ZERO)
	shader.set_shader_parameter("holes", packed)
	shader.set_shader_parameter("hole_count", _shown.size())
	shader.set_shader_parameter("rect_size", size)

class_name CellMotions
extends RefCounted
## 판 칸(CellView)의 짧은 움직임: 그 자리에서 튀어나옴(pop), 위에서 떨어짐(drop). 끝나면 제자리 · 제 크기로 돌려놓는다.

const POP_TIME: float = 0.2
const DROP_TIME: float = 0.34
## 떨어지는 시간 중 바닥에 닿는 시점과 되튀는 높이 비율.
const LAND_AT: float = 0.72
const BOUNCE: float = 0.1


class Motion:
	var view: CellView
	var time: float = 0.0
	var duration: float = POP_TIME
	## 떨어지는 움직임이면 제자리와 시작 높이 (pop이면 높이 0).
	var home: Vector2
	var height: float = 0.0


var _motions: Array[Motion] = []


func pop(view: CellView, delay: float = 0.0) -> void:
	_add(view, delay, POP_TIME)


func drop(view: CellView, home: Vector2, height: float, delay: float = 0.0) -> void:
	var motion: Motion = _add(view, delay, DROP_TIME)
	if motion != null:
		motion.home = home
		motion.height = height


## 모든 칸을 제자리로 돌리고 멈춘다 (새 판, 플레이어가 움직일 때).
func settle() -> void:
	for motion: Motion in _motions:
		if is_instance_valid(motion.view):
			_apply(motion, 1.0)
	_motions.clear()


func advance(delta: float) -> void:
	for i: int in range(_motions.size() - 1, -1, -1):
		var motion: Motion = _motions[i]
		motion.time += delta
		var u: float = clampf(motion.time / motion.duration, 0.0, 1.0)
		if is_instance_valid(motion.view):
			_apply(motion, u)
		if u >= 1.0 or not is_instance_valid(motion.view):
			_motions.remove_at(i)


func _add(view: CellView, delay: float, duration: float) -> Motion:
	if view == null:
		return null
	var motion: Motion = Motion.new()
	motion.view = view
	motion.time = -delay
	motion.duration = duration
	_motions.append(motion)
	return motion


func _apply(motion: Motion, u: float) -> void:
	if motion.height == 0.0:
		motion.view.scale = Vector2.ONE * (1.0 if u >= 1.0 else 0.72 + 0.28 * u + 0.16 * sin(PI * u))
		return
	var fall: float = u / LAND_AT
	var up: float = 1.0 - fall * fall if u < LAND_AT else BOUNCE * sin(PI * (u - LAND_AT) / (1.0 - LAND_AT))
	motion.view.position = motion.home - Vector2(0.0, motion.height * maxf(up, 0.0))
	motion.view.z_index = 1 if u < 1.0 else 0

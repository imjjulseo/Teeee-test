class_name HoleBlocker
extends Control
## 화면 전체의 누르기를 막되 열어 둔 자리(holes, 화면 좌표)만 아래로 흘려보내는 투명 막. 막힌 곳을 누르면 blocked.

signal blocked

var holes: Array[Rect2] = []
## 막지만 "막힌 곳을 눌렀다"고 알리지 않는 자리 (밝혀 둔 곳 — 옆으로 밀어 구경하는 판 등).
var quiet: Array[Rect2] = []


func _has_point(point: Vector2) -> bool:
	return blocks(global_position + point)


## at(화면 좌표)을 누르면 막히는지.
func blocks(at: Vector2) -> bool:
	for hole: Rect2 in holes:
		if hole.has_point(at):
			return false
	return true


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not is_quiet(global_position + click.position):
		blocked.emit()


## at(화면 좌표)이 조용히 막는 자리인지.
func is_quiet(at: Vector2) -> bool:
	return quiet.any(func(area: Rect2) -> bool: return area.has_point(at))

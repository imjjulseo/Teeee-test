class_name HoleBlocker
extends Control
## 화면 전체의 누르기를 막되 열어 둔 자리(holes, 화면 좌표)만 아래로 흘려보내는 투명 막. 막힌 곳을 누르면 blocked.

signal blocked

var holes: Array[Rect2] = []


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
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		blocked.emit()

extends "res://tests/smoke/smoke_base.gd"
## 새 판 깔기 연출 (E45). 모드:
## - run    : 판이 깔릴 때 왼쪽 열이 먼저 나타나고 오른쪽 열이 늦게 나타난다 → 끝나면 모든 칸이 제 크기·불투명
## - reduce : 효과 줄이기면 처음부터 모든 칸이 다 보인다

var _seen_wave: bool = false


func _setup() -> void:
	if mode == "reduce":
		OptionsStore.new().set_reduce_motion(true)
	change_scene_to_file("res://scenes/main.tscn")


func _views() -> Dictionary:
	return (node("BoardView") as BoardView).get("_views")


func _column_alpha(x: int) -> float:
	return (_views()[Vector2i(x, 0)] as CellView).modulate.a


func _all_settled() -> bool:
	for pos: Vector2i in _views():
		var view: CellView = _views()[pos]
		if not view.scale.is_equal_approx(Vector2.ONE) or not is_equal_approx(view.modulate.a, 1.0):
			return false
	return true


func _tick() -> void:
	if current_scene == null or current_scene.name != "Main" or flow() == null or _views().is_empty():
		return
	var last: int = session().board.size - 1
	match step:
		0:
			if mode == "reduce":
				expect(_all_settled(), "reduce motion: the board is there at once")
				finish()
				return
			if _column_alpha(0) > 0.5 and _column_alpha(last) < 0.1 and not _seen_wave:
				_seen_wave = true
				expect(_column_alpha(last / 2) <= _column_alpha(0), "columns appear left to right")
				shot("wave")
			if _all_settled():
				expect(_seen_wave, "the left column appeared before the right one")
				shot("done")
				next_step()
			elif step_time > 3.0:
				fail("deal animation did not finish")
				finish()
		1:
			flow().request_move(Vector2i.UP)
			next_step()
		2:
			if step_time > 0.3:
				expect(_all_settled(), "moves after the deal leave every cell at full size")
				finish()

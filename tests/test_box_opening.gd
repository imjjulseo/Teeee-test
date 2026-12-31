extends "res://tests/framework/test_case.gd"
## 뽑기 상자 여는 화면 (기획서 8.5장, E71): 커터 밀기 · 취소 · 여는 순서.


func _open_box() -> BoxOpening:
	var box: BoxOpening = (load("res://scenes/box_opening.tscn") as PackedScene).instantiate() as BoxOpening
	box.size = Vector2(1080, 2340)
	(box.get_node("%Fit") as FitBox).size = Vector2(1080, 2174)
	(box.get_node("%Fit") as FitBox).notification(Node.NOTIFICATION_READY)
	box.notification(Node.NOTIFICATION_READY)
	return box


func _press(box: BoxOpening, y: float, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = Vector2(540, y)
	box.handle_input(event)


func _move(box: BoxOpening, y: float) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = Vector2(540, y)
	box.handle_input(event)


func _count(source: Signal) -> Array[int]:
	var count: Array[int] = [0]
	source.connect(func() -> void: count[0] += 1)
	return count


func test_cutter_follows_the_finger_and_returns() -> void:
	var box: BoxOpening = _open_box()
	var cuts: Array[int] = _count(box.cut)
	assert_false(box.visible, "hidden until a pull")
	box.begin(500)
	assert_true(box.visible)
	assert_eq((box.get_node("%CostLabel") as Label).text, "상자를 열 때 500 코인을 써요")
	var rest: Vector2 = box.cutter().position
	_press(box, 1800, true)
	_move(box, 1700)
	assert_near(box.cutter().position.y, rest.y - 100.0, 0.01, "cutter follows")
	assert_true((box.get_node("%Box") as BoxArt).cut > 0.0, "the box is slit that far")
	_press(box, 1700, false)
	assert_eq(box.cutter().position, rest, "a short push goes back")
	_move(box, 1000)
	assert_eq(box.cutter().position, rest, "moving without holding does nothing")
	assert_eq(cuts[0], 0)
	box.free()


func test_pushing_far_enough_cuts_once() -> void:
	var box: BoxOpening = _open_box()
	var cuts: Array[int] = _count(box.cut)
	box.begin(500)
	_press(box, 1800, true)
	_move(box, 1800 - box.drag_distance() - 5.0)
	_move(box, 900)
	_press(box, 900, false)
	assert_eq(cuts[0], 1)
	box.free()


func test_cancel_closes_without_cutting() -> void:
	var box: BoxOpening = _open_box()
	var cuts: Array[int] = _count(box.cut)
	var cancels: Array[int] = _count(box.cancelled)
	box.begin(500)
	(box.get_node("%CancelButton") as Button).pressed.emit()
	assert_false(box.visible)
	assert_eq([cuts[0], cancels[0]], [0, 1])
	box.free()


func test_opening_shows_the_character_then_ends() -> void:
	var box: BoxOpening = _open_box()
	var ends: Array[int] = _count(box.opened)
	var gardener: CharacterData = load("res://resources/characters/gardener.tres") as CharacterData
	box.begin(500)
	box.play(gardener, false)
	assert_false((box.get_node("%CancelButton") as Control).visible, "no cancel once the coins are spent")
	assert_false((box.get_node("%Prize") as Control).visible)
	for i: int in 10:
		box.advance(box.open_time / 10.0 - 0.001)
	assert_eq(ends[0], 0, "still opening")
	var prize: Control = box.get_node("%Prize")
	assert_true(prize.visible and (box.get_node("%PrizeBlock") as Control).visible, "the character is out")
	assert_near(prize.scale.x, 1.0, 0.01, "facing front at its own size")
	assert_near((box.get_node("%Box") as BoxArt).flap_angles.x, box.flap_angle, 0.01, "flaps fully open")
	box.advance(0.1)
	assert_eq(ends[0], 1)
	box.advance(1.0)
	assert_eq(ends[0], 1, "ends once")
	box.free()


func test_reduce_motion_goes_straight_to_the_result() -> void:
	var box: BoxOpening = _open_box()
	var ends: Array[int] = _count(box.opened)
	box.begin(500)
	box.play(load("res://resources/characters/gardener.tres") as CharacterData, true)
	assert_eq(ends[0], 1)
	box.free()

extends "res://tests/framework/test_case.gd"
## 화면 움직임 수치 (resources/motion.tres, E75): 답답하지 않게 짧은지, 곡선이 제자리에서 끝나는지, 전환 블록이 화면을 다 덮는지.

const MOTION: MotionTheme = preload("res://resources/motion.tres")


func test_curves_end_in_place() -> void:
	for curve: Vector4 in [MOTION.window_curve, MOTION.caption_curve, MOTION.hole_curve, MOTION.rise_curve, MOTION.fly_curve, MOTION.release_curve, MOTION.enter_curve]:
		assert_near(KeyframeAnim.bezier(curve, 0.0), 0.0, 0.001, "%s starts at 0" % curve)
		assert_near(KeyframeAnim.bezier(curve, 1.0), 1.0, 0.001, "%s ends at 1" % curve)


func test_motions_do_not_keep_the_player_waiting() -> void:
	assert_true(MOTION.window_time + MOTION.item_gap * MOTION.item_max <= 0.8, "windows are ready within 0.8 s")
	assert_true(MOTION.leave_time <= 0.25, "closing is quick")
	assert_true(MOTION.tiles_cover_time + MOTION.tiles_clear_time <= 1.0, "game start transition under a second")
	assert_true(MOTION.enter_wait + MOTION.enter_time <= 0.6, "menu screens settle quickly")


func test_a_coin_flight_never_floods_the_screen() -> void:
	var host: Control = Control.new()
	var art: Texture2D = load("res://assets/ui/coin.png") as Texture2D
	for coins: int in [1, 5000]:
		assert_true(CoinFlight.launch(host, art, Vector2.ZERO, Vector2(500.0, 0.0), coins).coin_count() in range(MOTION.coins_min, MOTION.coins_max + 1), "%d coins" % coins)
	host.free()

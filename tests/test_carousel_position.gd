extends "res://tests/framework/test_case.gd"
## 캐릭터 화면 위치 표시줄 (E53): 점 위치·지금 번호·한 명뿐이면 숨김.


func test_dots_span_the_bar_and_current_follows_position() -> void:
	var bar: CarouselPosition = CarouselPosition.new()
	bar.size = Vector2(1000, 72)
	bar.show_position(0.0, 5)
	assert_true(bar.visible)
	assert_eq(bar.dot_x(0), bar.side_margin)
	assert_eq(bar.dot_x(4), 1000.0 - bar.side_margin)
	bar.show_position(2.4, 5)
	assert_eq(bar.current_index(), 2, "mid-swipe: nearest")
	bar.show_position(2.6, 5)
	assert_eq(bar.current_index(), 3)
	bar.free()


func test_hidden_with_a_single_page() -> void:
	var bar: CarouselPosition = CarouselPosition.new()
	bar.show_position(0.0, 1)
	assert_true(not bar.visible)
	bar.free()

class_name FitLabel
extends Label
## 글자가 칸 너비를 넘으면 들어갈 때까지 글자 크기를 줄이는 숫자 라벨 (점수가 5~6자리가 되어도 칸 안에).

## 줄이지 않은 글자 크기(px).
@export var full_size: int = 78


## 글자를 바꾸고 크기를 맞춘다.
func show_text(value: String) -> void:
	text = value
	fit()


func fit() -> void:
	var width: float = get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, full_size).x
	var wanted: int = full_size if width <= size.x or size.x <= 0.0 else int(full_size * size.x / width)
	if get_theme_font_size("font_size") != wanted:
		add_theme_font_size_override("font_size", wanted)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		fit()

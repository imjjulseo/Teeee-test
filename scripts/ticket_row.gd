class_name TicketRow
extends PanelContainer
## 상점 등급 구역의 선택권 한 줄 (E37 · E61): 등급 색 띠에 "희귀 선택권 3장" + [합성 3/5](다음 등급이 없으면 숨김, 모이면 노랑) + [사용](켜고 끔, 켜면 노랑).
## 버튼은 use_toggled / fuse_requested로만 알린다.

signal use_toggled(grade: int)
signal fuse_requested(grade: int)

## 사용 버튼 글자 크기 ("선택권 없음"은 작게).
@export var use_font: int = 43
@export var small_font: int = 34

var grade: int = 0

@onready var _name_label: Label = %TicketName
@onready var _count_label: Label = %TicketCount
@onready var _use_button: Button = %UseButton
@onready var _fuse_button: Button = %FuseButton


## next_grade < 0이면 합성 버튼을 숨긴다.
func setup(p_grade: int, grade_color: Color, next_grade: int) -> void:
	grade = p_grade
	_name_label.text = "%s 선택권" % CharacterData.GRADE_NAMES[grade]
	GradePill.tint(self, &"panel", grade_color)
	_fuse_button.visible = next_grade >= 0


## fuse_need = 합성에 드는 장 수. 모은 수를 "합성 2/5"로 보인다 (E43).
func show_count(count: int, can_fuse: bool, use_on: bool, fuse_need: int = 0) -> void:
	_count_label.text = "%d장" % count
	_use_button.disabled = count <= 0
	_use_button.set_pressed_no_signal(use_on)
	_use_button.text = "선택권 없음" if count <= 0 else ("사용 중" if use_on else "사용")
	_use_button.theme_type_variation = &"AccentButton" if use_on else &""
	_use_button.add_theme_font_size_override("font_size", small_font if count <= 0 else use_font)
	_fuse_button.disabled = not can_fuse
	_fuse_button.text = "합성" if fuse_need <= 0 else "합성 %d/%d" % [count, fuse_need]
	_fuse_button.theme_type_variation = &"AccentButton" if can_fuse else &"FuseButton"


func fuse_text() -> String:
	return _fuse_button.text


func count_text() -> String:
	return _count_label.text


func _on_use_button_pressed() -> void:
	use_toggled.emit(grade)


## 합성 버튼 (ticket_row.tscn에서 연결).
func _on_fuse_button_pressed() -> void:
	fuse_requested.emit(grade)

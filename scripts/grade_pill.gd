class_name GradePill
extends Label
## 등급 이름을 등급 색 알약으로 보이는 라벨 (캐릭터 정보 · 상점 · 레벨 보상 · 뽑기 결과, E61). 글자는 흰색, 바탕색은 BoardTheme.grade_colors.
## 글자는 text로 바꿀 수 있다 (선택권 이름, 합성 문구 …).

@export var theme_data: BoardTheme


## 등급 색으로 칠하고 글을 바꾼다 (비면 등급 이름).
func show_grade(grade: int, caption: String = "") -> void:
	text = caption if not caption.is_empty() else CharacterData.GRADE_NAMES[grade]
	GradePill.tint(self, &"normal", theme_data.grade_color(grade) if theme_data != null else Color.GRAY)


## 판넬·라벨의 바탕만 다른 색으로 (모양은 테마 그대로).
static func tint(control: Control, slot: StringName, color: Color) -> void:
	var base: StyleBoxFlat = control.get_theme_stylebox(slot) as StyleBoxFlat
	if base == null:  # 디자인 이미지로 바뀌었으면 그대로 둔다
		return
	var box: StyleBoxFlat = base.duplicate() as StyleBoxFlat
	box.bg_color = color
	control.add_theme_stylebox_override(slot, box)

class_name SurveyCharacterChoice
extends Button
## 캐릭터를 고르는 칸 하나: 그림과 그 아래 이름 (길면 글자가 줄어든다).


func show_character(data: CharacterData) -> void:
	(%Face as PortraitRect).show_character(data)
	(%CharacterName as FitLabel).show_text(data.display_name)
	choose(false)


func choose(on: bool) -> void:
	set_pressed_no_signal(on)
	(%CharacterName as Label).theme_type_variation = &"OnInkHeadingLabel" if on else &"InkHeadingLabel"

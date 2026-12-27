class_name CharacterInfo
extends VBoxContainer
## 캐릭터 정보 한 장 (기획서 8.1 · 8.5장, E37·E38·E61): 위 무대에 등급 알약·이름·캐릭터 최고 기록·큰 타일,
## 아래 카드에 능력명 + 족보형/상시형 + 족보 점과 효과 설명(길면 카드 안에서 스크롤), 맨 아래에 튜토리얼 · 체험과 장착 자리(장착 / 구매). 캐릭터 화면의 넘기는 판과 상점 설명창이 함께 쓴다.
## 무엇을 할지는 정하지 않고 signal로만 알린다.

signal equip_requested(character: CharacterData)
signal purchase_requested(character: CharacterData)
signal lesson_requested(character: CharacterData)

@export var theme_data: BoardTheme

var character: CharacterData

@onready var _block: CharacterBlockView = %InfoBlock
@onready var _stage: Control = %Stage
## 무대를 누르면 작은 판에서 능력을 보여 준다 (E65).
@onready var _preview: SkillPreview = %SkillPreview
@onready var _preview_button: Button = %PreviewButton
@onready var _preview_hint: Label = %PreviewHint
@onready var _name_label: FitLabel = %SheetNameLabel
@onready var _grade_label: GradePill = %SheetGradeLabel
@onready var _best_caption: Label = %BestCaption
@onready var _best_label: Label = %CharacterBestLabel
@onready var _condition: RecipeView = %SheetCondition
@onready var _ability_name: Label = %AbilityName
@onready var _ability_kind: Label = %AbilityKind
@onready var _effect_label: Label = %EffectLabel
@onready var _first_title: Label = %FirstTitle
@onready var _second_title: Label = %SecondTitle
@onready var _second_label: Label = %SecondLabel
@onready var _ability_box: Control = %AbilityBox
@onready var _hidden_note: Label = %HiddenNote
@onready var _equip_button: Button = %EquipButton
@onready var _purchase_button: Button = %PurchaseButton
@onready var _lesson_button: Button = %LessonButton


## 캐릭터 화면용: 장착 자리에 장착하기 / 장착 중 / 미보유. has_lesson = 캐릭터 튜토리얼이 있다.
func show_for_equip(data: CharacterData, status: CharacterCollection.Status, veiled: bool, best: int, has_lesson: bool) -> void:
	_show_common(data, veiled, best, has_lesson)
	_purchase_button.visible = false
	_equip_button.visible = true
	var owned: bool = status == CharacterCollection.Status.EQUIPPED or status == CharacterCollection.Status.OWNED
	_equip_button.disabled = not owned or status == CharacterCollection.Status.EQUIPPED
	if status == CharacterCollection.Status.EQUIPPED:
		_equip_button.text = "장착 중"
	else:
		_equip_button.text = "장착하기" if owned else "미보유"
	_equip_button.theme_type_variation = &"DoneButton" if status == CharacterCollection.Status.EQUIPPED else &"HotButton"


## 상점용: 장착 자리에 구매 자리 (action은 CharacterCollection.purchase_action).
func show_for_shop(data: CharacterData, action: CharacterCollection.PurchaseAction, best: int, has_lesson: bool) -> void:
	_show_common(data, false, best, has_lesson)
	_equip_button.visible = false
	_purchase_button.visible = true
	_purchase_button.text = action.text
	_purchase_button.disabled = not action.enabled


## 보이는 버튼 문구 (테스트/디버그용). 숨은 버튼은 빠진다.
func shown_actions() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for button: Button in [_equip_button, _purchase_button, _lesson_button]:
		if button.visible:
			texts.append(button.text)
	return texts


## 블록 그림 (올라오는 연출이 위치를 본다).
func block() -> CharacterBlockView:
	return _block


## 위 무대 (넘기는 판이 이전 · 다음 버튼과 위치 점을 이 위에 놓는다).
func stage() -> Control:
	return _stage


func _show_common(data: CharacterData, veiled: bool, best: int, has_lesson: bool) -> void:
	_preview.stop()
	character = data
	_preview_button.visible = not veiled
	_preview_hint.visible = not veiled and data.has_ability()
	_block.show_character(data, veiled)
	_name_label.show_text("???" if veiled else data.display_name)
	_grade_label.show_grade(data.grade)
	_best_label.text = NumberText.with_commas(best)
	_best_label.visible = not veiled
	_best_caption.visible = not veiled
	_ability_name.text = data.ability_name if data.has_ability() else "능력 없음"
	_ability_kind.visible = data.has_ability()
	_ability_kind.text = "족보형" if data.has_recipe() else "상시형"
	_condition.visible = data.has_recipe()
	if data.has_recipe() and not veiled:
		_condition.show_recipe(RecipeSet.Recipe.new(data.condition_colors, 0))
	_show_details(data, veiled)
	_ability_box.visible = not veiled
	_hidden_note.visible = veiled
	_lesson_button.visible = has_lesson and not veiled


## 아래 설명: 능력이 하나면 설명 한 덩어리, 둘이면 능력마다 제목("예지 / 상시형")과 설명을 차례로 (E43).
func _show_details(data: CharacterData, veiled: bool) -> void:
	var main_text: String = data.detail_effect if not data.detail_effect.is_empty() else data.ability_description
	var two: bool = not data.second_ability_name.is_empty() and not veiled
	var main_title: String = "%s / %s" % [data.ability_name, "족보형" if data.has_recipe() else "상시형"]
	var second_title: String = "%s / 상시형" % data.second_ability_name
	var first: Array[String] = [main_title, main_text]
	var second: Array[String] = [second_title, data.second_detail]
	if two and data.second_first:
		first = [second_title, data.second_detail]
		second = [main_title, main_text]
	_first_title.visible = two
	_first_title.text = first[0]
	_effect_label.text = first[1]
	_effect_label.visible = not veiled and not _effect_label.text.is_empty()
	_second_title.visible = two
	_second_title.text = second[0]
	_second_label.visible = two
	_second_label.text = second[1]


## 보이는 설명 (테스트/디버그용): 능력이 둘이면 제목과 설명을 줄바꿈으로 잇는다.
func shown_details() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for label: Label in [_first_title, _effect_label, _second_title, _second_label]:
		if label.visible:
			parts.append(label.text)
	return "\n".join(parts)


## 미리보기 (테스트/디버그용).
func preview() -> SkillPreview:
	return _preview


## 무대를 누름: 능력 미리보기를 켠다. 보여 주는 중이면 접는다.
func _on_preview_button_pressed() -> void:
	if _preview.is_playing():
		_preview.stop()
	else:
		_preview.play(character)


## 작은 판이 펴져 있는 동안 무대의 캐릭터와 글을 비운다.
func _on_preview_changed() -> void:
	var showing: bool = _preview.is_playing()
	for node: CanvasItem in [_block, _name_label, _grade_label, _best_label, _best_caption, _preview_hint]:
		node.modulate.a = 0.0 if showing else 1.0


func _on_equip_button_pressed() -> void:
	equip_requested.emit(character)


func _on_purchase_button_pressed() -> void:
	purchase_requested.emit(character)


func _on_lesson_button_pressed() -> void:
	lesson_requested.emit(character)

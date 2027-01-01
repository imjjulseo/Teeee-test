class_name GachaReveal
extends Control
## 캐릭터 획득 창 (뽑기 · 선택권 · 다이아 구매 · 히든 업적, 기획서 8.5장 연출, E61~E63): 무대 위의 캐릭터, 그 아래 등급 · 이름 · "NEW"(중복이면 "<등급> 선택권")와 능력 한 줄.
## 카드가 부드럽게 떠오르고 캐릭터가 그 위에 내려앉는다. 뽑기는 상자에서 나온 캐릭터가 그대로 날아와 앉는다 (%Motion, E75).
## 확인 버튼 → closed. 화면을 누르면 연출을 바로 끝낸다.

signal closed

@export var theme_data: BoardTheme

var result: CharacterShop.PullResult

@onready var _block: CharacterBlockView = %RevealBlock
@onready var _name_label: Label = %RevealName
@onready var _grade_pill: GradePill = %RevealGrade
@onready var _tag_label: Label = %RevealTag
@onready var _ability_label: Label = %RevealAbility
@onready var _summary_label: Label = %RevealSummary
@onready var _ok_button: Button = %OkButton
@onready var _motion: RevealMotion = %Motion


func _ready() -> void:
	visible = false


## animated = false면 (효과 줄이기) 바로 보인다. from = 상자에서 나온 캐릭터의 화면 자리 (없으면 빈 칸).
func show_result(p_result: CharacterShop.PullResult, animated: bool, from: Rect2 = Rect2()) -> void:
	result = p_result
	_block.show_character(result.character)
	_name_label.text = result.character.display_name
	_grade_pill.show_grade(result.grade)
	_tag_label.text = GachaReveal.tag_text(result)
	_ability_label.text = "%s / %s" % [result.character.ability_name, "족보형" if result.character.has_recipe() else "상시형"]
	_summary_label.text = WordWrap.keep_words(result.character.player_summary())
	visible = true
	_ok_button.disabled = animated
	if not animated:
		return
	modulate.a = 0.0  # 카드의 칸 자리가 정해질 때까지 한 프레임 (그동안 상자 화면이 위에 있다)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	modulate.a = 1.0
	_motion.play(result.character, from)


## 결과 카드의 표시 문구: 새 캐릭터 "NEW", 중복 "<등급> 선택권".
static func tag_text(p_result: CharacterShop.PullResult) -> String:
	return "NEW" if p_result.is_new else "%s 선택권" % CharacterData.GRADE_NAMES[p_result.grade]


func tag() -> String:
	return _tag_label.text


func _on_motion_finished() -> void:
	_ok_button.disabled = false


## 화면 아무 곳 (gacha_reveal.tscn에서 연결): 나타나는 중이면 바로 끝낸다.
func _on_dim_pressed() -> void:
	_motion.finish()


func _on_ok_button_pressed() -> void:
	visible = false
	closed.emit()

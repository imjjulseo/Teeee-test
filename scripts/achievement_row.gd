class_name AchievementRow
extends PanelContainer
## 업적 한 단계 줄 (업적 화면, E38 · E42 · E61): 왼쪽 보상 타일(재화 그림 + 수), 이름, 조건, 진행 "3 / 8", 진행 막대.
## 달성해서 받을 수 있으면 노란 테두리 + "보상 받기" 탭이 붙고 줄을 누르면 받는다 (claim_requested). 끝난 줄은 어둡게 덮고 "수령 완료" 탭 (E71).
## 잠긴 단계(앞 단계 전, 미보유 캐릭터)는 줄 전체가 어둡다. 보상 없이 기록만 하는 업적(E50)은 타일에 별. 히든 업적도 같은 줄로 조건을 보여 준다.

signal claim_requested(status: AchievementTracker.TierStatus)

var status: AchievementTracker.TierStatus

@onready var _name_label: Label = %AchName
@onready var _text_label: Label = %AchText
@onready var _value_label: Label = %AchValue
@onready var _goal_label: Label = %AchGoal
@onready var _fill: Panel = %AchFill
@onready var _reward_icon: UiImage = %RewardIcon
@onready var _reward_label: FitLabel = %RewardLabel
@onready var _claim_button: Button = %ClaimButton


func show_status(p_status: AchievementTracker.TierStatus) -> void:
	status = p_status
	var waiting: bool = status.can_claim()
	var finished: bool = status.done and status.claimed
	_name_label.text = status.name
	_text_label.text = status.text
	_show_progress(waiting)
	_show_reward()
	theme_type_variation = &"AchievementClaimPanel" if waiting else &"AchievementRowPanel"
	(%DoneTab as Control).visible = waiting
	(%Shade as Control).visible = finished
	(%ReceivedTab as Control).visible = finished
	_claim_button.disabled = not waiting
	modulate = get_theme_color(&"locked_tint", DesignTokens.THEME_TYPE) if is_locked() else Color.WHITE


## 아직 도전할 수 없는 단계 (어둡게 보인다).
func is_locked() -> bool:
	return not (status.open or status.done)


## 진행 "3 / 8"과 막대. 받을 수 있으면 숫자 대신 "보상 받기" 탭이, 받았으면 "수령 완료" 탭이 붙는다.
func _show_progress(waiting: bool) -> void:
	_value_label.text = AchievementTracker.format_count(status.value)
	_goal_label.text = "/ %s" % AchievementTracker.format_count(status.goal)
	var shows_number: bool = not waiting and not status.claimed and not is_locked()
	_value_label.visible = shows_number
	_goal_label.visible = shows_number
	var ratio: float = clampf(float(status.value) / maxi(status.goal, 1), 0.0, 1.0)
	_fill.visible = ratio > 0.0
	_fill.anchor_right = ratio
	_fill.theme_type_variation = &"AchievementFillDonePanel" if waiting else &"AchievementFillPanel"


## 보상 타일: 재화면 그 그림과 수, 히든 캐릭터면 캐릭터 그림, 기록만 하는 업적이면 별.
func _show_reward() -> void:
	var amount: int = status.coins if status.coins > 0 else status.diamonds
	_reward_label.visible = not status.reward.is_empty()
	if amount > 0:
		_reward_icon.show_slot(&"coin_icon" if status.coins > 0 else &"diamond_icon")
		_reward_label.show_text(AchievementTracker.format_count(amount))
	elif status.reward.is_empty():
		_reward_icon.show_slot(&"star_on" if status.done else &"star_off")
	else:
		_reward_icon.show_slot(&"characters_icon")
		_reward_label.show_text(status.reward)


## 보상 문구 (테스트/디버그용).
func shown_reward() -> String:
	return "받음" if status.claimed and not status.reward.is_empty() else status.reward


func shown_name() -> String:
	return _name_label.text


func shown_value() -> String:
	return "%s %s" % [_value_label.text, _goal_label.text] if _value_label.visible else ""


func can_claim() -> bool:
	return not _claim_button.disabled


func claim_button() -> Button:
	return _claim_button


func _on_claim_button_pressed() -> void:
	claim_requested.emit(status)

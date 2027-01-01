class_name RevivePanel
extends CanvasLayer
## 부활 확인 (REVIVE 상태, 기획서 5장 · 8.4장, E10): "시간 종료", 이번 판 점수, 남은 결정 시간 게이지(E36), 광고 보고 부활 / 다이아로 부활(+N초) / 끝내기 (E66).
## 시간이 다 된 순간 손이 움직이고 있을 수 있어, 한 박자 쉬고 창이 뜨고 버튼은 revive_ready가 와야 눌린다 (E75).
## 시간 계산과 시간 초과는 GameFlow가 하고, 게이지는 revive_countdown을 따라 그리기만 한다. 버튼은 revive_accepted / revive_declined로만 알린다 (다이아 차감·시간은 GameController와 GameFlow가 한다).

## 무엇을 골랐는지 (아래 세 신호보다 먼저). 기록은 이 신호를 듣는다 — 뒤의 신호는 판 상태를 바로 바꾼다.
signal chosen(choice: Choice)
signal revive_accepted
signal ad_revive_requested
signal revive_declined

enum Choice { DIAMONDS, AD, END }

## 시간이 다 되고 창이 뜨기까지 (초). 그동안 마지막 판이 보인다.
@export var card_delay: float = 0.6

## 다이아가 모자라 부활 버튼이 꺼진다.
var _can_pay: bool = false

@onready var _score_label: FitLabel = %ReviveScoreLabel
@onready var _revive_button: Button = %ReviveButton
@onready var _ad_button: Button = %AdReviveButton
@onready var _wallet_label: Label = %ReviveWalletLabel
@onready var _gauge_fill: Panel = %ReviveGaugeFill
@onready var _end_button: Button = %EndButton


func _ready() -> void:
	visible = false


## 부활 제안 내용: 점수, 비용(다이아), 가진 다이아, 부활하면 남는 시간, 광고를 볼 수 있는지.
func _on_revive_offered(score: int, cost: int, diamonds: int, seconds: float, ads_ready: bool) -> void:
	_score_label.show_text(NumberText.with_commas(score))
	_revive_button.text = "◆ %d  부활 +%s초" % [cost, Ability.format_number(seconds)]
	_can_pay = diamonds >= cost
	_ad_button.visible = ads_ready
	_ad_button.text = "광고 보고 부활 +%s초" % Ability.format_number(seconds)
	_wallet_label.text = "보유 다이아 %s" % NumberText.with_commas(diamonds)
	_on_revive_countdown(1.0)
	_allow_choice(false)


## 이제 고를 수 있다.
func _on_revive_ready() -> void:
	_allow_choice(true)


func _allow_choice(allowed: bool) -> void:
	_revive_button.disabled = not allowed or not _can_pay
	_ad_button.disabled = not allowed
	_end_button.disabled = not allowed


func _on_revive_countdown(ratio: float) -> void:
	_gauge_fill.anchor_right = ratio


## 게이지 비율 (테스트/디버그용).
func gauge_ratio() -> float:
	return _gauge_fill.anchor_right


func _on_state_changed(state: GameFlow.GameState) -> void:
	var shown: bool = state == GameFlow.GameState.REVIVE
	if visible and not shown:
		OverlayIn.leave(%Card as Control, _backdrops())
	if shown and not visible:
		visible = true
		OverlayIn.play(%Card as Control, _backdrops(), card_delay)
	visible = shown


func _backdrops() -> Array[CanvasItem]:
	return [$Background as CanvasItem, $BackgroundImage as CanvasItem] as Array[CanvasItem]


func _on_revive_button_pressed() -> void:
	chosen.emit(Choice.DIAMONDS)
	revive_accepted.emit()


func _on_ad_revive_button_pressed() -> void:
	chosen.emit(Choice.AD)
	ad_revive_requested.emit()


func _on_end_button_pressed() -> void:
	chosen.emit(Choice.END)
	revive_declined.emit()

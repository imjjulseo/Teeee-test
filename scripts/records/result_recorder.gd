class_name ResultRecorder
extends Node
## 판이 끝난 뒤의 기록 (docs/playtest_plan.md 1장 · 4-1장): 오른 레벨마다 "레벨" 탭에 한 줄, 경험치 2배를 썼는지,
## 결과 화면에서 머문 시간과 누른 버튼. main.tscn에서 이어진 signal만 듣는다.

@export var roster: CharacterRoster

var _shown_at: float = -1.0
var _boosted: bool = false


func _on_state_changed(state: GameFlow.GameState) -> void:
	_shown_at = Records.now() if state == GameFlow.GameState.RESULT else -1.0
	_boosted = false


func _on_rewards_ready(rewards: RunRewards.Result, _coins_before: int, _coins_after: int) -> void:
	_write_levels(rewards)


func _on_exp_boost_applied(bonus: RunRewards.Result, charges_left: int) -> void:
	_boosted = true
	Records.event("경험치 2배", "", -1.0, charges_left, {"더 얻은 경험치": bonus.exp_gained})
	_write_levels(bonus)


func _write_levels(rewards: RunRewards.Result) -> void:
	for up: RunRewards.LevelUp in rewards.level_ups:
		CollectionRecord.level_reached(up.level, roster)


func _on_retry_requested() -> void:
	_leave("다시 시작")


func _on_main_menu_requested() -> void:
	_leave("홈으로")


func _leave(button: String) -> void:
	if _shown_at >= 0.0:
		Records.event("결과 화면", button, Records.now() - _shown_at, -1, {"경험치 2배": _boosted})
	_shown_at = -1.0

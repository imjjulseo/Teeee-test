class_name PlaySkillMetrics
extends RefCounted
## 한 판 안의 실력을 보는 실력 업적 지표 (기획서 8.6장, 업적 사양 12/09). RunMetrics가 구성으로 갖고,
## 세션이 알린 사건을 세어 RunMetrics에 남긴다. 판 공통 규칙만 보고 캐릭터는 보지 않는다 (색 무관 매치만 능력 훅으로).
## - 한 색 몰이: 같은 색 매치가 이어진 수 (가장 큰 값). 색 무관 매치(피의 시간)는 끊는다.
## - 벼랑 끝: 남은 시간 clutch_seconds초 미만에서 매치해 시간을 얻은 수.
## - 동시 완성: 매치 한 번으로 족보 2개 이상을 완성한 수, 한 번에 완성한 가장 많은 족보 수.
## - 헛매치 없이: 족보를 한 칸이라도 채운 매치가 이어진 수 (가장 큰 값). 색 무관 매치는 채운 것으로 본다.
## 플레이어가 움직여 만든 매치만 센다 (능력이 매치 밖에서 깬 블록과 완성한 족보는 세지 않는다).

const COLOR_STREAK: StringName = &"gen_same_color"
const CLUTCH_MATCHES: StringName = &"gen_clutch"
const MULTI_COMPLETIONS: StringName = &"gen_multi2"
const COMPLETIONS_ONCE: StringName = &"gen_multi"
const USEFUL_STREAK: StringName = &"gen_clean"

## "벼랑 끝"으로 치는 남은 시간(초). 값은 AchievementBook.clutch_seconds (판 시작 때 GameController가 넣는다).
var clutch_seconds: float = 1.0

var _last_color: int = Board.NO_COLOR
var _color_streak: int = 0
var _useful_streak: int = 0


## 플레이어 자리의 매치 한 번. has_color = 색으로 판정한 매치 (Ability.match_has_color), remaining_before = 시간을 얻기 전
## 남은 시간, outcome = 이 매치의 족보 결과.
func on_player_match(metrics: RunMetrics, color: int, has_color: bool, remaining_before: float, gained: float,
		outcome: RecipeSet.ClearOutcome) -> void:
	_count_color(metrics, color, has_color)
	if gained > 0.0 and remaining_before < clutch_seconds:
		metrics.add(CLUTCH_MATCHES)
	_count_completions(metrics, outcome.completed_slots.size())
	var useful: bool = not has_color or not outcome.advanced_slots.is_empty()
	_useful_streak = _useful_streak + 1 if useful else 0
	if _useful_streak > 0:
		metrics.record_max(USEFUL_STREAK, _useful_streak)


func _count_color(metrics: RunMetrics, color: int, has_color: bool) -> void:
	if not has_color:
		_color_streak = 0
		_last_color = Board.NO_COLOR
		return
	_color_streak = _color_streak + 1 if color == _last_color else 1
	_last_color = color
	metrics.record_max(COLOR_STREAK, _color_streak)


func _count_completions(metrics: RunMetrics, completed: int) -> void:
	if completed <= 0:
		return
	metrics.record_max(COMPLETIONS_ONCE, completed)
	if completed >= 2:
		metrics.add(MULTI_COMPLETIONS)

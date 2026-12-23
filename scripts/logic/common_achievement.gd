class_name CommonAchievement
extends Resource
## 공통 업적 한 장 (기획서 8.6장): 값 하나가 단계 목표(I · II · III)를 넘을 때마다 달성.
## 두 종류: 판을 쌓으면 오르는 진행도형(stat = 누적·기록 값)과, 한 판 안의 실력을 보는 실력형(run_metrics = 그 판의 지표,
## 업적 조정 12/06). 실력형은 판이 결과로 끝날 때만 평가하고, 진행 표시는 지금까지 가장 큰 값.

## 업적 id 이름이자 진행도형의 값 이름: blocks(블록 누적 제거) / recipes(족보 누적 완성) / best(한 판 최고 점수) /
## games(플레이한 판) / coins(판에서 주운 금화 누적) / owned(모은 캐릭터 수, 기본 제외) /
## ability_characters(능력을 발동한 서로 다른 캐릭터 수). 실력형은 id 이름으로만 쓴다.
@export var stat: StringName = &""
@export var name: String = ""
## 조건 문구 (texts가 없으면 목표 앞에 붙는다: "블록 누적 제거 300").
@export var text: String = ""
@export var goals: PackedInt32Array = PackedInt32Array()
## 단계별 조건 문구 그대로 (비면 text + 목표).
@export var texts: PackedStringArray = PackedStringArray()
## 실력형: 단계별 한 판 지표 이름 (RunMetrics). 하나만 있으면 모든 단계가 같은 지표. 비면 진행도형.
@export var run_metrics: PackedStringArray = PackedStringArray()


func id_for(tier: int) -> String:
	return "g_%s_%d" % [stat, tier + 1]


## 한 판 지표로 평가하는 실력형인지.
func is_run_skill() -> bool:
	return not run_metrics.is_empty()


## 그 단계가 보는 한 판 지표 이름.
func metric_for(tier: int) -> StringName:
	return StringName(run_metrics[mini(tier, run_metrics.size() - 1)])


## 그 단계의 조건 문구.
func text_for(tier: int) -> String:
	if tier < texts.size():
		return texts[tier]
	return "%s %s" % [text, AchievementTracker.format_count(goals[tier])]


func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if stat == &"" or goals.is_empty():
		errors.append("common achievement needs stat and goals")
	if not texts.is_empty() and texts.size() != goals.size():
		errors.append("common %s: texts must match goals" % stat)
	if run_metrics.size() > 1 and run_metrics.size() != goals.size():
		errors.append("common %s: run_metrics must be one or one per goal" % stat)
	return errors

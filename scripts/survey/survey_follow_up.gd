class_name SurveyFollowUp
extends Resource
## 답에 따라 이어지는 질문 하나 (docs/playtest_plan.md 7장).

enum Trigger {
	PICKED,  ## picks에 든 보기를 골랐다 (점수 질문은 그 점수)
	ANY_CHARACTER,  ## 캐릭터를 한 명 골랐다
	LOW_RATE,  ## 줄마다 점수를 매기는 질문에서 2점 아래가 있다
}

const LOW_RATE_MAX: int = 2

@export var trigger: Trigger = Trigger.PICKED
## 보기 번호(0부터) 또는 점수(1~5).
@export var picks: PackedInt32Array = PackedInt32Array()
## 누구에게 묻는지 (시트의 "질문" 탭에 적는 말).
@export var audience: String = ""
@export var question: SurveyQuestion


func follows(answer: SurveyAnswer) -> bool:
	match trigger:
		Trigger.ANY_CHARACTER:
			return not answer.character_id.is_empty()
		Trigger.LOW_RATE:
			return answer.lowest_rate() in range(1, LOW_RATE_MAX + 1)
	if answer.score > 0:
		return picks.has(answer.score)
	return not answer.picks.is_empty() and picks.has(answer.picks[0])

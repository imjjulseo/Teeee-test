class_name SurveySet
extends Resource
## 한 번에 뜨는 설문 하나: 시작 알림 · 첫인상 · 중간 · 마무리 (docs/playtest_plan.md 7장).

enum When {
	FIRST_OPEN,  ## 앱을 처음 열 때
	FIRST_CHARACTER,  ## 첫 캐릭터로 runs판을 했거나, 누구로든 runs_any판을 했을 때
	SETTLED,  ## runs판을 한 날이 지났거나, days째 접속했을 때
	LAST_DAY,  ## 시트의 "마지막 날"부터 (runs판을 넘긴 사람만)
}

## "첫인상" (시트의 "설문" 칸, 문항 이름의 앞부분).
@export var name: String = ""
@export var title: String = ""
@export_multiline var lead: String = ""
## 마지막 문항의 버튼 글.
@export var last_button: String = "보내기"
@export var when: When = When.FIRST_OPEN
@export var runs: int = 0
@export var runs_any: int = 0
@export var days: int = 0
## 질문 앞에 안내와 기록 카드만 있는 장을 먼저 보여 준다 (시작 알림).
@export var opening_fact: StringName = &""
@export var questions: Array[SurveyQuestion] = []


## 첫 장을 따로 보여 주는지. 그런 설문은 닫을 수 없다 (안내를 꼭 보여 줘야 한다).
func has_opening() -> bool:
	return not opening_fact.is_empty()

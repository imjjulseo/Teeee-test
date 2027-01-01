class_name SurveyBook
extends Resource
## 설문 전체 (`resources/survey.tres`, docs/playtest_plan.md 7장): 네 번의 설문과 띄우는 수치, 의견 보내기의 종류와 묻는 말.

@export var sets: Array[SurveySet] = []
## 답에 따라 이어지는 질문은 한 설문에 이만큼까지 (앞에 나온 것부터).
@export var max_follow_ups: int = 3
## 창을 닫으면 다음 접속에 다시 묻고, 모두 이만큼 물으면 끝낸다.
@export var max_asks: int = 2
## 테스트를 시작할 때 주는 다이아.
@export var start_diamonds: int = 100

@export_group("Facts")
## 바로 되돌린 이동이 이만큼 있어야 까닭을 묻는다.
@export var reversed_from: int = 10
## 최근 몇 판에서 자주 데려간 캐릭터를 찾는지, 그중 몇 판이어야 "자주"인지.
@export var favorite_window: int = 8
@export var favorite_from: int = 4
## 며칠 이상 지나야 "뜸해졌다 / 꾸준하다"를 말하는지, 그전의 얼마 아래로 줄면 뜸한 것인지.
@export var habit_days: int = 3
@export var slow_ratio: float = 0.5

@export_group("Opinion")
## 의견의 종류와, 종류마다 묻는 말.
@export var opinion_kinds: PackedStringArray = PackedStringArray()
@export var opinion_prompts: PackedStringArray = PackedStringArray()
@export var opinion_length: int = 500


func find_set(set_name: String) -> SurveySet:
	for survey: SurveySet in sets:
		if survey.name == set_name:
			return survey
	return null


## 이어지는 질문까지 모든 문항 (시트의 "질문" 탭 · 테스트).
func all_questions() -> Array[SurveyQuestion]:
	var found: Array[SurveyQuestion] = []
	for survey: SurveySet in sets:
		for question: SurveyQuestion in survey.questions:
			found.append(question)
			for follow_up: SurveyFollowUp in question.follow_ups:
				found.append(follow_up.question)
	return found

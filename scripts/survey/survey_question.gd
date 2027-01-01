class_name SurveyQuestion
extends Resource
## 설문 문항 하나 (docs/playtest_plan.md 7장). 문구는 시트의 "질문" 탭에서 팀이 고칠 수 있다 (SheetNotes).

enum Kind {
	ONE,  ## 보기에서 하나
	MANY,  ## 보기에서 여러 개 (max_picks까지)
	SCORE,  ## 1~5점
	CHARACTER,  ## 캐릭터 그림에서 한 명
	SPOT,  ## 그림에서 한 곳 누르기 (보기마다 area)
	RATE,  ## 보기마다 1~5점
	TEXT,  ## 글
}
enum Pool { OWNED, MISSING }

const SCORE_MAX: int = 5

## "첫인상 1", "중간 7가-2" (시트의 문항 이름, 바꾸면 예전 답과 이어지지 않는다).
@export var id: String = ""
@export var kind: Kind = Kind.ONE
## {값}은 SurveyFacts.values()로 채운다.
@export_multiline var text: String = ""
@export var options: Array[SurveyOption] = []
## MANY에서 고를 수 있는 수 (0 = 제한 없음).
@export var max_picks: int = 0
## 그림 보기를 한 줄에 몇 개씩 놓는지.
@export var columns: int = 1
## 1점과 5점에 붙는 말.
@export var low_label: String = ""
@export var high_label: String = ""
@export var pool: Pool = Pool.OWNED
## 질문 위에 보여 줄 그 사람의 기록 (SurveyFacts.card).
@export var fact: StringName = &""
## 질문 위에 보여 줄 정해진 그림. SPOT이면 누르는 그림.
@export var picture: Texture2D
## 물을 조건 (SurveyFacts.holds, 비면 늘). 보여 줄 기록이 없는 사람에게는 묻지 않는다.
@export var needs: StringName = &""
## 누구에게 묻는지 (시트의 "질문" 탭에 적는 말).
@export var audience: String = ""
@export var follow_ups: Array[SurveyFollowUp] = []


## 답에 따라 이어질 질문 (없으면 null). 둘을 골랐으면 먼저 고른 것만 본다.
func follow_up_for(answer: SurveyAnswer) -> SurveyQuestion:
	for follow_up: SurveyFollowUp in follow_ups:
		if follow_up.follows(answer):
			return follow_up.question
	return null


func option_texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for option: SurveyOption in options:
		texts.append(option.text)
	return texts

class_name SurveyOption
extends Resource
## 설문의 보기 하나 (docs/playtest_plan.md 7장).

@export var text: String = ""
## 그림이 곧 답일 때만 넣는다 (블록 색, 미는 방향, 족보 모양).
@export var picture: Texture2D
## "기타": 고르면 한 줄 쓰는 칸이 열린다.
@export var is_other: bool = false
## "그런 적 없어요"처럼 다른 보기와 함께 고를 수 없는 것.
@export var is_exclusive: bool = false
## 그림에서 한 곳 누르기(SPOT)일 때의 자리 (그림 크기에 대한 비율 0~1).
@export var area: Rect2 = Rect2()
## 이 보기를 보여 줄 조건 (SurveyFacts.holds, 비면 늘).
@export var needs: StringName = &""

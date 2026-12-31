class_name HiddenAchievement
extends Resource
## 히든 업적 (기획서 8.7장, E12): 조건은 업적 화면에 보이고(E42), 달성하면 히든 캐릭터를 받을 수 있다.
## 한 판의 지표가 goal 이상이면 달성. 업적 화면에서 받으면 character_id 캐릭터를 해금한다 (E63).

@export var character_id: StringName = &""
@export var name: String = ""
@export var text: String = ""
## 조건 대신 보일 힌트 (AchievementBook.hidden_shows_hint가 켜져 있을 때, 달성 전까지).
@export var hint: String = ""
## RunMetrics 지표 이름과 목표 (한 판에서 가장 큰 값).
@export var metric: StringName = &""
@export var goal: int = 1


func id() -> String:
	return "h_%s" % character_id

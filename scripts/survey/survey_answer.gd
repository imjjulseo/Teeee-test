class_name SurveyAnswer
extends RefCounted
## 문항 하나에 대한 답. 비어 있으면 넘어간 것이다.

## 고른 보기 번호 (고른 순서대로).
var picks: PackedInt32Array = PackedInt32Array()
## 1~5점 (SCORE, 안 골랐으면 0).
var score: int = 0
## 보기마다 매긴 점수 {보기 번호: 점수} (RATE).
var rates: Dictionary[int, int] = {}
## 고른 캐릭터 (CHARACTER).
var character_id: StringName = &""
var character_name: String = ""
## "기타"나 글 칸에 쓴 글.
var written: String = ""


func is_empty() -> bool:
	return picks.is_empty() and score == 0 and rates.is_empty() and character_id.is_empty() and written.is_empty()


## 가장 낮게 매긴 점수 (매긴 것이 없으면 0).
func lowest_rate() -> int:
	return rates.values().min() if not rates.is_empty() else 0

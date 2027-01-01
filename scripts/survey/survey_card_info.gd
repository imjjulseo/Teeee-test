class_name SurveyCardInfo
extends RefCounted
## 질문 위에 보여 주는 그 사람의 기록 하나 (SurveyFacts가 만들고 SurveyFactCard가 그린다). 비어 있는 칸은 그리지 않는다.

## 캐릭터 그림들 (최근에 쓴 순서, 또는 그 판의 캐릭터 하나).
var characters: Array[CharacterData] = []
## 퍼즐 판 모양.
var puzzle: PuzzleDef
## UiAssets의 자리 이름 (다이아 · 코인).
var icon: StringName = &""
## 큰 글 ("8,420")과 그 아래 작은 글 ("어제, 2분 31초").
var headline: String = ""
var caption: String = ""
## 이름과 값의 줄 (날짜별 판 수 등).
var pairs: Array[PackedStringArray] = []


## 시트에 남기는 글.
func to_text() -> String:
	var parts: PackedStringArray = PackedStringArray()
	if not characters.is_empty():
		parts.append(" ".join(characters.map(func(data: CharacterData) -> String: return data.display_name)))
	for text: String in [headline, caption]:
		if not text.is_empty():
			parts.append(text)
	for pair: PackedStringArray in pairs:
		parts.append("%s %s" % [pair[0], pair[1]])
	return ", ".join(parts)

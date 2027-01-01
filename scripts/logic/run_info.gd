class_name RunInfo
extends RefCounted
## 판 하나가 시작될 때의 사정 (FlowChannel.run_started): 어떤 판인지, 누구로, 몇 레벨에서, 그때까지의 최고 기록.
## 판이 끝날 때는 레벨과 기록이 이미 바뀌어 있어서 시작할 때 적어 둔다.

enum Kind {
	REAL,  ## 실전 (보상과 기록이 있다)
	TRIAL,  ## 체험에서 튜토리얼 뒤에 해 보는 한 판
	LESSON,  ## 캐릭터 튜토리얼
	TUTORIAL,  ## 규칙 튜토리얼
}

var session: GameSession
var character: CharacterData
var kind: Kind = Kind.REAL
## 체험으로 열었다 (LESSON과 TRIAL 모두).
var from_trial: bool = false
var level: int = 1
var board_stage: int = 1
## 이 판 전까지의 전체 최고 기록과 이 캐릭터의 최고 기록.
var best: int = 0
var character_best: int = 0


## 보상과 상관없이 마음대로 하는 판인지 (튜토리얼이 끼어들지 않아 조작 기록으로 되살릴 수 있다).
func is_free_play() -> bool:
	return kind == Kind.REAL or kind == Kind.TRIAL


func character_name() -> String:
	return character.display_name if character != null else "없음"

class_name SkillDemoBook
extends Resource
## 능력 미리보기 대본 모음과 진행 수치 (resources/skill_demos.tres, E65).

@export var demos: Array[SkillDemo] = []
@export_group("Board")
@export var board_size: int = 5
## 씨앗이 다 자라는 시간(초). 짧게 두어 판이 금방 다시 찬다.
@export var refill_time: float = 2.0
@export_group("Pace")
## 한 수 사이 시간, "." 쉬는 시간, 시작 전과 끝난 뒤에 보여 주는 시간(초).
@export var step_time: float = 0.24
@export var pause_time: float = 0.35
@export var intro_time: float = 0.35
@export var outro_time: float = 0.9
## 누르고 있는 시간.
@export var hold_time: float = 1.2
## 대본 뒤에 이어서 두는 시간의 아래 · 위 한도 (능력 효과가 남아 있으면 위 한도까지).
@export var min_time: float = 4.0
@export var max_time: float = 8.0
@export_group("Path")
## 이어서 둘 때 길을 찾는 깊이와 살펴보는 수.
@export var plan_depth: int = 6
@export var plan_nodes: int = 1200


## 그 캐릭터의 대본 (없으면 기본 대본).
func find(id: StringName) -> SkillDemo:
	var common: SkillDemo = null
	for demo: SkillDemo in demos:
		if demo.character_id == id:
			return demo
		if demo.character_id == &"":
			common = demo
	return common


func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for demo: SkillDemo in demos:
		problems.append_array(demo.validate(board_size))
	if find(&"") == null:
		problems.append("no common demo")
	return problems

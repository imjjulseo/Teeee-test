class_name CharacterSettleStep
extends TutorialStep
## 캐릭터 튜토리얼 "준비 끝" 바로 앞: 능력 효과가 아직 남았으면 끝날 때까지 이어서 해 보게 한다 (기획서 8.8장, E56).
## 시계공 정지가 풀릴 때, 조커 와일드를 다 썼을 때처럼 효과가 끝나는 모습까지 보고 실전으로 넘어간다.
## 남은 효과는 Ability.lesson_busy가 정한다. 효과가 없으면 바로 다음 단계.
## 기다리는 동안 캐릭터 족보는 처음부터 (다시 발동해 끝없이 이어지지 않게).

## 직접 해 보기 설명 (비면 기다리기만 한다).
@export_multiline var text: String = ""
## 효과가 끝난 뒤 "준비 끝"까지 쉬는 시간(초). 효과가 끝나는 모습을 보고 손을 뗄 틈 (E56).
@export var end_pause: float = 1.2

var _wait: float = -1.0


func start(director: TutorialDirector) -> void:
	_wait = -1.0
	var session: GameSession = director.session
	session.ability_paused = false
	if not session.ability.lesson_busy():
		director.finish_step()
		return
	session.reset_ability_condition()
	if not text.is_empty():
		director.act(director.lesson_head(), director.fill(text), PackedStringArray(["chr"]))
	director.begin_free(true, _hint_filter(director))


func tick(director: TutorialDirector, delta: float) -> void:
	if _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0:
			director.finish_step()
		return
	if director.session.ability.lesson_busy():
		return
	director.end_free()
	director.clear_guide_marks()
	_wait = end_pause


func is_finishing() -> bool:
	return _wait >= 0.0


## 힌트: 족보 점수 배율이 걸려 있으면(올인) 족보를 채우는 매치, 아니면 아무 매치.
func _hint_filter(director: TutorialDirector) -> Callable:
	if director.session.ability.score_multiplier_hint() <= 1:
		return Callable()
	return func(plan: MatchPlanner.Plan) -> bool: return director.recipe_nexts().has(plan.color)

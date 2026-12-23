class_name WildAbility
extends Ability
## 조커 "와일드": 발동하면 와일드 charges_per_trigger번이 쌓인다 (누적 가능). 와일드가 있으면 다음 매치 1번이
## 색과 무관하게 모든 족보를 한 칸씩 진행시킨다. 캐릭터 족보는 평소처럼 깬 색으로 진행한다.

@export var charges_per_trigger: int = 3

## 업적 지표: 와일드 한 번에 완성한 족보 수 (가장 큰 값), 한 판에 와일드로 완성한 족보 수 (누적).
const METRIC_WILD_RECIPES: StringName = &"joker_wild_recipes"
const METRIC_WILD_RECIPES_TOTAL: StringName = &"joker_wild_recipes_total"

var charges: int = 0


func trigger(_session: GameSession) -> String:
	charges += charges_per_trigger
	return "와일드 %d회 준비" % charges


func override_clear(session: GameSession, _color: int) -> RecipeSet.ClearOutcome:
	if charges <= 0:
		return null
	charges -= 1
	var outcome: RecipeSet.ClearOutcome = session.recipes.apply_wild()
	session.metrics.record_max(METRIC_WILD_RECIPES, outcome.completed_slots.size())
	session.metrics.add(METRIC_WILD_RECIPES_TOTAL, outcome.completed_slots.size())
	return outcome


## 남은 와일드 (한 번 발동이 채우는 칸 수보다 많이 쌓이면 칸도 늘어난다).
func status_pips() -> Vector2i:
	return Vector2i(charges, maxi(charges, charges_per_trigger)) if charges > 0 else Vector2i.ZERO


## 남은 와일드를 다 쓸 때까지.
func lesson_busy() -> bool:
	return charges > 0


## 남은 와일드는 칸으로만 보인다 (글은 비움).
func status_text() -> String:
	return ""

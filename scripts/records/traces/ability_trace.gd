class_name AbilityTrace
extends RunTrace
## 능력 지표: 발동한 때, 효과 동안 얻은 점수와 완성한 족보, 능력과 업적이 남긴 지표 전부.

var _first_at: float = -1.0
var _last_at: float = -1.0
var _shortest: float = INF
var _last_score: int = 0
var _effect_score: int = 0
var _effect_recipes: int = 0


func _connect() -> void:
	session.ability_triggered.connect(_on_ability_triggered)
	session.score_changed.connect(_on_score_changed)
	session.recipes_updated.connect(_on_recipes_updated)


func _on_ability_triggered(_message: String) -> void:
	if _first_at < 0.0:
		_first_at = now()
	else:
		_shortest = minf(_shortest, now() - _last_at)
	_last_at = now()


func _on_score_changed(score: int) -> void:
	_effect_score += score - _last_score if _in_effect() else 0
	_last_score = score


func _on_recipes_updated(_recipes: RecipeSet, outcome: RecipeSet.ClearOutcome) -> void:
	_effect_recipes += outcome.completed_slots.size() if _in_effect() else 0


## 지속 효과가 켜져 있는지.
func _in_effect() -> bool:
	return session.ability != null and session.ability.effect_remaining() > 0.0


func fill(row: Dictionary) -> void:
	row["발동"] = session.stats.ability_triggers
	row["첫 발동 초"] = RunTrace.seconds(_first_at)
	row["발동 사이 최단 초"] = RunTrace.seconds(_shortest)
	row["효과 동안 점수"] = _effect_score
	row["효과 동안 족보"] = _effect_recipes
	session.metrics.fill_from_session(session)
	var values: Dictionary[StringName, int] = session.metrics.all()
	row["같은 색 이어 매치"] = values.get(PlaySkillMetrics.COLOR_STREAK, 0)
	row["1초 아래에서 살아난 수"] = values.get(PlaySkillMetrics.CLUTCH_MATCHES, 0)
	row["족보를 채우며 이어 매치"] = values.get(PlaySkillMetrics.USEFUL_STREAK, 0)
	row["반대로 왕복"] = values.get(HabitMetrics.REVERSE_MOVES, 0)
	row["왼쪽 오른쪽 번갈아 매치"] = values.get(HabitMetrics.HALF_ALTERNATE, 0)
	row["깬 블록"] = session.stats.blocks_cleared
	row["지표 전부"] = Records.text_of(values)

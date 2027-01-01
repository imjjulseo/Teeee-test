class_name RecipeTrace
extends RunTrace
## 족보 지표: 길이마다 완성 수 · 점수 · 걸린 시간, 함께 완성, 이어 완성, 채우지 못한 매치.

const LENGTHS: Array[int] = [2, 3, 4, 5]
const LONG_LENGTH: int = 4

var _times: PackedFloat32Array = PackedFloat32Array()
var _count: Dictionary[int, int] = {}
var _points: Dictionary[int, int] = {}
var _took: Dictionary[int, float] = {}
## 슬롯마다 지금 족보가 나온 시각.
var _since: Dictionary[int, float] = {}
var _together: Dictionary[int, int] = {}
var _one_color: int = 0
var _long_run: int = 0
var _long_best: int = 0
var _idle_matches: int = 0


func _connect() -> void:
	session.recipes_updated.connect(_on_recipes_updated)
	session.metrics.player_matched.connect(_on_player_matched)


func _on_player_matched(_color: int, outcome: RecipeSet.ClearOutcome) -> void:
	_idle_matches += 1 if outcome.advanced_slots.is_empty() else 0


func _on_recipes_updated(_recipes: RecipeSet, outcome: RecipeSet.ClearOutcome) -> void:
	var completed: int = outcome.completed_slots.size()
	if completed == 0:
		return
	_together[completed] = _together.get(completed, 0) + 1
	for i: int in completed:
		var recipe: RecipeSet.Recipe = outcome.completed_recipes[i]
		var length: int = recipe.length()
		_times.append(now())
		_count[length] = _count.get(length, 0) + 1
		_points[length] = _points.get(length, 0) + outcome.completed_points[i]
		_took[length] = _took.get(length, 0.0) + now() - _since.get(outcome.completed_slots[i], 0.0)
		_since[outcome.completed_slots[i]] = now()
		_one_color += 1 if recipe.colors.count(recipe.colors[0]) == length else 0
		_long_run = _long_run + 1 if length >= LONG_LENGTH else 0
		_long_best = maxi(_long_best, _long_run)


func fill(row: Dictionary) -> void:
	row["족보"] = session.stats.recipes_completed
	for length: int in LENGTHS:
		row["%d칸 족보" % length] = _count.get(length, 0)
		row["%d칸 점수" % length] = _points.get(length, 0)
		row["%d칸 걸린 초" % length] = RunTrace.seconds(_took[length] / _count[length]) if _count.has(length) else ""
	row["2장 함께 완성"] = _together.get(2, 0)
	row["3장 함께 완성"] = _together.get(3, 0)
	row["첫 족보 초"] = RunTrace.seconds(_times[0]) if not _times.is_empty() else ""
	for mark: float in config.early_marks:
		row["%d초 안 족보" % int(mark)] = _completed_within(mark)
	row["10초 안 최다 족보"] = RunTrace.busiest(_times, config.burst_seconds)
	row["한 색 족보"] = _one_color
	row["4칸만 이어 완성"] = _long_best
	row["족보를 못 채운 매치"] = _idle_matches


func _completed_within(limit: float) -> int:
	var count: int = 0
	for time: float in _times:
		count += 1 if time <= limit else 0
	return count

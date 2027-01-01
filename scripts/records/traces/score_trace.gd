class_name ScoreTrace
extends RunTrace
## 점수 지표: 언제 얼마를 얻었는지.

var _times: PackedFloat32Array = PackedFloat32Array()
var _gains: PackedInt32Array = PackedInt32Array()
var _last: int = 0


func _connect() -> void:
	session.score_changed.connect(_on_score_changed)


func _on_score_changed(score: int) -> void:
	_times.append(now())
	_gains.append(score - _last)
	_last = score


func fill(row: Dictionary) -> void:
	row["족보 점수"] = session.stats.recipe_points
	row["족보 밖 점수"] = session.stats.bonus_points
	row["30초 안 점수"] = _gained_between(0.0, 30.0)
	row["60초 안 점수"] = _gained_between(0.0, 60.0)
	row["마지막 10초 점수"] = _gained_between(now() - config.burst_seconds, now())
	var best: int = 0
	for gain: int in _gains:
		best = maxi(best, gain)
	row["한 번에 얻은 최대 점수"] = best


func _gained_between(from: float, to: float) -> int:
	var sum: int = 0
	for i: int in _times.size():
		sum += _gains[i] if _times[i] >= from and _times[i] <= to else 0
	return sum

class_name TimeTrace
extends RunTrace
## 시간 지표: 남은 시간의 흐름, 매치로 번 시간, 위태롭게 버틴 시간.

var _remaining_marks: PackedStringArray = PackedStringArray()
var _next_mark: float = 0.0
var _gained: float = 0.0
var _danger: float = 0.0
var _first_revive_at: float = -1.0


func _connect() -> void:
	_next_mark = config.sample_interval
	session.time_gained.connect(_on_time_gained)
	session.time_up.connect(_on_time_up)


func _on_time_gained(seconds: float) -> void:
	_gained += seconds


func _on_time_up() -> void:
	if _first_revive_at < 0.0:
		_first_revive_at = now()


func sample(delta: float) -> void:
	if session.remaining_time() < config.danger_seconds:
		_danger += delta
	while now() >= _next_mark:
		_remaining_marks.append(str(roundi(session.remaining_time())))
		_next_mark += config.sample_interval


func fill(row: Dictionary) -> void:
	row["판 길이 초"] = RunTrace.seconds(now())
	row["부활 없이 버틴 초"] = RunTrace.seconds(_first_revive_at if _first_revive_at >= 0.0 else now())
	row["번 시간 초"] = RunTrace.seconds(_gained)
	row["가장 많이 남긴 초"] = RunTrace.seconds(session.stats.max_remaining)
	row["10초 아래로 버틴 초"] = RunTrace.seconds(_danger)
	row["30초마다 남은 시간"] = " / ".join(_remaining_marks)

class_name MoveTrace
extends RunTrace
## 이동 지표: 되돌림 · 이어 움직임 · 멈춰 생각함 · 밟은 칸.

## 일지(PlayDiary)도 읽는 칸.
const REVERSED: String = "바로 되돌린 이동"

var _last_dir: Vector2i = Vector2i.ZERO
var _last_at: float = -1.0
var _reversed: int = 0
## 지금 이어진 수와 가장 긴 수: 되돌리지 않고 / 쉬지 않고 / 한 방향으로 / 밟은 칸을 다시 밟지 않고.
var _forward: int = 0
var _forward_best: int = 0
var _rush: int = 0
var _rush_best: int = 0
var _straight: int = 0
var _straight_best: int = 0
var _fresh: Dictionary[Vector2i, int] = {}
var _fresh_from: int = 0
var _fresh_best: int = 0
var _visited: Dictionary[Vector2i, bool] = {}
var _steps: int = 0
## 멈췄다가 움직인 수, 그 뒤 매치까지 쓴 이동의 합과 횟수.
var _thinks: int = 0
var _think_from: int = -1
var _think_moves: int = 0
var _think_matches: int = 0


func _connect() -> void:
	session.move_started.connect(_on_move_started)
	session.matched.connect(_on_matched)


func _on_move_started(result: Board.MoveResult) -> void:
	var at: float = now()
	_note_pause(at)
	_visited[result.from] = true
	_visited[result.to] = true
	_count_fresh(result)
	_steps += 1
	if not result.is_jump():
		var dir: Vector2i = result.to - result.from
		var back: bool = dir == -_last_dir
		_reversed += 1 if back else 0
		_forward = 1 if back else _forward + 1
		_forward_best = maxi(_forward_best, _forward)
		_straight = _straight + 1 if dir == _last_dir else 1
		_straight_best = maxi(_straight_best, _straight)
		_last_dir = dir
	_rush = _rush + 1 if _last_at >= 0.0 and at - _last_at <= config.rush_gap else 1
	_rush_best = maxi(_rush_best, _rush)
	_last_at = at


func _note_pause(at: float) -> void:
	if _last_at >= 0.0 and at - _last_at >= config.think_gap:
		_thinks += 1
		_think_from = session.stats.moves


## 밟은 칸을 다시 밟지 않고 이은 길이: 마지막으로 겹친 칸 다음부터 센다.
func _count_fresh(result: Board.MoveResult) -> void:
	if _fresh.is_empty():
		_fresh[result.from] = -1
	if _fresh.has(result.to):
		_fresh_from = maxi(_fresh_from, _fresh[result.to] + 1)
	_fresh[result.to] = _steps
	_fresh_best = maxi(_fresh_best, _steps - _fresh_from + 1)


func _on_matched(_center: Vector2i, _color: int, _cells: Array[Vector2i]) -> void:
	if _think_from < 0:
		return
	_think_matches += 1
	_think_moves += session.stats.moves - _think_from
	_think_from = -1


func fill(row: Dictionary) -> void:
	row["이동"] = session.stats.moves
	row["막힌 이동"] = session.stats.blocked_moves
	row[REVERSED] = _reversed
	row["되돌리지 않고 이어"] = _forward_best
	row["쉬지 않고 이어"] = _rush_best
	row["한 방향으로 이어"] = _straight_best
	row["밟은 칸"] = _visited.size()
	row["다시 밟지 않고 이어"] = _fresh_best
	row["멈춰 생각한 수"] = _thinks
	row["생각한 뒤 매치까지 이동"] = snappedf(float(_think_moves) / _think_matches, 0.01) if _think_matches > 0 else ""

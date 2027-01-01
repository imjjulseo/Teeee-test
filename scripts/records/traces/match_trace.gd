class_name MatchTrace
extends RunTrace
## 매치 지표: 색 · 간격 · 자리 · 매치까지 쓴 이동. 플레이어가 움직여 만든 매치만 센다 (능력이 판 밖에서 깬 것 제외).

const ROUND_COLORS: int = 4

var _times: PackedFloat32Array = PackedFloat32Array()
var _by_color: Dictionary[int, int] = {}
var _moves_at_last: int = 0
var _one_move: int = 0
var _beside_wall: int = 0
## 같은 자리에서 이어 한 매치, 네 색을 돌아가며 한 매치, 한 색을 빼고 이어 한 매치 (지금 이어진 수와 가장 긴 수).
var _last_spot: Vector2i = Vector2i(-1, -1)
var _same_spot: int = 0
var _same_spot_best: int = 0
var _recent: PackedInt32Array = PackedInt32Array()
var _rounds: int = 0
var _since_color: Dictionary[int, int] = {}
var _missing_best: int = 0
## 가장 길게 매치가 없던 시간과 그것이 시작된 때.
var _gap_best: float = 0.0
var _gap_from: float = 0.0


func _connect() -> void:
	session.matched.connect(_on_matched)


func _on_matched(center: Vector2i, color: int, _cells: Array[Vector2i]) -> void:
	_note_gap(now())
	_times.append(now())
	_by_color[color] = _by_color.get(color, 0) + 1
	_one_move += 1 if session.stats.moves - _moves_at_last <= 1 else 0
	_moves_at_last = session.stats.moves
	var edge: int = session.board.size - 2
	_beside_wall += 1 if center.x <= 1 or center.y <= 1 or center.x >= edge or center.y >= edge else 0
	_same_spot = _same_spot + 1 if center == _last_spot else 1
	_same_spot_best = maxi(_same_spot_best, _same_spot)
	_last_spot = center
	_count_rounds(color)
	_count_missing(color)


## 서로 다른 네 색을 이어서 매치하면 한 바퀴.
func _count_rounds(color: int) -> void:
	if _recent.has(color):
		_recent = _recent.slice(_recent.find(color) + 1)
	_recent.append(color)
	if _recent.size() == ROUND_COLORS:
		_rounds += 1
		_recent.clear()


## 어떤 색이 나오지 않은 채 이어진 매치 수 가운데 가장 긴 것.
func _count_missing(color: int) -> void:
	for other: int in session.get_config().color_count:
		_since_color[other] = 0 if other == color else _since_color.get(other, 0) + 1
		_missing_best = maxi(_missing_best, _since_color[other])


func _note_gap(until: float) -> void:
	var from: float = _times[_times.size() - 1] if not _times.is_empty() else 0.0
	if until - from > _gap_best:
		_gap_best = until - from
		_gap_from = from


func fill(row: Dictionary) -> void:
	_note_gap(now())
	var stats: SessionStats = session.stats
	row["매치"] = stats.matches
	for color: int in Board.COLOR_NAMES.size():
		row["%s 매치" % Board.COLOR_NAMES[color]] = _by_color.get(color, 0)
	row["첫 매치 초"] = RunTrace.seconds(_times[0]) if not _times.is_empty() else ""
	row["마지막 매치 뒤 초"] = RunTrace.seconds(now() - _times[_times.size() - 1]) if not _times.is_empty() else ""
	row["가장 긴 매치 공백 초"] = RunTrace.seconds(_gap_best)
	row["매치 공백 시작 초"] = RunTrace.seconds(_gap_from)
	row["10초 안 최다 매치"] = RunTrace.busiest(_times, config.burst_seconds)
	row["한 번 움직여 매치"] = _one_move
	row["1~4수 매치"] = stats.match_moves[0]
	row["5~7수 매치"] = stats.match_moves[1]
	row["8수 넘는 매치"] = stats.match_moves[2]
	row["매치당 이동"] = snappedf(stats.average_match_moves(), 0.01)
	row["벽 옆 매치"] = _beside_wall
	row["같은 자리 이어 매치"] = _same_spot_best
	row["네 색 돌기"] = _rounds
	row["한 색 빼고 이어 매치"] = _missing_best

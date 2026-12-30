class_name HabitMetrics
extends RefCounted
## 히든 업적이 보는 조작 습관 지표 (기획서 8.7장, 업적 사양 12/09). RunMetrics가 구성으로 갖고, 세션이 알린 사건을 세어 남긴다.
## 모르면 거의 나오지 않고 알면 쉽게 되는 동작만 고른다 (E70).
## - 공회전: 직전 이동의 반대 방향으로 reverse_gap초 안에 이어 움직인 수 (가장 큰 값, 첫 이동이 1).
## - 왼손 오른손: 판 왼쪽 반과 오른쪽 반을 번갈아 매치한 수 (가장 큰 값). 가운데 열의 매치는 끊는다.
## 벽에 막힌 이동 수(돌머리 수련)는 SessionStats.blocked_moves를 RunMetrics가 판 끝에 채운다.

const REVERSE_MOVES: StringName = &"hidden_rev_moves"
const HALF_ALTERNATE: StringName = &"hidden_half_alternate"

const LEFT_HALF: int = -1
const RIGHT_HALF: int = 1
const NO_HALF: int = 0

## 반대 방향 이동이 이어진 것으로 치는 간격(초). 값은 AchievementBook.reverse_gap (판 시작 때 GameController가 넣는다).
var reverse_gap: float = 0.4

var _last_dir: Vector2i = Vector2i.ZERO
var _last_move_at: float = -INF
var _reverse_run: int = 0
var _last_half: int = NO_HALF
var _alternate_run: int = 0


## 받아들여진 이동 한 번. at = 실제 플레이 시각(초, 시간 정지 능력 중에도 흐른다).
func on_move(metrics: RunMetrics, dir: Vector2i, at: float) -> void:
	var reversed: bool = dir == -_last_dir and at - _last_move_at <= reverse_gap
	_reverse_run = _reverse_run + 1 if reversed else 1
	_last_dir = dir
	_last_move_at = at
	metrics.record_max(REVERSE_MOVES, _reverse_run)


## 플레이어 자리의 매치 한 번. column = 매치한 자리의 열, width = 판 너비.
func on_player_match(metrics: RunMetrics, column: int, width: int) -> void:
	var half: int = signi(column - width / 2)
	if half == NO_HALF:
		_alternate_run = 0
	else:
		_alternate_run = _alternate_run + 1 if half == -_last_half else 1
		metrics.record_max(HALF_ALTERNATE, _alternate_run)
	_last_half = half

class_name NavigatorAbility
extends Ability
## 항해사 (상시): 판 끝과 끝이 이어진다. 벽 밖으로 나가면 반대편 칸으로 나오고, 매치 판정도 반대편 칸을 이웃으로 본다.
## 가장자리 칸에서 매치하면 매치 시간 + edge_bonus_time초, 그 매치로 완성한 족보 점수 × edge_multiplier (1128j).

@export var edge_bonus_time: float = 3.0
@export var edge_multiplier: float = 2.0

## 업적 지표: 벽 넘기 횟수, 가장자리 칸에서 한 매치 수.
const METRIC_WRAPS: StringName = &"navigator_wraps"
const METRIC_EDGE_MATCHES: StringName = &"navigator_edge_matches"


func setup(session: GameSession) -> void:
	session.board.wraps_edges = true


func on_move(session: GameSession, result: Board.MoveResult) -> void:
	if result.wrapped:
		session.metrics.add(METRIC_WRAPS)


func modify_match_time(session: GameSession, seconds: float, _found: MatchRule.Found) -> float:
	return seconds + edge_bonus_time if on_edge(session.board) else seconds


func on_match(session: GameSession, _color: int, _cells: Array[Vector2i]) -> void:
	if on_edge(session.board):
		session.metrics.add(METRIC_EDGE_MATCHES)


## 가장자리에 서서 한 매치로 완성한 족보는 점수 × edge_multiplier.
func modify_outcome(session: GameSession, outcome: RecipeSet.ClearOutcome) -> void:
	if on_edge(session.board):
		outcome.scale_completed(edge_multiplier)


## 플레이어가 판 가장자리 칸에 있는지.
static func on_edge(board: Board) -> bool:
	var pos: Vector2i = board.player_pos
	var last: int = board.size - 1
	return pos.x == 0 or pos.y == 0 or pos.x == last or pos.y == last


## 튜토리얼 힌트: 가장자리 칸에 서서 하는 매치.
func prefers_hint(session: GameSession, _color: int, center: Vector2i, _goal: int) -> bool:
	var last: int = session.board.size - 1
	return center.x == 0 or center.y == 0 or center.x == last or center.y == last


func status_text() -> String:
	return "끝과 끝 연결"
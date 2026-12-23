class_name AlchemistAbility
extends Ability
## 연금술사 "연금술" (1128j): 가장 많이 진행된 족보(진행 비율, 같으면 앞 슬롯)의 다음 색으로 다 자란 블록 count개를 바꾼다.
## 플레이어 바로 옆(거리 1 이하)은 빼고 플레이어와 가까운 블록부터 (같은 거리면 무작위, 능력 RNG). 이미 그 색인 블록·씨앗은 건너뛴다.
## 금화는 그대로. 바꾼 뒤 자동 판정 없음.

@export var count: int = 5
## 연금술 뒤 이 수 안에 완성한 족보를 업적으로 센다 (12/06 업적 조정: 3수 → 5수).
@export var quick_moves: int = 5

## 업적 지표: 연금술 뒤 quick_moves수 안에 완성한 족보 수 (누적), 연금술 직후 다음 매치로 4칸 족보를 완성한 횟수.
const METRIC_QUICK_RECIPES: StringName = &"alchemist_quick_recipes"
const METRIC_NEXT_LONG: StringName = &"alchemist_next_long"
## 바꾼 색으로 매치한 수 (캐릭터 튜토리얼 목표).
const METRIC_CHANGED_MATCHES: StringName = &"alchemist_changed_matches"

## 마지막으로 바꾼 색 (바꾼 적 없으면 NO_COLOR).
var changed_color: int = Board.NO_COLOR
## 마지막 연금술 뒤 움직인 수 (연금술한 적 없으면 -1).
var _moves_since: int = -1
## 연금술 뒤 아직 매치하지 않았다 (다음 매치의 족보를 본다).
var _waiting_next_match: bool = false
## 방금 바꾼 칸 (다음 이동 전까지 빛나게 보여 준다).
var _glow_cells: Array[Vector2i] = []


func trigger(session: GameSession) -> String:
	var recipes: RecipeSet = session.recipes
	var target: int = recipes.recipes[recipes.most_advanced_slot()].next_color()
	var picked: Array[Vector2i] = _pick_cells(session.board, target, session.get_rng())
	for pos: Vector2i in picked:
		session.board.recolor_block(pos, target)
	changed_color = target
	_moves_since = 0
	_waiting_next_match = true
	_glow_cells = picked.duplicate()
	session.notify_marks_changed()  # 튜토리얼이 강조를 다시 그리게 알린다
	if not picked.is_empty():
		session.cells_changed.emit(picked)
	return "블록 %d개를 필요한 색으로 바꿨어요" % picked.size()


func on_move(session: GameSession, _result: Board.MoveResult) -> void:
	if _moves_since >= 0:
		_moves_since += 1
	if not _glow_cells.is_empty():
		_glow_cells.clear()
		session.notify_marks_changed()


## 튜토리얼 설명 중에만: 바꾼 블록이 다음 이동 전까지 강조된다 (실전 판에는 없다).
func lesson_marks() -> Array[BoardMark]:
	var marks: Array[BoardMark] = []
	for pos: Vector2i in _glow_cells:
		marks.append(BoardMark.at_cell(BoardMark.Kind.TARGET, pos))
	return marks


func on_match(session: GameSession, color: int, _cells: Array[Vector2i]) -> void:
	if color == changed_color:
		session.metrics.add(METRIC_CHANGED_MATCHES)


func modify_outcome(session: GameSession, outcome: RecipeSet.ClearOutcome) -> void:
	var completed: int = outcome.completed_slots.size()
	if completed > 0 and _moves_since >= 0 and _moves_since <= quick_moves:
		session.metrics.add(METRIC_QUICK_RECIPES, completed)
	if _waiting_next_match:
		_waiting_next_match = false
		if outcome.completed_recipes.any(func(recipe: RecipeSet.Recipe) -> bool: return recipe.length() == 4):
			session.metrics.add(METRIC_NEXT_LONG)


## 튜토리얼 힌트: 바꾼 색이나 캐릭터 족보 다음 색으로 하는 매치.
func prefers_hint(session: GameSession, color: int, _center: Vector2i, _goal: int) -> bool:
	return color == changed_color or Ability.needs_for_condition(session, color)


## 바꿀 블록: 플레이어와 거리 2 이상인 다 자란 블록 중 target이 아닌 것, 가까운 순 (같은 거리는 무작위).
func _pick_cells(board: Board, target: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	for pos: Vector2i in board.positions_of_type(Board.CellType.COLOR_BLOCK):
		if board.get_color(pos) != target and _distance_to_players(board, pos) > 1:
			candidates.append(pos)
	GameRng.shuffle(candidates, rng)
	var order: Dictionary[Vector2i, int] = {}
	for i: int in candidates.size():
		order[candidates[i]] = i
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = _distance_to_players(board, a)
		var db: int = _distance_to_players(board, b)
		return da < db or (da == db and order[a] < order[b]))
	return candidates.slice(0, count)


## 가장 가까운 플레이어와의 거리 (양손잡이는 둘).
static func _distance_to_players(board: Board, pos: Vector2i) -> int:
	var best: int = Board.distance(pos, board.player_pos)
	for i: int in board.player_count():
		best = mini(best, Board.distance(pos, board.player_position(i)))
	return best

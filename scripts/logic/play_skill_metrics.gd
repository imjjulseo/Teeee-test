class_name PlaySkillMetrics
extends RefCounted
## 한 판 안의 실력·선택을 보는 공통 업적 지표 (기획서 8.6장, 업적 조정 12/06). RunMetrics가 구성으로 갖고,
## 세션이 알린 사건을 세어 RunMetrics에 남긴다. 판 공통 규칙만 보고 캐릭터는 보지 않는다 (색 무관 매치만 능력 훅으로).
## - 한 색 몰이: 같은 색 매치가 이어진 수 (가장 큰 값). 색 무관 매치(피의 시간)는 끊는다.
## - 벼랑 끝: 남은 시간 clutch_seconds초 미만에서 매치해 시간을 얻은 수.
## - 동시 완성: 족보 2개 이상을 한 번에 완성한 수, 한 번에 완성한 가장 많은 족보 수.
## - 금화 사냥: 금화 연속(CoinSystem.chain)의 가장 큰 값.
## - 헛매치 없이: 족보를 한 칸이라도 채운 매치가 이어진 수 (가장 큰 값).
## - 판 일주: 판의 모든 칸을 밟은 바퀴 수 (다 밟으면 처음부터 다시 센다, 시작 칸 포함).
## - 한붓 그리기: 매치와 매치 사이에 같은 칸을 두 번 밟지 않은 구간이 이어진 수 (가장 큰 값).
## 매치는 플레이어 자리의 매치만 센다 (능력이 매치 밖에서 깬 블록은 세지 않는다).

const COLOR_STREAK: StringName = &"skill_color_streak"
const CLUTCH_MATCHES: StringName = &"skill_clutch_matches"
const MULTI_COMPLETIONS: StringName = &"skill_multi_completions"
const COMPLETIONS_ONCE: StringName = &"skill_completions_once"
const COIN_CHAIN: StringName = &"skill_coin_chain"
const USEFUL_STREAK: StringName = &"skill_useful_streak"
const LAPS: StringName = &"skill_laps"
const CLEAN_PATH_STREAK: StringName = &"skill_clean_path_streak"

## "벼랑 끝"으로 치는 남은 시간(초). 값은 AchievementBook.clutch_seconds (판 시작 때 GameController가 넣는다).
var clutch_seconds: float = 1.0

var _last_color: int = Board.NO_COLOR
var _color_streak: int = 0
var _useful_streak: int = 0
var _lap_cells: Dictionary[Vector2i, bool] = {}
var _path_cells: Dictionary[Vector2i, bool] = {}
var _path_dirty: bool = false
var _clean_streak: int = 0


## 플레이어가 pos 칸에 섰다 (판 시작 자리, 이동, 순간이동). cell_count = 판의 칸 수.
func on_visit(metrics: RunMetrics, pos: Vector2i, cell_count: int) -> void:
	_lap_cells[pos] = true
	if _lap_cells.size() >= cell_count:
		_lap_cells.clear()
		metrics.add(LAPS)
	if _path_cells.has(pos):
		_path_dirty = true
	_path_cells[pos] = true


## 플레이어 자리의 매치 한 번. has_color = 색으로 판정한 매치 (Ability.match_has_color), remaining_before = 시간을 얻기 전
## 남은 시간, filled = 이 매치로 족보가 한 칸이라도 찼다. pos = 매치한 자리 (한붓 그리기 새 구간의 시작).
func on_player_match(metrics: RunMetrics, color: int, has_color: bool, remaining_before: float, gained: float,
		filled: bool, pos: Vector2i) -> void:
	_count_color(metrics, color, has_color)
	if gained > 0.0 and remaining_before < clutch_seconds:
		metrics.add(CLUTCH_MATCHES)
	_useful_streak = _useful_streak + 1 if filled else 0
	if _useful_streak > 0:
		metrics.record_max(USEFUL_STREAK, _useful_streak)
	_clean_streak = 0 if _path_dirty else _clean_streak + 1
	if _clean_streak > 0:
		metrics.record_max(CLEAN_PATH_STREAK, _clean_streak)
	_path_cells.clear()
	_path_cells[pos] = true
	_path_dirty = false


## 족보 진행 결과 한 번 (매치든 능력이든).
func on_outcome(metrics: RunMetrics, outcome: RecipeSet.ClearOutcome) -> void:
	var completed: int = outcome.completed_slots.size()
	if completed <= 0:
		return
	metrics.record_max(COMPLETIONS_ONCE, completed)
	if completed >= 2:
		metrics.add(MULTI_COMPLETIONS)


## 금화를 주웠다 (chain = 연속 횟수).
func on_coin_chain(metrics: RunMetrics, chain: int) -> void:
	if chain > 0:
		metrics.record_max(COIN_CHAIN, chain)


func _count_color(metrics: RunMetrics, color: int, has_color: bool) -> void:
	if not has_color:
		_color_streak = 0
		_last_color = Board.NO_COLOR
		return
	_color_streak = _color_streak + 1 if color == _last_color else 1
	_last_color = color
	metrics.record_max(COLOR_STREAK, _color_streak)

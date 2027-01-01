class_name RunMetrics
extends RefCounted
## 한 판의 업적 지표 (기획서 8.6 · 8.7장, 별첨 B). 이름(StringName) → 정수.
## 능력은 자기 지표를 add(누적) / record_max(한 번에 가장 큰 값)로 남기고, 판이 끝나면 AchievementTracker가
## 업적 목표와 비교한다. 업적 데이터(achievements.tres)가 같은 이름을 쓴다. 판 공통 지표(점수·매치·족보·벽에 막힌 수)는
## 판이 끝날 때 SessionStats에서 채운다 (fill_from_session). 실력 업적은 PlaySkillMetrics, 히든 업적의 조작 습관은 HabitMetrics가 센다.
## 능력이 남길 때마다 changed를 보낸다 (캐릭터 튜토리얼이 목표·처음 보는 순간으로 쓴다, 8.8장).

## add / record_max 한 번: amount = 더한 값 또는 이번에 잰 값 (record_max는 최댓값이 바뀌지 않아도 보낸다).
signal changed(key: StringName, amount: int)
## 플레이어 자리의 매치 한 번이 족보까지 처리됐다 (테스트 기록의 MatchTrace · RecipeTrace가 듣는다).
signal player_matched(color: int, outcome: RecipeSet.ClearOutcome)

const SCORE: StringName = &"score"
const MATCHES: StringName = &"matches"
const RECIPES: StringName = &"recipes"
## 벽이나 다른 손에 막힌 이동 수 (히든 업적 "돌머리 수련", 8.7장).
const WALL_BUMPS: StringName = &"hidden_wall_bumps"

## 실력 업적 지표 (한 색 몰이·벼랑 끝·동시 완성·헛매치 없이).
var skill: PlaySkillMetrics = PlaySkillMetrics.new()
## 히든 업적의 조작 습관 지표 (공회전·왼손 오른손).
var habit: HabitMetrics = HabitMetrics.new()

var _values: Dictionary[StringName, int] = {}


func value(key: StringName) -> int:
	return _values.get(key, 0)


## 지금까지 남은 지표 전부 (테스트 기록).
func all() -> Dictionary[StringName, int]:
	return _values.duplicate()


func add(key: StringName, amount: int = 1) -> void:
	_values[key] = value(key) + amount
	changed.emit(key, amount)


## 지금까지 가장 큰 값만 남긴다 ("한 번에 N").
func record_max(key: StringName, amount: int) -> void:
	_values[key] = maxi(value(key), amount)
	changed.emit(key, amount)


## 받아들여진 이동 한 번 (세션이 부른다). at = 실제 플레이 시각(초).
func on_move(dir: Vector2i, at: float) -> void:
	habit.on_move(self, dir, at)


## 플레이어 자리의 매치 한 번 (세션이 부른다, PlaySkillMetrics.on_player_match). column = 매치한 열, width = 판 너비.
func on_player_match(color: int, has_color: bool, remaining_before: float, gained: float, outcome: RecipeSet.ClearOutcome,
		column: int, width: int) -> void:
	skill.on_player_match(self, color, has_color, remaining_before, gained, outcome)
	habit.on_player_match(self, column, width)
	player_matched.emit(color, outcome)


## 판이 끝날 때 판 공통 지표를 채운다.
func fill_from_session(session: GameSession) -> void:
	_values[SCORE] = session.score
	_values[MATCHES] = session.stats.matches
	_values[RECIPES] = session.stats.recipes_completed
	_values[WALL_BUMPS] = session.stats.blocked_moves

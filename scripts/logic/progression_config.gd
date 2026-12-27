class_name ProgressionConfig
extends Resource
## 진행·재화 수치 (기획서 8.2 · 8.4장). 팀 결정 전이라 HTML 값을 쓰는 (임시) 수치이므로 코드에 두지 않는다 (E15).
## 게임 규칙(GameConfig)과 따로 둔다 — 진행·재화 담당이 이 파일만 고친다.

@export_group("Experience Gain")
## 판 하나로 얻는 경험치 = exp_per_minute × 판 길이(분) + exp_score_factor × 점수^exp_score_power (소수점 버림, 1128j E48).
## 판 길이 = 실제 플레이 시간(첫 이동 전·일시정지 제외). 결과까지 간 판만 (튜토리얼·체험 판은 없음).
## 예: 5,000점 · 2분 → 385 × 2 + 0.00144 × 5000^1.5 = 770 + 509 = 1,279. 점수에 1.5제곱을 써서 높은 등급 캐릭터가 분당 보상에서 앞선다.
## 캐릭터 밸런스가 바뀌면 이 계수(와 coins_per_exp · level_coin_ratio)가 다시 맞춰질 수 있다.
@export var exp_per_minute: float = 385.0
@export var exp_score_factor: float = 0.00144
@export var exp_score_power: float = 1.5
## 그 판 기본 제한시간 + 이 시간(초) 이상 플레이한 판만 경험치를 받는다 (그래서 금화 말고는 코인도 없다, E47).
## 실제 플레이 시간 기준 — 매치로 시간을 벌어 기본 제한시간을 넘겨야 한다. 60초 판이면 61초.
@export var exp_extra_play_seconds: float = 1.0

@export_group("Experience Curve")
## 다음 레벨까지 필요한 경험치 (E26, 11/17 확정 E46: 이차 계수 20). 레벨 제한 없음. 누적 Lv20 26,600 · Lv30 65,300 · Lv40 162,000.
## curve_from_level 전: 직선 linear_base + linear_step × (Lv − 1)
## curve_from_level부터: 포물선 curve_base + curve_step × d + curve_square × d² (d = Lv − curve_from_level)
@export var curve_from_level: int = 20
@export var linear_base: int = 500
@export var linear_step: int = 100
@export var curve_base: int = 2400
@export var curve_step: int = 200
@export var curve_square: float = 20.0

@export_group("Level Rewards")
## 레벨마다 보상 하나 (1128j E48): ticket_levels의 레벨은 그 선택권, 나머지 레벨은 코인 (다이아 없음).
## 코인 = 그 레벨까지 오는 데 필요했던 경험치(exp_to_next(Lv − 1)) × level_coin_ratio를 level_coin_step 단위로 반올림
## (Lv2 10 · Lv11 25 · Lv21 40 · Lv31 110 · Lv39 210, Lv40까지 합 2,095).
@export var level_coin_ratio: float = 0.017
@export var level_coin_step: int = 5
## 레벨 → 그 레벨에 오르면 받는 선택권 등급 (CharacterData.Grade, E46):
## Lv5 C · Lv10 B · Lv15 C · Lv20 A · Lv25 B · Lv30 A · Lv35 S · Lv40 S.
@export var ticket_levels: Dictionary[int, int] = {
	5: CharacterData.Grade.RARE, 10: CharacterData.Grade.HERO, 15: CharacterData.Grade.RARE, 20: CharacterData.Grade.LEGEND,
	25: CharacterData.Grade.HERO, 30: CharacterData.Grade.LEGEND, 35: CharacterData.Grade.MYTH, 40: CharacterData.Grade.MYTH,
}

## 경험치 2배 한 개가 차는 시간(초).
func boost_interval() -> int:
	return int(boost_charge_hours * 3600.0)


## 레벨 보상 화면: 적어도 이 레벨까지, 그리고 지금 레벨보다 이만큼 위까지 보인다.
@export var show_levels: int = 40
@export var show_ahead: int = 3

@export_group("Exp Boost")
## 경험치 2배 충전 (E44): 최대 개수와 한 개가 차는 시간(시간 단위). 결과 화면에서 하나 쓰면 그 판 경험치를 한 번 더 얻는다.
@export var boost_max: int = 5
@export var boost_charge_hours: float = 5.0

@export_group("Coins")
## 판 끝 코인 = coins_per_exp × 그 판 경험치 (소수점 버림) + 판에서 주운 금화 (1128j E48). 경험치 2배로 더 얻은 경험치는 코인이 없다.
@export var coins_per_exp: float = 0.047

@export_group("Board Stages")
## 보드 단계 (Lv1부터). 마지막 단계가 본 게임이고, 그보다 높은 레벨도 마지막 단계.
@export var stages: Array[BoardStage] = []

@export_group("Revive")
## 부활 비용 (다이아). 부활 시간은 GameConfig.revive_time.
@export var revive_diamonds: int = 20

@export_group("Gacha")
## 뽑기·다이아 상점·선택권 합성 수치 (레벨 보상 문구에도 쓴다). 비어 있으면 기본값.
@export var gacha: GachaConfig

@export_group("Store")
## 충전(다이아 · 코인 묶음)과 부활 광고 수치 (E66). 비어 있으면 파는 묶음이 없다.
@export var store: StoreConfig


## level에서 다음 레벨까지 필요한 경험치 (직선 → curve_from_level부터 포물선, 내림).
func exp_to_next(level: int) -> int:
	var lv: int = maxi(level, 1)
	if lv < curve_from_level:
		return linear_base + linear_step * (lv - 1)
	var d: int = lv - curve_from_level
	return floori(curve_base + curve_step * d + curve_square * d * d)


## 결과까지 간 판 하나로 얻는 경험치: 판 길이(초) 몫 + 점수 몫 (점수가 음수면 0점으로).
## game_duration = 그 판 기본 제한시간. 플레이 시간이 game_duration + exp_extra_play_seconds보다 짧으면 0.
func exp_for_run(score: int, play_seconds: float, game_duration: float) -> int:
	if not earns_experience(play_seconds, game_duration):
		return 0
	var length_part: float = exp_per_minute * maxf(play_seconds, 0.0) / 60.0
	var score_part: float = exp_score_factor * pow(float(maxi(score, 0)), exp_score_power)
	return floori(length_part + score_part)


## 기본 제한시간 game_duration인 판을 play_seconds초 플레이했을 때 경험치를 받는지.
func earns_experience(play_seconds: float, game_duration: float) -> bool:
	return play_seconds >= game_duration + exp_extra_play_seconds


## 판 끝 코인 (그 판 경험치 몫 + 주운 금화).
func coins_for_run(experience: int, picked_coins: int) -> int:
	return floori(coins_per_exp * maxi(experience, 0)) + picked_coins


## level에 올랐을 때 받는 코인 (선택권 레벨·Lv1은 0).
func coins_for_level(level: int) -> int:
	if level <= 1 or ticket_levels.has(level):
		return 0
	return roundi(level_coin_ratio * exp_to_next(level - 1) / level_coin_step) * level_coin_step


## level에 올랐을 때의 보상 (레벨 보상 화면에서 받는다, E36): 코인 또는 선택권 하나.
func level_up_for(level: int) -> RunRewards.LevelUp:
	return RunRewards.LevelUp.new(level, coins_for_level(level), 0, ticket_levels.get(level, -1))


## level의 보드 단계 (단계 표보다 높으면 마지막 단계). 표가 비어 있으면 null.
func stage_for_level(level: int) -> BoardStage:
	if stages.is_empty():
		return null
	return stages[clampi(level, 1, stages.size()) - 1]


## level의 보드 단계 번호 (1부터, 마지막 단계에서 멈춘다).
func stage_number(level: int) -> int:
	return clampi(level, 1, maxi(stages.size(), 1))


## level 다음 레벨에서 바뀌는 보드 단계 설명. 이미 마지막 단계면 "".
func next_stage_description(level: int) -> String:
	return stages[level].description if level >= 1 and level < stages.size() else ""


## 레벨 보상 화면의 한 레벨 보상 문구 (8.1장): 보드 단계, 레벨업 코인 또는 선택권, 뽑기 단계, 다이아 상점 등급 개방.
func rewards_for_level(level: int) -> PackedStringArray:
	var lines: PackedStringArray = stage_note(level)
	if coins_for_level(level) > 0:
		lines.append("● %d" % coins_for_level(level))
	if ticket_levels.has(level):
		lines.append("%s 선택권" % CharacterData.GRADE_NAMES[ticket_levels[level]])
	lines.append_array(unlock_notes(level))
	return lines


## level에서 바뀌는 보드 규칙 (없으면 빈 배열).
func stage_note(level: int) -> PackedStringArray:
	if level == 1 and not stages.is_empty():
		return PackedStringArray(["시작 보드 / %s" % stages[0].description])
	if level > 1 and level <= stages.size():
		return PackedStringArray(["보드 업그레이드 / %s" % stages[level - 1].description])
	return PackedStringArray()


## level에서 열리는 것: 뽑기 머신 단계, 다이아 상점 등급 (없으면 빈 배열).
func unlock_notes(level: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if gacha == null:
		return lines
	if gacha.tier_starting_at(level) != null:
		lines.append("뽑기 머신 업그레이드, 확률 상승")
	for grade: int in gacha.shop_levels:
		if level > 1 and gacha.shop_level(grade) == level:
			lines.append("상점 %s 열림" % CharacterData.GRADE_NAMES[grade])
	return lines


## 레벨 보상 화면에 보일 마지막 레벨 (최소 show_levels, 지금 레벨 + show_ahead).
func levels_to_show(current: int) -> int:
	return maxi(show_levels, current + show_ahead)


## 잘못된 값이면 오류를 알리고 기본값으로 (GameConfig.ensure_valid와 같은 방식, 배포 빌드에서도).
## 뽑기 수치(gacha)도 함께 검사하고, 없으면 빈 기본값(뽑기 단계 없음)을 넣는다.
static func ensure_valid(config: ProgressionConfig) -> ProgressionConfig:
	var valid: ProgressionConfig = config
	if config == null:
		push_error("ProgressionConfig: config is null, using defaults")
		valid = ProgressionConfig.new()
	elif not config.validate().is_empty():
		push_error("ProgressionConfig: invalid settings, using defaults instead: %s" % ", ".join(config.validate()))
		valid = ProgressionConfig.new()
	valid.gacha = GachaConfig.ensure_valid(valid.gacha) if valid.gacha != null else GachaConfig.new()
	valid.store = StoreConfig.ensure_valid(valid.store) if valid.store != null else StoreConfig.new()
	return valid


func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if coins_per_exp < 0.0:
		errors.append("coins_per_exp must be >= 0")
	if exp_per_minute < 0.0 or exp_score_factor < 0.0 or exp_score_power <= 0.0 or exp_extra_play_seconds < 0.0:
		errors.append("exp gain must be >= 0 (score power > 0)")
	if curve_from_level < 1 or linear_base <= 0 or linear_step < 0 or curve_base <= 0 or curve_step < 0 or curve_square < 0.0:
		errors.append("exp curve needs curve_from_level >= 1, bases > 0 and non-negative steps")
	if revive_diamonds < 0:
		errors.append("revive_diamonds must be >= 0")
	if level_coin_ratio < 0.0 or level_coin_step <= 0:
		errors.append("level coins need level_coin_ratio >= 0 and level_coin_step > 0")
	return errors

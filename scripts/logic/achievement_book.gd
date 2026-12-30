class_name AchievementBook
extends Resource
## 업적 목록과 보상 (기획서 8.6 · 8.7장, 별첨 B). 목표·보상은 (임시) 수치라 코드에 두지 않는다 (E15).

## 단계 이름: 캐릭터 업적(입문·숙련·극한), 공통 업적(I · II · III).
@export var chain_tier_names: PackedStringArray = PackedStringArray(["입문", "숙련", "극한"])
@export var common_tier_names: PackedStringArray = PackedStringArray(["I", "II", "III"])
## 캐릭터 업적 단계별 보상 (업적 사양 12/09, E70): 업적 코인이 전체 가치의 15% 안에 들도록 맞춘 값 (다이아 없음).
@export var tier_coins: PackedInt32Array = PackedInt32Array([25, 75, 150])
@export var tier_diamonds: PackedInt32Array = PackedInt32Array([0, 0, 0])
## 공통 · 실력 업적 단계별 보상: 캐릭터 업적의 2배 (E70). 0이면 보상 없이 기록만 한다 — 달성하는 순간 받은 것으로
## 처리되어 받기 버튼·빨간 점이 없다.
@export var common_tier_coins: PackedInt32Array = PackedInt32Array([50, 150, 300])
@export var common_tier_diamonds: PackedInt32Array = PackedInt32Array([0, 0, 0])

@export var common: Array[CommonAchievement] = []
@export var chains: Array[CharacterAchievementChain] = []
@export var hidden: Array[HiddenAchievement] = []

## 튜토리얼 완료 업적 (숨김, 8.6장): 이름과 보상 코인.
@export var tutorial_name: String = "규칙 익히기"
@export var tutorial_coins: int = 50

## 보상 없이 기록만 하는 업적을 달성했을 때 결과 화면 문구 (E50).
@export var no_reward_text: String = "달성"

## 히든 업적 보상 칸 문구 (업적 화면에서 받으면 그 캐릭터를 해금한다, E63).
@export var hidden_reward: String = "히든 캐릭터"
## 켜면 히든 업적을 달성하기 전까지 조건 대신 힌트를 보인다 (끄면 조건 공개, E42).
@export var hidden_shows_hint: bool = false

## 히든 업적 "공회전"에서 반대 방향 이동이 이어진 것으로 치는 간격(초, 8.7장).
@export var reverse_gap: float = 0.4
## 실력 업적 "벼랑 끝"으로 치는 남은 시간(초): 이보다 적게 남았을 때 매치해 시간을 얻으면 센다 (12/06).
@export var clutch_seconds: float = 1.0


## 캐릭터의 업적 3단계 (없으면 null → 업적 화면에 나오지 않는다).
func chain_for(character_id: StringName) -> CharacterAchievementChain:
	for chain: CharacterAchievementChain in chains:
		if chain.character_id == character_id:
			return chain
	return null


func tier_coin(tier: int) -> int:
	return tier_coins[tier] if tier >= 0 and tier < tier_coins.size() else 0


func tier_diamond(tier: int) -> int:
	return tier_diamonds[tier] if tier >= 0 and tier < tier_diamonds.size() else 0


## 캐릭터 업적 단계 보상 문구 ("● 100" / "◆ 10").
func reward_text(tier: int) -> String:
	return AchievementBook.amounts_text(tier_coin(tier), tier_diamond(tier))


func common_coin(tier: int) -> int:
	return common_tier_coins[tier] if tier >= 0 and tier < common_tier_coins.size() else 0


func common_diamond(tier: int) -> int:
	return common_tier_diamonds[tier] if tier >= 0 and tier < common_tier_diamonds.size() else 0


## 공통 업적 단계 보상 문구 (보상이 없으면 빈 문자열).
func common_reward_text(tier: int) -> String:
	return AchievementBook.amounts_text(common_coin(tier), common_diamond(tier))


## 보상 문구 ("● 100  ◆ 10", 없으면 빈 문자열).
static func amounts_text(coins: int, diamonds: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if coins > 0:
		parts.append("● %d" % coins)
	if diamonds > 0:
		parts.append("◆ %d" % diamonds)
	return "  ".join(parts)


func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	for item: CommonAchievement in common:
		if item == null:
			errors.append("empty common achievement")
			continue
		errors.append_array(item.validate())
	for chain: CharacterAchievementChain in chains:
		if chain == null or chain.tier_count() != chain_tier_names.size():
			errors.append("chain %s needs %d texts, metrics and goals" % [chain.character_id if chain != null else &"?", chain_tier_names.size()])
	if reverse_gap <= 0.0:
		errors.append("reverse_gap must be > 0")
	if clutch_seconds <= 0.0:
		errors.append("clutch_seconds must be > 0")
	return errors


static func ensure_valid(book: AchievementBook) -> AchievementBook:
	if book == null:
		push_error("AchievementBook: book is null, using an empty book")
		return AchievementBook.new()
	var errors: PackedStringArray = book.validate()
	if errors.is_empty():
		return book
	push_error("AchievementBook: invalid settings, using an empty book instead: %s" % ", ".join(errors))
	return AchievementBook.new()

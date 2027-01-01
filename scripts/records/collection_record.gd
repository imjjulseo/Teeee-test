class_name CollectionRecord
extends RefCounted
## 모으기와 레벨의 기록 (docs/playtest_plan.md 4-1장 · 5장): 레벨에 오른 순간의 모습, 상자에서 나온 것, 캐릭터를 얻은 길, 장착을 바꾼 순간.

## 얻은 길.
const BY_PULL: String = "뽑기"
const BY_TICKET: String = "선택권"
const BY_DIAMONDS: String = "다이아"
const BY_ACHIEVEMENT: String = "업적"


## 레벨에 올랐다: 그때까지의 판 수 · 시간 · 가진 것.
static func level_reached(level: int, roster: CharacterRoster) -> void:
	if not Records.is_on():
		return
	var progress: ProgressStore = ProgressStore.new()
	var collection: CharacterCollection = CharacterCollection.new(roster, progress, CharacterStore.new())
	var me: RecordIdentity = Records.me()
	Records.note_level(progress.level)
	Records.add(Records.LEVELS, {
		"오른 레벨": level,
		"판 수": me.games,
		"판 시간 초": roundi(me.play_seconds),
		"켜 둔 시간 초": roundi(me.app_seconds),
		"몇째 날": me.days,
		"캐릭터 수": collection.owned_count(),
		"가장 높은 등급": CharacterData.GRADE_NAMES[collection.best_grade()],
		"장착": collection.equipped_character().display_name,
		"최고 기록": BestScoreStore.new().best,
		"코인": progress.coins,
		"뽑기 수": me.pulls,
	})


## 상자에서 나왔다.
static func pulled(result: CharacterShop.PullResult, machine: int, progress: ProgressStore) -> void:
	if not Records.is_on():
		return
	Records.me().pulls += 1
	Records.event("뽑기", result.character.display_name, -1.0, Records.me().pulls, {
		"등급": CharacterData.GRADE_NAMES[result.grade], "결과": "새 캐릭터" if result.is_new else "중복", "머신": machine})
	if result.is_new:
		gained(result.character, BY_PULL, progress)


## 새 캐릭터를 얻었다 (count = 이제 가진 수, 기본 캐릭터 제외).
static func gained(character: CharacterData, how: String, progress: ProgressStore) -> void:
	Records.event("캐릭터 얻음", character.display_name, -1.0, progress.unlocked.size() - 1, {
		"길": how, "등급": CharacterData.GRADE_NAMES[character.grade]})


## 장착을 바꿨다 (count = 그때 고를 수 있던 수).
static func equipped(before: CharacterData, after: CharacterData, progress: ProgressStore) -> void:
	if before != after:
		Records.event("장착", after.display_name, -1.0, progress.unlocked.size(), {"그전": before.display_name})

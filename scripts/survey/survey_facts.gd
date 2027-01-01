class_name SurveyFacts
extends RefCounted
## 설문이 보여 주는 그 사람의 기록과 물을 조건 (docs/playtest_plan.md 7장). 일지(PlayDiary)와 저장 파일에서 계산만 한다.
## - holds(조건): SurveyQuestion.needs / SurveyOption.needs   - card(기록): SurveyQuestion.fact   - fill(글): {값} 채우기

const DAY_SECONDS: int = 86400
const DAY_NAMES: PackedStringArray = ["첫날", "둘째 날", "셋째 날", "넷째 날", "다섯째 날", "여섯째 날", "일곱째 날"]
## 장부의 이유 → 화면에 쓰는 말.
const DIAMOND_USES: Dictionary[String, String] = {WalletLedger.REVIVE: "부활", WalletLedger.CHARGE: "코인으로 바꾸기", WalletLedger.CHARACTER: "캐릭터 데려오기"}
const RECENT_DAYS: int = 3
const MAX_DAY_ROWS: int = 7

var book: SurveyBook
var diary: PlayDiary
var collection: CharacterCollection
var puzzles: PuzzleMenu
## "YYYY-MM-DD"와 지금까지 상자를 연 수.
var today: String
var pulls: int = 0


func _init(p_book: SurveyBook, p_diary: PlayDiary, p_collection: CharacterCollection, p_puzzles: PuzzleMenu, p_today: String, p_pulls: int) -> void:
	book = p_book
	diary = p_diary
	collection = p_collection
	puzzles = p_puzzles
	today = p_today
	pulls = p_pulls


func holds(need: StringName) -> bool:
	match need:
		&"":
			return true
		&"has_runs":
			return not diary.runs.is_empty()
		&"many_reversed":
			return reversed_moves() >= book.reversed_from
		&"tutorial_finished":
			return diary.tutorial_seconds >= 0.0 and not diary.tutorial_skipped
		&"tutorial_skipped":
			return diary.tutorial_seconds >= 0.0 and diary.tutorial_skipped
		&"has_favorite":
			return favorite() != null
		&"has_one_run_character":
			return one_run() != null
		&"has_missing":
			return not pool(SurveyQuestion.Pool.MISSING).is_empty()
		&"has_pulled":
			return pulls > 0
		&"puzzle_tried":
			return not diary.puzzle_tries.is_empty()
		&"puzzle_untried":
			return diary.puzzle_tries.is_empty()
		&"slowed_down":
			return slow_day() > 0
		&"kept_playing":
			return daily_runs().size() >= book.habit_days and slow_day() == 0
		&"diamonds_spent":
			return not diary.diamond_uses.is_empty()
		&"diamonds_unspent":
			return diary.diamond_uses.is_empty() and collection.progress.diamonds > 0
	push_error("SurveyFacts: unknown condition %s" % need)
	return false


func card(fact: StringName) -> SurveyCardInfo:
	var info: SurveyCardInfo = SurveyCardInfo.new()
	match fact:
		&"gift":
			info.icon = &"diamond_icon"
			info.headline = "다이아 %d개" % book.start_diamonds
			info.caption = "시작 선물로 드려요"
		&"last_run":
			_show_run(info, diary.runs.back(), "방금 한 판")
		&"best_run":
			var best: PlayDiary.Run = diary.best_run()
			_show_run(info, best, "%s, %s" % [day_text(best.day), SurveyFacts.time_text(best.seconds)])
		&"one_run_character":
			var run: PlayDiary.Run = one_run()
			_show_run(info, run, "한 판 했어요")
		&"recent_characters":
			_show_recent(info)
		&"recent_days":
			for back: int in range(RECENT_DAYS - 1, -1, -1):
				var day: String = SurveyFacts.shift_day(today, -back)
				if diary.days.has(day) or back == 0:
					var count: int = diary.runs_on(day)
					info.pairs.append(PackedStringArray([day_text(day), "%d판" % count if count > 0 or back > 0 else "첫 판 전"]))
		&"all_days":
			var counts: PackedInt32Array = daily_runs()
			for i: int in range(maxi(counts.size() - MAX_DAY_ROWS, 0), counts.size()):
				info.pairs.append(PackedStringArray([SurveyFacts.nth_day(i), "%d판" % counts[i]]))
		&"summary":
			info.pairs = [
				PackedStringArray(["함께한 날", "%d일" % diary.days.size()]), PackedStringArray(["플레이한 판", "%d판" % diary.runs.size()]),
				PackedStringArray(["최고 기록", NumberText.with_commas(diary.best_run().score if diary.best_run() != null else 0)]),
				PackedStringArray(["만난 캐릭터", "%d명" % collection.owned_count()])]
		&"coins":
			var coins: int = collection.progress.coins
			var price: int = collection.gacha.price
			info.icon = &"coin_icon"
			info.headline = NumberText.with_commas(coins) if coins >= price else "%s / %s" % [NumberText.with_commas(coins), NumberText.with_commas(price)]
			info.caption = "지금 상자를 열 수 있어요" if coins >= price else "다음 상자까지"
		&"favorite_puzzle":
			var id: String = favorite_puzzle()
			info.puzzle = puzzles.boards()[puzzles.number_of(id) - 1]
			info.headline = "PUZZLE %02d" % puzzles.number_of(id)
			info.caption = info.puzzle.title
		&"diamonds":
			info.icon = &"diamond_icon"
			for reason: String in diary.diamond_uses:
				info.pairs.append(PackedStringArray([DIAMOND_USES.get(reason, reason), "%d번" % diary.diamond_uses[reason]]))
			info.pairs.append(PackedStringArray(["남은 다이아", "%d개" % collection.progress.diamonds]))
		_:
			push_error("SurveyFacts: unknown fact %s" % fact)
	return info


## {값}을 그 사람의 것으로.
func fill(text: String) -> String:
	if not text.contains("{"):
		return text
	return text.format({
		"되돌린 수": reversed_moves(),
		"튜토리얼 시간": SurveyFacts.time_text(diary.tutorial_seconds),
		"퍼즐 수": diary.puzzle_tries.get(favorite_puzzle(), 0),
		"뜸해진 날": SurveyFacts.nth_day(slow_day()),
	})


## 캐릭터를 고르는 질문의 후보: 가진 캐릭터 또는 상자에서 나올 수 있는데 아직 없는 캐릭터.
func pool(which: SurveyQuestion.Pool) -> Array[CharacterData]:
	var found: Array[CharacterData] = []
	for data: CharacterData in collection.sorted():
		var owned: bool = collection.progress.is_unlocked(data.id)
		if owned if which == SurveyQuestion.Pool.OWNED else not owned and CharacterCollection.is_gacha(data):
			found.append(data)
	return found


func reversed_moves() -> int:
	var count: int = 0
	for run: PlayDiary.Run in diary.runs:
		count += run.reversed
	return count


## 최근 몇 판에 자주 데려간 캐릭터 (그런 캐릭터가 없으면 null).
func favorite() -> CharacterData:
	var counts: Dictionary[StringName, int] = {}
	for run: PlayDiary.Run in _recent_runs():
		counts[run.character] = counts.get(run.character, 0) + 1
		if counts[run.character] >= book.favorite_from:
			return collection.roster.find(run.character)
	return null


## 한 판만 하고 쉬고 있는 캐릭터의 그 판 (가장 나중 것, 기본 캐릭터와 지금 장착한 캐릭터는 뺀다).
func one_run() -> PlayDiary.Run:
	var counts: Dictionary[StringName, int] = {}
	for run: PlayDiary.Run in diary.runs:
		counts[run.character] = counts.get(run.character, 0) + 1
	for i: int in range(diary.runs.size() - 1, -1, -1):
		var run: PlayDiary.Run = diary.runs[i]
		if counts[run.character] == 1 and run.character != ProgressStore.BASIC_ID and run.character != collection.equipped_character().id:
			return run
	return null


func favorite_puzzle() -> String:
	var found: String = ""
	for id: String in diary.puzzle_tries:
		if puzzles.number_of(id) > 0 and diary.puzzle_tries[id] > diary.puzzle_tries.get(found, 0):
			found = id
	return found


## 첫날부터 어제까지(오늘 한 판이 있으면 오늘까지) 날마다 한 판 수.
func daily_runs() -> PackedInt32Array:
	var counts: PackedInt32Array = PackedInt32Array()
	if diary.days.is_empty():
		return counts
	var span: int = SurveyFacts.days_between(diary.days[0], today)
	for i: int in span + 1:
		counts.append(diary.runs_on(SurveyFacts.shift_day(diary.days[0], i)))
	if counts[-1] == 0:
		counts.resize(counts.size() - 1)
	return counts


## 판 수가 줄기 시작한 날 (0부터 센 날 번호, 그런 날이 없으면 0).
func slow_day() -> int:
	var counts: PackedInt32Array = daily_runs()
	if counts.size() < book.habit_days:
		return 0
	for day: int in range(1, counts.size()):
		var before: float = _mean(counts, 0, day)
		if before >= 1.0 and counts[day] <= before * book.slow_ratio and _mean(counts, day, counts.size()) <= before * book.slow_ratio:
			return day
	return 0


func day_text(day: String) -> String:
	var ago: int = SurveyFacts.days_between(day, today)
	return ["오늘", "어제", "그제"][ago] if ago >= 0 and ago < 3 else "%d일 전" % ago


static func nth_day(index: int) -> String:
	return DAY_NAMES[index] if index < DAY_NAMES.size() else "%d일째" % (index + 1)


static func time_text(seconds: float) -> String:
	var whole: int = maxi(roundi(seconds), 0)
	if whole < 60:
		return "%d초" % whole
	return "%d분 %d초" % [whole / 60, whole % 60] if whole % 60 > 0 else "%d분" % (whole / 60)


static func days_between(from: String, to: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(to) - Time.get_unix_time_from_datetime_string(from)) / DAY_SECONDS


static func shift_day(day: String, days: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(day) + days * DAY_SECONDS)


func _recent_runs() -> Array[PlayDiary.Run]:
	return diary.runs.slice(-book.favorite_window)


func _show_run(info: SurveyCardInfo, run: PlayDiary.Run, caption: String) -> void:
	info.characters = [collection.roster.find(run.character)]
	info.headline = "%s점" % NumberText.with_commas(run.score)
	info.caption = caption


func _show_recent(info: SurveyCardInfo) -> void:
	var count: int = 0
	for run: PlayDiary.Run in _recent_runs():
		info.characters.append(collection.roster.find(run.character))
		count += 1 if run.character == favorite().id else 0
	info.headline = "%s %d판" % [favorite().display_name, count]
	info.caption = "최근 %d판" % info.characters.size()


func _mean(counts: PackedInt32Array, from: int, to: int) -> float:
	var total: int = 0
	for i: int in range(from, to):
		total += counts[i]
	return float(total) / maxi(to - from, 1)

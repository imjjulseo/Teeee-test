extends "res://tests/framework/test_case.gd"
## 설문 (E74, docs/playtest_plan.md 7장): 문항 데이터, 그 사람의 기록, 띄우는 때, 묻는 순서, 시트에서 고친 것, 시트 스크립트와 같은지.

const FOLDER: String = "user://test_survey"
const SAVE: String = "user://test_survey_save.cfg"
const MakeQuestions = preload("res://tools/sheet/make_questions.gd")

var book: SurveyBook = load("res://resources/survey.tres")
var diary: PlayDiary
var log: SurveyLog
var notes: SheetNotes


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	_clean()
	diary = PlayDiary.new(FOLDER)
	log = SurveyLog.new(FOLDER)
	notes = SheetNotes.new(FOLDER)


func after_each() -> void:
	_clean()


func _clean() -> void:
	for path: String in [FOLDER.path_join(PlayDiary.FILE_NAME), FOLDER.path_join(SurveyLog.FILE_NAME), FOLDER.path_join(SheetNotes.FILE_NAME), SAVE]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _play(day: String, count: int, character: StringName = &"gardener", score: int = 1000, reversed: int = 0) -> void:
	diary.note_day(day)
	for i: int in count:
		var run: PlayDiary.Run = PlayDiary.Run.new()
		run.day = day
		run.character = character
		run.score = score
		run.seconds = 90.0
		run.reversed = reversed
		diary.note_run(run)


func _facts(today: String = "2027-01-12", owned: Array[StringName] = [&"gardener", &"clock"], pulls: int = 1) -> SurveyFacts:
	var progress: ProgressStore = ProgressStore.new(SAVE)
	progress.unlocked = [ProgressStore.BASIC_ID]
	progress.unlocked.append_array(owned)
	var equipped: CharacterStore = CharacterStore.new(SAVE)
	equipped.select(&"gardener")
	var collection: CharacterCollection = CharacterCollection.new(load("res://resources/character_roster.tres"), progress, equipped, load("res://resources/gacha.tres"))
	return SurveyFacts.new(book, diary, collection, PuzzleMenu.new(load("res://resources/puzzles.tres"), PuzzleStore.new(SAVE)), today, pulls)


func _schedule() -> SurveySchedule:
	return SurveySchedule.new(book, diary, log, notes)


func _due(today: String, session: int = 1) -> String:
	var survey: SurveySet = _schedule().due(today, session)
	return survey.name if survey != null else ""


func _pick(index: int) -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	given.picks = PackedInt32Array([index])
	return given


func _score(value: int) -> SurveyAnswer:
	var given: SurveyAnswer = SurveyAnswer.new()
	given.score = value
	return given


# --- 문항 데이터 ------------------------------------------------------------------

func test_every_question_can_be_asked() -> void:
	var facts: SurveyFacts = _facts()
	var ids: Dictionary = {}
	for question: SurveyQuestion in book.all_questions():
		assert_true(not ids.has(question.id), "unique id " + question.id)
		ids[question.id] = true
		assert_true(not question.text.is_empty(), question.id + " has a text")
		match question.kind:
			SurveyQuestion.Kind.ONE, SurveyQuestion.Kind.MANY, SurveyQuestion.Kind.RATE:
				assert_true(question.options.size() >= 2, question.id + " has options")
			SurveyQuestion.Kind.SCORE:
				assert_true(not question.low_label.is_empty() and not question.high_label.is_empty(), question.id + " says what 1 and 5 mean")
			SurveyQuestion.Kind.SPOT:
				assert_true(question.picture != null and question.options.any(func(option: SurveyOption) -> bool: return option.area.has_area()), question.id + " has places to press")
		for need: StringName in [question.needs] + question.options.map(func(option: SurveyOption) -> StringName: return option.needs):
			facts.holds(need)  # 모르는 조건이면 오류가 나서 실패한다
		for follow_up: SurveyFollowUp in question.follow_ups:
			assert_true(follow_up.question.id.begins_with(question.id + "-"), follow_up.question.id + " follows " + question.id)
			for pick: int in follow_up.picks:
				var most: int = SurveyQuestion.SCORE_MAX if question.kind == SurveyQuestion.Kind.SCORE else question.options.size() - 1
				assert_true(pick >= 0 and pick <= most, follow_up.question.id + " follows an answer that exists")


## 보여 줄 기록이 있는 문항은 조건이 맞는 사람에게 늘 카드가 나온다.
func test_every_fact_has_a_card() -> void:
	for day: int in [5, 7, 9, 10, 11]:
		_play("2027-01-%02d" % day, 2 if day > 8 else 6, &"gardener")
	_play("2027-01-11", 1, &"clock")
	diary.note_puzzle(_facts().puzzles.boards()[2].id)
	diary.note_diamonds(WalletLedger.REVIVE)
	var facts: SurveyFacts = _facts()
	for survey: SurveySet in book.sets:
		if survey.has_opening():
			assert_true(not facts.card(survey.opening_fact).to_text().is_empty(), survey.name)
	for question: SurveyQuestion in book.all_questions():
		if not question.fact.is_empty() and facts.holds(question.needs):
			assert_true(not facts.card(question.fact).to_text().is_empty(), question.id)


func test_no_text_keeps_a_placeholder() -> void:
	_play("2027-01-09", 9, &"gardener", 3000, 3)
	_play("2027-01-10", 2)
	_play("2027-01-11", 1)
	diary.note_tutorial(250.0, false)
	diary.note_puzzle(_facts().puzzles.boards()[0].id)
	var facts: SurveyFacts = _facts()
	for question: SurveyQuestion in book.all_questions():
		assert_true(not facts.fill(question.text).contains("{"), facts.fill(question.text))


## 시트 스크립트에 든 문항이 게임과 같다 (다르면 tools/sheet/make_questions.gd를 돌린다).
func test_the_sheet_script_has_the_same_questions() -> void:
	var source: String = FileAccess.get_file_as_string(MakeQuestions.SCRIPT_PATH)
	assert_true(source.contains(MakeQuestions.questions_block(book)), "run tools/sheet/make_questions.gd")
	assert_eq(book.opinion_kinds.size(), 4)
	assert_eq(book.opinion_prompts.size(), book.opinion_kinds.size())


# --- 그 사람의 기록 ----------------------------------------------------------------

func test_diary_survives_a_restart() -> void:
	_play("2027-01-10", 2, &"clock", 4200, 5)
	diary.note_tutorial(61.4, true)
	diary.note_puzzle("a")
	diary.note_puzzle("a")
	diary.note_diamonds(WalletLedger.CHARGE)
	var reopened: PlayDiary = PlayDiary.new(FOLDER)
	assert_eq(reopened.runs.size(), 2)
	assert_eq(reopened.runs[1].character, &"clock")
	assert_eq(reopened.runs[1].score, 4200)
	assert_eq(reopened.runs[1].reversed, 5)
	assert_eq(reopened.days, PackedStringArray(["2027-01-10"]))
	assert_true(reopened.tutorial_skipped)
	assert_eq(reopened.puzzle_tries["a"], 2)
	assert_eq(reopened.diamond_uses[WalletLedger.CHARGE], 1)


func test_an_unreadable_diary_starts_over() -> void:
	var file: FileAccess = FileAccess.open(FOLDER.path_join(PlayDiary.FILE_NAME), FileAccess.WRITE)
	file.store_string("{\"runs\": [[\"2027-01")
	file.close()
	assert_eq(PlayDiary.new(FOLDER).runs.size(), 0)


func test_days_and_times_in_words() -> void:
	assert_eq(SurveyFacts.days_between("2026-12-30", "2027-01-02"), 3)
	assert_eq(SurveyFacts.shift_day("2026-12-31", 1), "2027-01-01")
	assert_eq(SurveyFacts.time_text(250.0), "4분 10초")
	assert_eq(SurveyFacts.time_text(120.0), "2분")
	assert_eq(SurveyFacts.time_text(42.4), "42초")
	assert_eq(SurveyFacts.nth_day(2), "셋째 날")
	assert_eq(SurveyFacts.nth_day(7), "8일째")
	var facts: SurveyFacts = _facts("2027-01-12")
	assert_eq(facts.day_text("2027-01-12"), "오늘")
	assert_eq(facts.day_text("2027-01-10"), "그제")
	assert_eq(facts.day_text("2027-01-08"), "4일 전")


func test_who_slowed_down_and_who_kept_playing() -> void:
	_play("2027-01-09", 6)
	_play("2027-01-10", 5)
	_play("2027-01-11", 1)
	assert_eq(_facts("2027-01-12").slow_day(), 2, "from the third day")
	assert_true(_facts("2027-01-12").holds(&"slowed_down") and not _facts("2027-01-12").holds(&"kept_playing"))
	assert_eq(_facts("2027-01-15").daily_runs().size(), 6, "days without a run count too, today does not until it has one")


func test_steady_players_and_newcomers() -> void:
	_play("2027-01-09", 4)
	assert_true(not _facts("2027-01-10").holds(&"slowed_down") and not _facts("2027-01-10").holds(&"kept_playing"), "too early to say")
	_play("2027-01-10", 1)
	_play("2027-01-11", 5)
	_play("2027-01-12", 4)
	assert_eq(_facts("2027-01-13").slow_day(), 0, "one quiet day is not slowing down")
	assert_true(_facts("2027-01-13").holds(&"kept_playing"))


func test_favorite_and_the_one_run_character() -> void:
	_play("2027-01-10", 1, &"clock")
	_play("2027-01-10", 3, &"gardener")
	assert_true(_facts().favorite() == null, "three of four is not yet often")
	_play("2027-01-10", 1, &"gardener")
	assert_eq(_facts().favorite().id, &"gardener")
	assert_eq(_facts().one_run().character, &"clock")
	_play("2027-01-11", 1, &"clock")
	assert_true(_facts().one_run() == null, "used twice")
	_play("2027-01-11", 1, &"basic")
	assert_true(_facts().one_run() == null, "the first character does not count")


func test_character_pools() -> void:
	var facts: SurveyFacts = _facts()
	var owned: Array = facts.pool(SurveyQuestion.Pool.OWNED).map(func(data: CharacterData) -> StringName: return data.id)
	assert_eq(owned, [&"basic", &"gardener", &"clock"] as Array)
	var missing: Array[CharacterData] = facts.pool(SurveyQuestion.Pool.MISSING)
	assert_eq(missing.size(), 26, "only those a box can bring")
	assert_true(missing.all(func(data: CharacterData) -> bool: return CharacterCollection.is_gacha(data)))


# --- 띄우는 때 --------------------------------------------------------------------

func test_the_start_notice_comes_once() -> void:
	assert_eq(_schedule().opening().name, "시작")
	log.note_done("시작")
	assert_true(_schedule().opening() == null)


func test_first_impression_after_two_runs_with_a_character() -> void:
	_play("2027-01-10", 2, &"basic")
	assert_eq(_due("2027-01-10"), "")
	_play("2027-01-10", 1, &"gardener")
	assert_eq(_due("2027-01-10"), "")
	_play("2027-01-10", 1, &"gardener")
	assert_eq(_due("2027-01-10"), "첫인상")


func test_first_impression_even_without_a_character() -> void:
	var first: SurveySet = book.find_set("첫인상")
	_play("2027-01-10", first.runs_any - 1, &"basic")
	assert_eq(_due("2027-01-10"), "")
	_play("2027-01-10", 1, &"basic")
	assert_eq(_due("2027-01-10"), "첫인상")


func test_middle_survey_waits_for_another_day() -> void:
	log.note_done("첫인상")
	_play("2027-01-10", 15)
	assert_eq(_due("2027-01-10"), "", "not on the same day")
	assert_eq(_due("2027-01-11"), "중간")


func test_middle_survey_on_the_third_day_with_fewer_runs() -> void:
	log.note_done("첫인상")
	_play("2027-01-10", 2)
	_play("2027-01-11", 1)
	assert_eq(_due("2027-01-11"), "")
	diary.note_day("2027-01-13")
	assert_eq(_due("2027-01-13"), "중간")


func test_only_one_survey_a_session_and_two_tries() -> void:
	_play("2027-01-10", 4)
	log.note_ask("첫인상", 3)
	assert_eq(_due("2027-01-10", 3), "", "closed: not again now")
	assert_eq(_due("2027-01-10", 4), "첫인상", "next time once more")
	log.note_ask("첫인상", 4)
	assert_eq(_due("2027-01-10", 5), "", "then never")


func test_the_last_day_asks_only_the_last_survey() -> void:
	_play("2027-01-10", 16)
	notes.update({"ok": true, "settings": {"마지막 날": "2027-01-12"}, "questions": {}})
	assert_eq(_due("2027-01-11"), "첫인상")
	assert_eq(_due("2027-01-12"), "마무리", "late ones are dropped")
	assert_eq(_due("2027-01-13"), "마무리", "also when they come a day late")
	log.note_done("마무리")
	assert_eq(_due("2027-01-13"), "")


func test_surveys_can_be_turned_off_in_the_sheet() -> void:
	_play("2027-01-10", 4)
	notes.update({"ok": true, "settings": {"설문": "끔"}, "questions": {}})
	assert_eq(_due("2027-01-10"), "")
	assert_eq(_schedule().opening().name, "시작", "the notice about collecting stays")


## 팀원이 미리 볼 때: 차례가 아니어도, 이미 답했어도 처음부터 한 번 뜬다.
func test_a_wanted_survey_comes_right_away() -> void:
	log.note_done("중간")
	log.note_passed("중간", "중간 1")
	assert_eq(_due("2027-01-10"), "")
	log.want("중간")
	assert_eq(_due("2027-01-10"), "중간")
	assert_true(not log.has_passed("중간", "중간 1"), "from the first question")
	log.note_ask("중간", 1)
	assert_eq(_due("2027-01-10", 2), "", "only once")


# --- 시트에서 고친 것 --------------------------------------------------------------

func test_sheet_changes_replace_the_texts() -> void:
	var question: SurveyQuestion = book.find_set("시작").questions[0]
	notes.update({"ok": true, "settings": {}, "questions": {question.id: {"q": "퍼즐을 좋아하나요?", "o": ["네", "아니요"]}}})
	assert_eq(notes.text_of(question), "퍼즐을 좋아하나요?")
	assert_eq(notes.option_text(question, 0), question.options[0].text, "a different number of options is ignored")
	notes.update({"ok": true, "settings": {}, "questions": {question.id: {"q": "", "o": ["가", "나", "다", "라"]}}})
	assert_eq(notes.option_text(question, 3), "라")
	assert_eq(notes.text_of(question), question.text, "an empty text keeps ours")
	assert_eq(SheetNotes.new(FOLDER).option_text(question, 3), "라", "kept for the next start without internet")


func test_broken_sheet_answers_change_nothing() -> void:
	notes.update({"ok": true, "settings": {"마지막 날": "2027-01-12"}, "questions": {}})
	for answer: Variant in [null, "로그인하세요", [], {"ok": false}, {"ok": true, "settings": [], "questions": {}}, {"settings": {}}]:
		notes.update(answer)
		assert_eq(notes.last_day(), "2027-01-12", str(answer))
	notes.update({"ok": true, "settings": {"마지막 날": "다음 주 화요일"}, "questions": {}})
	assert_eq(notes.last_day(), "", "not a date")


# --- 묻는 순서 --------------------------------------------------------------------

func _ready_for_first_impression() -> SurveyRun:
	_play("2027-01-12", 4, &"gardener", 3000, 6)
	diary.note_tutorial(250.0, false)
	return SurveyRun.new(book.find_set("첫인상"), _facts(), notes, log)


## 어떤 문항이든 첫 답(점수는 1점)으로 지나가며 물은 문항을 모은다.
func _walk(run: SurveyRun, pick: int = 0) -> PackedStringArray:
	var asked: PackedStringArray = PackedStringArray()
	while run.current() != null and asked.size() < 60:
		asked.append(run.current().id)
		var given: SurveyAnswer = _pick(run.shown_options()[mini(pick, run.shown_options().size() - 1)]) if not run.current().options.is_empty() else _score(1)
		if run.current().kind == SurveyQuestion.Kind.RATE:
			given = SurveyAnswer.new()
			given.rates = {0: 2}
		run.answer(given, 1.0)
	return asked


func test_follow_ups_come_right_after_and_stop_at_three() -> void:
	var asked: PackedStringArray = _walk(_ready_for_first_impression())
	var followed: PackedStringArray = PackedStringArray()
	for i: int in asked.size():
		if asked[i].contains("-"):
			followed.append(asked[i])
			assert_eq(asked[i].get_slice("-", 0), asked[i - 1], "right after its question")
	assert_eq(followed.size(), book.max_follow_ups)


func test_skipping_asks_no_follow_up() -> void:
	var run: SurveyRun = _ready_for_first_impression()
	var total: int = run.progress().y
	var asked: int = 0
	while run.current() != null:
		assert_eq(run.progress(), Vector2i(asked + 1, total))
		run.answer(SurveyAnswer.new(), 1.0)
		asked += 1
	assert_eq(asked, total)
	assert_eq(run.answered(), 0)


func test_progress_does_not_jump_on_follow_ups() -> void:
	var run: SurveyRun = _ready_for_first_impression()
	run.answer(_pick(2), 1.0)
	assert_eq(run.current().id, "첫인상 1-1")
	assert_eq(run.progress().x, 2)
	run.answer(_score(3), 1.0)
	assert_eq(run.current().id, "첫인상 2")
	assert_eq(run.progress().x, 2)


func test_reopened_survey_goes_on_from_where_it_stopped() -> void:
	var run: SurveyRun = _ready_for_first_impression()
	run.answer(SurveyAnswer.new(), 1.0)
	run.answer(SurveyAnswer.new(), 1.0)
	var again: SurveyRun = SurveyRun.new(run.survey, _facts(), notes, SurveyLog.new(FOLDER))
	assert_eq(again.current().id, "첫인상 3")
	assert_eq(again.progress(), Vector2i(3, run.progress().y))


func test_only_what_the_person_did_is_asked() -> void:
	_play("2027-01-12", 2)
	diary.note_tutorial(20.0, true)
	var asked: PackedStringArray = _walk(SurveyRun.new(book.find_set("첫인상"), _facts(), notes, log))
	assert_true(asked.has("첫인상 5나") and not asked.has("첫인상 5가"), "skipped the tutorial")
	assert_true(not asked.has("첫인상 4"), "few reversed moves")
	assert_true(not asked.has("첫인상 4-1"))


func test_questions_turned_off_in_the_sheet_are_not_asked() -> void:
	notes.update({"ok": true, "settings": {}, "questions": {"첫인상 1": {"off": true}, "첫인상 3-1": {"off": true}}})
	var asked: PackedStringArray = _walk(_ready_for_first_impression())
	assert_true(not asked.has("첫인상 1") and not asked.has("첫인상 3-1"))
	assert_true(asked.has("첫인상 3"))


func test_every_survey_ends_for_every_kind_of_person() -> void:
	for kind: int in 3:
		_clean()
		before_each()
		if kind > 0:
			_play("2027-01-08", 9, &"gardener", 3000, 9)
			_play("2027-01-09", 7 if kind == 1 else 1, &"clock")
			_play("2027-01-11", 6 if kind == 1 else 1)
			diary.note_tutorial(200.0, kind == 2)
		if kind == 2:
			diary.note_puzzle(_facts().puzzles.boards()[0].id)
			diary.note_diamonds(WalletLedger.REVIVE)
		for survey: SurveySet in book.sets:
			for pick: int in 6:
				if FileAccess.file_exists(log.path):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(log.path))
				var run: SurveyRun = SurveyRun.new(survey, _facts(), notes, SurveyLog.new(FOLDER))
				var asked: PackedStringArray = _walk(run, pick)
				assert_true(asked.size() <= survey.questions.size() + book.max_follow_ups, "%s, person %d: %d questions" % [survey.name, kind, asked.size()])


## 이어지는 질문의 줄에는 그것을 부른 답이 남는다 (매긴 점수면 가장 낮은 것의 이름).
func test_follow_ups_remember_what_led_to_them() -> void:
	var run: SurveyRun = _ready_for_first_impression()
	run.answer(_pick(2), 1.0)
	assert_eq(run.led_by(), run.survey.questions[0].options[2].text)
	run.answer(_score(3), 1.0)
	assert_eq(run.led_by(), "", "not a follow-up any more")
	var last: SurveyRun = SurveyRun.new(book.find_set("마무리"), _facts(), notes, log)
	while last.current().kind != SurveyQuestion.Kind.RATE:
		last.answer(SurveyAnswer.new(), 1.0)
	var given: SurveyAnswer = SurveyAnswer.new()
	given.rates = {0: 4, 1: 2, 2: 5}
	var lowest: String = last.option_text(1)
	last.answer(given, 1.0)
	assert_eq(last.led_by(), lowest)


func test_two_choices_follow_the_first_one() -> void:
	var question: SurveyQuestion = book.find_set("마무리").questions[0]
	var given: SurveyAnswer = SurveyAnswer.new()
	given.picks = PackedInt32Array([1, 0])
	assert_eq(question.follow_up_for(given).id, "마무리 1-2")


# --- 줄바꿈 ----------------------------------------------------------------------

func test_words_are_not_split() -> void:
	var kept: String = WordWrap.keep_words("눈이 간\n곳")
	assert_eq(kept.replace(WordWrap.JOINER, ""), "눈이 간\n곳")
	assert_eq(kept, "눈%s이 간\n곳" % WordWrap.JOINER)

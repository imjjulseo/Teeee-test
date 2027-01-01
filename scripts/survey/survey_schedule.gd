class_name SurveySchedule
extends RefCounted
## 지금 어떤 설문을 띄울 차례인지 (docs/playtest_plan.md 7장의 "띄우는 규칙"). 순수 규칙: 날짜와 접속 번호는 주입한다.
## - 한 번 켤 때 하나만. 창을 닫으면 다음 접속에 한 번 더 묻고 끝낸다 (SurveyBook.max_asks).
## - 마지막 날이 되면 마무리만 묻는다 (밀린 설문을 한꺼번에 묻지 않는다).

var book: SurveyBook
var diary: PlayDiary
var log: SurveyLog
var notes: SheetNotes


func _init(p_book: SurveyBook, p_diary: PlayDiary, p_log: SurveyLog, p_notes: SheetNotes) -> void:
	book = p_book
	diary = p_diary
	log = p_log
	notes = p_notes


## 앱을 처음 열었을 때의 시작 알림 (이미 봤으면 null). 설문을 꺼 두어도 알림은 보여 준다.
func opening() -> SurveySet:
	for survey: SurveySet in book.sets:
		if survey.when == SurveySet.When.FIRST_OPEN and not log.is_done(survey.name):
			return survey
	return null


## 홈에 돌아왔을 때 띄울 설문 (없으면 null). today = "YYYY-MM-DD", session = 몇 번째 접속인지.
func due(today: String, session: int) -> SurveySet:
	if not log.wanted().is_empty():
		return book.find_set(log.wanted())
	if not notes.surveys_on() or log.asked_in(session):
		return null
	var last: bool = is_last_day(today)
	for survey: SurveySet in book.sets:
		if survey.when == SurveySet.When.FIRST_OPEN or (survey.when == SurveySet.When.LAST_DAY) != last:
			continue
		if not log.is_done(survey.name) and log.asks(survey.name) < book.max_asks and _is_time(survey, today):
			return survey
	return null


func is_last_day(today: String) -> bool:
	return not notes.last_day().is_empty() and today >= notes.last_day()


func _is_time(survey: SurveySet, today: String) -> bool:
	var runs: Array[PlayDiary.Run] = diary.runs
	match survey.when:
		SurveySet.When.FIRST_CHARACTER:
			var with_character: int = runs.filter(func(run: PlayDiary.Run) -> bool: return run.character != ProgressStore.BASIC_ID).size()
			return with_character >= survey.runs or runs.size() >= survey.runs_any
		SurveySet.When.SETTLED:
			if runs.is_empty():
				return false
			return diary.days.size() >= survey.days or (runs.size() >= survey.runs and runs[survey.runs - 1].day < today)
		SurveySet.When.LAST_DAY:
			return runs.size() >= survey.runs
	return false

class_name SurveyRun
extends RefCounted
## 설문 하나를 묻는 순서 (docs/playtest_plan.md 7장): 물을 수 있는 문항만 골라 차례로 내놓고, 답에 따라 이어지는 질문을 끼워 넣는다.
## 답과 넘어간 것을 바로 기록 탭(설문)에 적고 SurveyLog에 남겨, 창을 닫았다가 다시 열면 남은 문항부터 잇는다. 화면은 SurveyWindow.

## 시트의 탭.
const TAB: String = "설문"

var survey: SurveySet
var facts: SurveyFacts
var notes: SheetNotes
var log: SurveyLog
var _queue: Array[SurveyQuestion] = []
var _follow_ups: int = 0
## 처음에 있던 문항 수와 지나간 문항 수 (이어지는 질문은 세지 않는다), 이번에 답한 수 (이어지는 질문도).
var _total: int = 0
var _passed: int = 0
var _answered: int = 0
var _main: Array[SurveyQuestion] = []
## 이어지는 질문을 부른 답 (보기마다 매긴 점수면 가장 낮은 것의 이름).
var _led_by: String = ""


func _init(p_survey: SurveySet, p_facts: SurveyFacts, p_notes: SheetNotes, p_log: SurveyLog) -> void:
	survey = p_survey
	facts = p_facts
	notes = p_notes
	log = p_log
	for question: SurveyQuestion in survey.questions:
		if log.has_passed(survey.name, question.id):
			_passed += 1
		elif _can_ask(question):
			_queue.append(question)
	_main = _queue.duplicate()
	_total = _passed + _queue.size()


## 지금 물을 문항 (다 물었으면 null).
func current() -> SurveyQuestion:
	return _queue[0] if not _queue.is_empty() else null


## 이 문항이 마지막인지 (이어지는 질문이 생길 수 있는 문항은 답에 달렸다).
func is_last(answer: SurveyAnswer) -> bool:
	return _queue.size() == 1 and _next_after(answer) == null


## 몇 번째 문항인지 / 모두 몇 문항인지.
func progress() -> Vector2i:
	return Vector2i(mini(_passed + 1, _total), _total)


## 이번에 답한 문항 수.
func answered() -> int:
	return _answered


func text() -> String:
	return facts.fill(notes.text_of(current()))


func option_text(index: int) -> String:
	return notes.option_text(current(), index)


## 지금 문항을 부른 답 (이어지는 질문이 아니면 "").
func led_by() -> String:
	return _led_by


## 지금 사람에게 보여 줄 보기 번호들.
func shown_options() -> PackedInt32Array:
	var shown: PackedInt32Array = PackedInt32Array()
	for i: int in current().options.size():
		if facts.holds(current().options[i].needs):
			shown.append(i)
	return shown


## 보여 줄 기록 (없으면 null).
func card() -> SurveyCardInfo:
	return facts.card(current().fact) if not current().fact.is_empty() else null


## 답을 적고 다음 문항으로. 빈 답이면 넘어간 것이다. seconds = 이 문항을 본 시간.
func answer(given: SurveyAnswer, seconds: float) -> void:
	var question: SurveyQuestion = current()
	_write(question, given, seconds)
	_answered += 0 if given.is_empty() else 1
	var next: SurveyQuestion = _next_after(given)
	_led_by = _leading_answer(given) if next != null else ""
	_queue.pop_front()
	if _main.has(question):
		_passed += 1
	log.note_passed(survey.name, question.id)
	if next != null:
		_follow_ups += 1
		_queue.push_front(next)


func _next_after(given: SurveyAnswer) -> SurveyQuestion:
	if given.is_empty() or _follow_ups >= facts.book.max_follow_ups:
		return null
	var next: SurveyQuestion = current().follow_up_for(given)
	return next if next != null and _can_ask(next) else null


func _can_ask(question: SurveyQuestion) -> bool:
	if notes.is_off(question) or not facts.holds(question.needs):
		return false
	return question.kind != SurveyQuestion.Kind.CHARACTER or not facts.pool(question.pool).is_empty()


func _write(question: SurveyQuestion, given: SurveyAnswer, seconds: float) -> void:
	var shown: SurveyCardInfo = card()
	var row: Dictionary = {
		"설문": survey.name,
		"문항": question.id,
		"질문": text(),
		"답": _answer_text(given),
		"답 번호": ", ".join(Array(given.picks).map(func(pick: int) -> String: return str(pick + 1))),
		"점수": given.score if given.score > 0 else "",
		"쓴 글": given.written,
		"앞 답": _led_by,
		"넘어감": "예" if given.is_empty() else "",
		"걸린 초": snappedf(seconds, 0.1),
		"보여 준 기록": shown.to_text() if shown != null else "",
	}
	if given.rates.is_empty():
		Records.add(TAB, row)
		return
	for index: int in given.rates:  # 줄마다 점수를 매긴 것은 줄마다 한 줄
		var line: Dictionary = row.duplicate()
		line["문항"] = "%s · %s" % [question.id, option_text(index)]
		line["답"] = str(given.rates[index])
		line["답 번호"] = str(index + 1)
		line["점수"] = given.rates[index]
		Records.add(TAB, line)


func _answer_text(given: SurveyAnswer) -> String:
	if given.score > 0:
		return str(given.score)
	if not given.character_name.is_empty():
		return given.character_name
	var texts: PackedStringArray = PackedStringArray()
	for pick: int in given.picks:
		texts.append(option_text(pick))
	if texts.is_empty() and not given.written.is_empty():
		return "글"
	return " / ".join(texts)


func _leading_answer(given: SurveyAnswer) -> String:
	return option_text(given.rates.find_key(given.lowest_rate())) if not given.rates.is_empty() else _answer_text(given)

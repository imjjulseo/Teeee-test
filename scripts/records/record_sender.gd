class_name RecordSender
extends Node
## 기록을 받는 주소로 보낸다 (docs/playtest_plan.md 9장). 무엇을 언제 보낼지는 Records가 정하고, 이 노드는 한 번 보내고 답을 읽는다.
## 받는 쪽은 구글 시트에 붙은 스크립트(tools/sheet/receiver.gs)다. 구글은 받은 뒤 답을 다른 주소에 두고 그리로 돌리므로(302),
## 돌린 주소는 GET으로 읽는다. 웹 빌드는 브라우저가 알아서 따라간다. 본문을 text/plain으로 보내야 브라우저가 미리 묻지 않는다.

enum Outcome {
	ACCEPTED,  ## 받았다
	REFUSED,  ## 받는 쪽이 이 줄들을 쓸 수 없다고 했다
	UNREACHABLE,  ## 닿지 않았거나 알 수 없는 답 (나중에 다시)
}

signal finished(outcome: Outcome, count: int)

const HEADERS: PackedStringArray = ["Content-Type: text/plain;charset=utf-8"]
const REDIRECTS: Array[int] = [301, 302, 303, 307, 308]

var _count: int = 0
var _busy: bool = false
var _reading_answer: bool = false
## 보낸 주소가 https인지.
var _secure: bool = true

@onready var _request: HTTPRequest = %Request


func setup(timeout: float) -> void:
	_request.timeout = timeout
	_request.max_redirects = 0  # 돌린 주소는 직접 GET으로 (엔진은 POST 그대로 다시 보낸다)
	_request.use_threads = false  # 스레드로 보내면 답을 기다리는 동안 앱을 닫을 때 멈춘다 (4.7.2에서 확인). 대신 판 중에는 보내지 않는다


func is_busy() -> bool:
	return _busy


## lines(JSON 한 줄씩)를 보낸다. 보내는 중이면 false.
func send(url: String, lines: PackedStringArray) -> bool:
	if _busy or lines.is_empty():
		return false
	_busy = true
	_reading_answer = false
	_secure = url.begins_with("https://")
	_count = lines.size()
	var err: Error = _request.request(url, HEADERS, HTTPClient.METHOD_POST, RecordSender.body_of(lines))
	if err != OK:
		_finish.call_deferred(Outcome.UNREACHABLE)
	return true


static func body_of(lines: PackedStringArray) -> String:
	return "{\"rows\":[%s]}" % ",".join(lines)


## 답의 뜻: {"ok":true} = 받음, {"ok":false,"bad":true} = 쓸 수 없는 줄, 그 밖(로그인 화면 · 오류 화면 · 바쁨)은 나중에 다시.
static func outcome_of(code: int, body: String) -> Outcome:
	if code != 200:
		return Outcome.UNREACHABLE
	var json: JSON = JSON.new()
	if json.parse(body) != OK or not json.data is Dictionary:
		return Outcome.UNREACHABLE
	var answer: Dictionary = json.data
	if answer.get("ok", false) == true:
		return Outcome.ACCEPTED
	return Outcome.REFUSED if answer.get("bad", false) == true else Outcome.UNREACHABLE


## 돌린 주소 (없으면 빈 문자열). 암호화된 주소에서 아닌 주소로는 따라가지 않는다.
static func redirect_target(headers: PackedStringArray, secure: bool) -> String:
	for header: String in headers:
		if header.to_lower().begins_with("location:"):
			var target: String = header.substr("location:".length()).strip_edges()
			return target if target.begins_with("https://") or (not secure and target.begins_with("http://")) else ""
	return ""


func _on_request_completed(_result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if not _reading_answer and REDIRECTS.has(code):
		_reading_answer = true
		var target: String = RecordSender.redirect_target(headers, _secure)
		if not target.is_empty() and _request.request(target) == OK:
			return
		_finish(Outcome.UNREACHABLE)
		return
	_finish(RecordSender.outcome_of(code, body.get_string_from_utf8()))


func _finish(outcome: Outcome) -> void:
	_busy = false
	finished.emit(outcome, _count)

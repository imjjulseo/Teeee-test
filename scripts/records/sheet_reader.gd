class_name SheetReader
extends Node
## 시트에서 팀이 적은 것(SheetNotes)을 읽어 온다: 받는 주소 뒤에 ?p=game을 붙여 GET (tools/sheet/receiver.gs의 doGet). 실패하면 다음 접속에 다시.

signal answered(answer: Variant)

const QUERY: String = "?p=game"

@onready var _request: HTTPRequest = %ReadRequest


func setup(timeout: float) -> void:
	_request.timeout = timeout
	_request.use_threads = false  # RecordSender와 같은 까닭


func read(url: String) -> void:
	if _request.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_request.request(url + QUERY)


func _on_read_request_completed(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code == 200:
		var json: JSON = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK:
			answered.emit(json.data)

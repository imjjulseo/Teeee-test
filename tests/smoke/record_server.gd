extends RefCounted
## 스모크용 받는 쪽: 구글 시트 스크립트처럼 답한다. POST를 받으면 줄을 담고 302로 다른 주소를 알려 주고, 그 주소를 GET하면 {"ok":true}.

var port: int = 0
## 받은 줄 ({tab, row}) 순서대로.
var rows: Array[Dictionary] = []
var posts: int = 0
## 앞으로 이만큼의 POST에는 500으로 답하고 담지 않는다 (다시 보내는지 확인).
var refuse_next: int = 0
var _server: TCPServer = TCPServer.new()
var _peers: Array[StreamPeerTCP] = []
var _buffers: Dictionary[StreamPeerTCP, PackedByteArray] = {}


func start() -> bool:
	for candidate: int in range(18080, 18120):
		if _server.listen(candidate, "127.0.0.1") == OK:
			port = candidate
			return true
	return false


func url() -> String:
	return "http://127.0.0.1:%d/exec" % port


func stop() -> void:
	_server.stop()


## 프레임마다 부른다.
func poll() -> void:
	while _server.is_connection_available():
		var peer: StreamPeerTCP = _server.take_connection()
		_peers.append(peer)
		_buffers[peer] = PackedByteArray()
	for peer: StreamPeerTCP in _peers.duplicate():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_forget(peer)
			continue
		if peer.get_available_bytes() > 0:
			_buffers[peer].append_array(peer.get_data(peer.get_available_bytes())[1])
		_answer(peer)


func _answer(peer: StreamPeerTCP) -> void:
	var bytes: PackedByteArray = _buffers[peer]
	var head_end: int = _head_end(bytes)
	if head_end < 0:
		return
	var head: String = bytes.slice(0, head_end).get_string_from_utf8()
	if head.begins_with("GET"):
		_reply(peer, "200 OK", "", "{\"ok\":true}")
		return
	var length: int = 0
	for line: String in head.split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			length = line.get_slice(":", 1).to_int()
	if bytes.size() < head_end + 4 + length:
		return
	posts += 1
	if refuse_next > 0:
		refuse_next -= 1
		_reply(peer, "500 Error", "", "")
		return
	var body: Dictionary = JSON.parse_string(bytes.slice(head_end + 4).get_string_from_utf8())
	for entry: Dictionary in body["rows"]:
		rows.append(entry)
	_reply(peer, "302 Found", "Location: http://127.0.0.1:%d/answer\r\n" % port, "")


func _reply(peer: StreamPeerTCP, status: String, headers: String, body: String) -> void:
	peer.put_data(("HTTP/1.1 %s\r\n%sContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [status, headers, body.to_utf8_buffer().size(), body]).to_utf8_buffer())
	_buffers[peer] = PackedByteArray()


func _forget(peer: StreamPeerTCP) -> void:
	_peers.erase(peer)
	_buffers.erase(peer)


func _head_end(bytes: PackedByteArray) -> int:
	for i: int in range(0, bytes.size() - 3):
		if bytes[i] == 13 and bytes[i + 1] == 10 and bytes[i + 2] == 13 and bytes[i + 3] == 10:
			return i
	return -1

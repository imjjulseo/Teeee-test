class_name RecordQueue
extends RefCounted
## 보내기를 기다리는 기록 (docs/playtest_plan.md 9장): 한 줄 = JSON 하나. 적는 즉시 파일에 붙여 앱이 꺼져도 남고,
## 받는 쪽이 받았다고 답한 만큼만 앞에서 지운다.

const FILE_NAME: String = "queue.jsonl"
## 넘쳤을 때 한꺼번에 비우는 몫 (줄마다 파일을 다시 쓰지 않게).
const CUT_SHARE: int = 10

var path: String
var max_rows: int
var _lines: PackedStringArray = PackedStringArray()
## 마지막 peek 뒤로 넘쳐서 앞에서 지운 줄 수 (보내는 중이던 줄이므로 drop이 두 번 지우지 않게 뺀다).
var _cut: int = 0


func _init(folder: String, p_max_rows: int) -> void:
	path = folder.path_join(FILE_NAME)
	max_rows = p_max_rows
	if not FileAccess.file_exists(path):
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	while file != null and not file.eof_reached():
		var line: String = file.get_line()
		if line.begins_with("{") and line.ends_with("}"):  # 쓰다 만 마지막 줄은 버린다
			_lines.append(line)


func size() -> int:
	return _lines.size()


func is_empty() -> bool:
	return _lines.is_empty()


func push(entry: Dictionary) -> void:
	var line: String = JSON.stringify(entry, "", false)
	_lines.append(line)
	if _lines.size() > max_rows:
		var extra: int = _lines.size() - max_rows + max_rows / CUT_SHARE
		_cut += extra
		_rewrite_without(extra)
		return
	var is_new: bool = not FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE if is_new else FileAccess.READ_WRITE)
	if file == null:
		push_warning("RecordQueue: cannot open %s (error %d)" % [path, FileAccess.get_open_error()])
		return
	file.seek_end()
	file.store_line(line)


## 앞에서부터 많아야 row_limit줄, 합쳐서 char_limit자까지 (적어도 한 줄).
func peek(row_limit: int, char_limit: int) -> PackedStringArray:
	_cut = 0
	var picked: PackedStringArray = PackedStringArray()
	var chars: int = 0
	for line: String in _lines:
		if picked.size() >= row_limit or (not picked.is_empty() and chars + line.length() > char_limit):
			break
		picked.append(line)
		chars += line.length()
	return picked


## peek로 꺼낸 앞의 count줄을 지운다 (받았다는 답이 왔다).
func drop(count: int) -> void:
	_rewrite_without(maxi(count - _cut, 0))
	_cut = 0


func _rewrite_without(count: int) -> void:
	_lines = _lines.slice(mini(count, _lines.size()))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("RecordQueue: cannot rewrite %s (error %d)" % [path, FileAccess.get_open_error()])
		return
	for line: String in _lines:
		file.store_line(line)

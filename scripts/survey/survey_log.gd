class_name SurveyLog
extends RefCounted
## 설문을 어디까지 물었는지 (기록 폴더, docs/playtest_plan.md 7장): 몇 번 떴는지, 답하거나 넘어간 문항, 끝났는지.

const FILE_NAME: String = "survey.json"

var path: String
## 설문 이름 → {"asks": 뜬 수, "session": 마지막으로 뜬 접속, "done": 끝남, "seen": [지나간 문항]}
var _sets: Dictionary = {}
## 차례와 상관없이 다음에 홈에서 띄울 설문 (디버그, 저장하지 않는다).
var _wanted: String = ""


func _init(folder: String) -> void:
	path = folder.path_join(FILE_NAME)
	if FileAccess.file_exists(path):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if saved is Dictionary:
			_sets = saved


func wanted() -> String:
	return _wanted


## 그 설문을 처음부터 다시, 다음에 홈에 돌아오면 바로 띄운다 (팀원이 미리 볼 때).
func want(set_name: String) -> void:
	_sets.erase(set_name)
	_wanted = set_name


func asks(set_name: String) -> int:
	return int(_entry(set_name).get("asks", 0))


func is_done(set_name: String) -> bool:
	return bool(_entry(set_name).get("done", false))


## 이 접속에 이미 설문이 떴는지 (한 번 켤 때 하나만).
func asked_in(session: int) -> bool:
	for set_name: String in _sets:
		if int(_entry(set_name).get("session", 0)) == session:
			return true
	return false


func has_passed(set_name: String, question_id: String) -> bool:
	return (_entry(set_name).get("seen", []) as Array).has(question_id)


func note_ask(set_name: String, session: int) -> void:
	_wanted = ""
	_change(set_name, {"asks": asks(set_name) + 1, "session": session})


func note_passed(set_name: String, question_id: String) -> void:
	var seen: Array = (_entry(set_name).get("seen", []) as Array).duplicate()
	seen.append(question_id)
	_change(set_name, {"seen": seen})


func note_done(set_name: String) -> void:
	_change(set_name, {"done": true})


func _entry(set_name: String) -> Dictionary:
	return _sets.get(set_name, {})


func _change(set_name: String, values: Dictionary) -> void:
	var entry: Dictionary = _entry(set_name).duplicate()
	entry.merge(values, true)
	_sets[set_name] = entry
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SurveyLog: cannot write %s (error %d)" % [path, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify(_sets))

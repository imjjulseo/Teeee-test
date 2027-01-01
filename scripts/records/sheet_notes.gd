class_name SheetNotes
extends RefCounted
## 시트에서 팀이 적은 것 (docs/records_setup.md): "설정" 탭의 마지막 날과 설문 켬·끔, "질문" 탭에서 고친 문항.
## 접속할 때마다 SheetReader가 읽어 와 기록 폴더에 두므로, 인터넷이 없으면 지난번에 읽은 것을 쓴다. 모양이 이상한 것은 쓰지 않고 게임에 든 문구를 그대로 쓴다.

const FILE_NAME: String = "sheet.json"
const LAST_DAY: String = "마지막 날"
const SURVEYS: String = "설문"
const OFF: String = "끔"

var path: String
var _settings: Dictionary = {}
var _questions: Dictionary = {}


func _init(folder: String) -> void:
	path = folder.path_join(FILE_NAME)
	if FileAccess.file_exists(path):
		_take(JSON.parse_string(FileAccess.get_file_as_string(path)))


## 새로 읽어 온 것으로 바꾼다 (읽을 수 없는 답이면 그대로 둔다).
func update(answer: Variant) -> void:
	if not _take(answer):
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(answer))


## 테스트 마지막 날 ("YYYY-MM-DD", 정하지 않았으면 빈 문자열).
func last_day() -> String:
	var day: String = str(_settings.get(LAST_DAY, "")).strip_edges()
	return day if SheetNotes.is_day(day) else ""


func surveys_on() -> bool:
	return str(_settings.get(SURVEYS, "")).strip_edges() != OFF


func is_off(question: SurveyQuestion) -> bool:
	return _change(question).get("off", false) == true


func text_of(question: SurveyQuestion) -> String:
	var changed: String = str(_change(question).get("q", "")).strip_edges()
	return changed if not changed.is_empty() else question.text


## 보기 글 (수가 게임과 다르면 어느 보기인지 알 수 없으므로 고친 것을 쓰지 않는다).
func option_text(question: SurveyQuestion, index: int) -> String:
	var changed: Variant = _change(question).get("o", [])
	if changed is Array and (changed as Array).size() == question.options.size():
		return str((changed as Array)[index])
	return question.options[index].text


static func is_day(text: String) -> bool:
	var parts: PackedStringArray = text.split("-")
	return text.length() == 10 and parts.size() == 3 and parts[0].is_valid_int() and parts[1].is_valid_int() and parts[2].is_valid_int()


func _change(question: SurveyQuestion) -> Dictionary:
	var change: Variant = _questions.get(question.id, {})
	return change if change is Dictionary else {}


func _take(answer: Variant) -> bool:
	if not answer is Dictionary or (answer as Dictionary).get("ok", false) != true:
		return false
	var settings: Variant = (answer as Dictionary).get("settings", {})
	var questions: Variant = (answer as Dictionary).get("questions", {})
	if not settings is Dictionary or not questions is Dictionary:
		return false
	_settings = settings
	_questions = questions
	return true

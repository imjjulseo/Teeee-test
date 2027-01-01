extends SceneTree
## 설문 문항(`resources/survey.tres`)을 시트 스크립트(receiver.gs)의 "문항 시작 ~ 문항 끝" 사이에 옮겨 적는다.
## 문항을 고치면 돌리고, 스크립트를 시트에 다시 붙여 넣는다: godot --headless --path . -s tools/sheet/make_questions.gd
## 둘이 같은지는 tests/test_survey.gd가 검사한다.

const SCRIPT_PATH: String = "res://tools/sheet/receiver.gs"
const BOOK_PATH: String = "res://resources/survey.tres"
const BEGIN: String = "// 문항 시작\n"
const END: String = "// 문항 끝"


func _initialize() -> void:
	var source: String = FileAccess.get_file_as_string(SCRIPT_PATH)
	var begin: int = source.find(BEGIN) + BEGIN.length()
	var end: int = source.find(END)
	var file: FileAccess = FileAccess.open(SCRIPT_PATH, FileAccess.WRITE)
	file.store_string(source.left(begin) + questions_block(load(BOOK_PATH) as SurveyBook) + source.substr(end))
	file.close()
	print("questions written to ", SCRIPT_PATH)
	quit()


## 스크립트에 들어갈 글: 문항마다 한 줄.
static func questions_block(book: SurveyBook) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for question: SurveyQuestion in book.all_questions():
		lines.append("  " + JSON.stringify({"id": question.id, "who": question.audience, "q": question.text, "o": question.option_texts()}, "", false) + ",")
	return "var QUESTIONS = [\n%s\n];\n" % "\n".join(lines)

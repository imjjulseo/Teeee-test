class_name SurveyAnswerView
extends VBoxContainer
## 설문 문항의 답을 고르는 자리 (문항 종류마다 하위 클래스 하나). SurveyWindow가 handles로 맞는 것을 골라 연다.

## 답이 바뀌었다 (다음 버튼을 켜고 끄는 데 쓴다).
signal changed

var run: SurveyRun


## 이 종류의 문항을 맡는지.
func handles(_kind: SurveyQuestion.Kind) -> bool:
	return false


## p_run의 지금 문항을 보인다.
func open(p_run: SurveyRun) -> void:
	run = p_run


## 지금까지 고른 답 (고르지 않았으면 빈 답).
func answer() -> SurveyAnswer:
	return SurveyAnswer.new()


## 문항마다 수가 다른 것을 다시 만들기 전에 비운다.
static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

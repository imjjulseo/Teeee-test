class_name FeedbackButton
extends Button
## "의견 보내기" 버튼. 기록을 모으는 빌드에서만 보인다 (받는 곳이 없으면 의견도 갈 데가 없다).


func _ready() -> void:
	visible = Records.is_on()

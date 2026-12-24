class_name GradeHeader
extends Label
## 상점 등급 구역의 안내 한 줄: 다이아 구매가 아직 열리지 않은 등급이면 "다이아 구매는 Lv 8에 열려요", 열렸으면 숨긴다 (등급 이름은 선택권 줄에).


func show_shop(open: bool, open_level: int) -> void:
	visible = not open
	text = "다이아 구매는 Lv %d에 열려요" % open_level

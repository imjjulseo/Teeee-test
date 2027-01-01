class_name CharacterLooks
extends RefCounted
## 캐릭터를 본 기록 (docs/playtest_plan.md 4-3장, 외형의 매력): 화면을 떠날 때 본 캐릭터마다 한 줄.
## 머문 시간, 멈춘 수, 지나친 수, 눌러 본 수를 함께 적어 "본 사람 중 멈추거나 누른 비율"을 셀 수 있게 한다.


class Look:
	extends RefCounted

	var seconds: float = 0.0
	var stops: int = 0
	var passes: int = 0
	var touches: int = 0
	var owned: bool = false


var _looks: Dictionary[String, Look] = {}
var _now_name: String = ""
var _since: float = 0.0


## 이 캐릭터를 보기 시작했다 (같은 캐릭터면 그대로).
func look_at(character: CharacterData, owned: bool) -> void:
	if not Records.is_on() or character == null or character.display_name == _now_name:
		return
	look_away()
	_now_name = character.display_name
	_since = Records.now()
	if not _looks.has(_now_name):
		_looks[_now_name] = Look.new()
	_looks[_now_name].owned = owned


## 보던 캐릭터에서 눈을 뗐다.
func look_away() -> void:
	if _now_name.is_empty():
		return
	var look: Look = _looks[_now_name]
	var seconds: float = Records.now() - _since
	look.seconds += seconds
	if seconds >= Records.settings().look_seconds:
		look.stops += 1
	else:
		look.passes += 1
	_now_name = ""


## 보고 있는 캐릭터를 눌러 봤다.
func touch() -> void:
	if not _now_name.is_empty():
		_looks[_now_name].touches += 1


## 화면을 떠난다: 본 캐릭터마다 한 줄.
func write() -> void:
	look_away()
	for name: String in _looks:
		var look: Look = _looks[name]
		Records.event("캐릭터 봄", name, look.seconds, look.touches, {
			"멈춤": look.stops, "지나침": look.passes, "가짐": look.owned})
	_looks.clear()

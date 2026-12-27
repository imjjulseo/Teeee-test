class_name ShopRequest
extends RefCounted
## 상점을 어떤 탭으로 열지 (위 줄의 지갑을 눌러 들어올 때). ShopScreen이 읽고 지운다.

static var _charge: bool = false


static func open_charge() -> void:
	_charge = true


static func is_pending() -> bool:
	return _charge


static func take_charge() -> bool:
	var value: bool = _charge
	_charge = false
	return value

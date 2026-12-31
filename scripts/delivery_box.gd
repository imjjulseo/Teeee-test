class_name DeliveryBox
extends Button
## 상점 뽑기 탭의 택배 상자 (E71): 기울어진 상자와 커터가 천천히 둥실거린다. 누르면 pressed (여는 화면은 ShopScreen이 BoxOpening으로 띄운다).

## 둥실거리는 한 주기(초)와 높이(px).
@export var bob_period: float = 2.6
@export var bob_height: float = 13.0

## 효과 줄이기 (화면이 열릴 때 읽는다).
var _reduce_motion: bool = false
var _time: float = 0.0

@onready var _art: BoxArt = %BoxArt
@onready var _holder: Control = %Holder


func _ready() -> void:
	_reduce_motion = OptionsStore.new().reduce_motion


## 상자 이미지를 쓰는지 (테스트/디버그용).
func uses_art() -> bool:
	return _art.assets != null and _art.assets.box != null


func _process(delta: float) -> void:
	if _reduce_motion:
		return
	_time = fmod(_time + delta, bob_period)
	_holder.position.y = -bob_height * (0.5 - 0.5 * cos(_time / bob_period * TAU))

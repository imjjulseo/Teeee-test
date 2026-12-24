class_name QuickOptions
extends VBoxContainer
## 조작 방법, 마스터 볼륨, 효과 줄이기 (기획서 8.1장). 설정 화면(OptionsMenu)과 일시정지 화면(PauseOverlay, E40)이 같이 쓴다.
## 고르면 바로 저장하고(볼륨은 움직이는 동안 소리에만 반영, 손을 뗄 때·닫을 때 저장) signal로 알린다.
## 지금 판에 반영하는 일은 받는 쪽(GameController)이 한다.

signal control_mode_changed(mode: OptionsStore.ControlMode)
signal reduce_motion_changed(enabled: bool)
## 볼륨이 바뀌었다 (일시정지 화면의 소리 버튼이 따라 바뀐다).
signal volume_changed(volume: int)

## 저장 파일. 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
@export var save_path: String = ""
## 슬라이더 손잡이 그림.
@export var grabber: Texture2D

var _store: OptionsStore
## 저장하지 않은 볼륨 변경이 있음.
var _volume_dirty: bool = false

@onready var _swipe_button: Button = %SwipeButton
@onready var _dpad_button: Button = %DpadButton
@onready var _master_slider: HSlider = %MasterVolumeSlider
## 볼륨 숫자이면서 누르면 소리를 끄고 켜는 버튼.
@onready var _mute_button: Button = %MuteButton
@onready var _reduce_motion_toggle: Button = %ReduceMotionToggle


func _ready() -> void:
	_draw_controls()
	reload()


## 엔진 기본 손잡이는 1080×1920 화면에서 너무 작다.
func _draw_controls() -> void:
	for slot: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		_master_slider.add_theme_icon_override(slot, grabber)


func _exit_tree() -> void:
	save_pending()


## 저장된 값을 다시 읽어 보여 준다 (열 때마다: 설정 화면에서 바꾼 값이 있을 수 있다).
func reload() -> void:
	_store = OptionsStore.new(save_path)
	if _swipe_button == null:  # 아직 준비 전 (부모가 먼저 부름): _ready에서 다시 읽는다
		return
	_refresh()


func control_mode() -> OptionsStore.ControlMode:
	return _store.control_mode


## 지금 슬라이더 값 (저장 전일 수 있다).
func master_volume() -> int:
	return _store.master_volume


func reduce_motion() -> bool:
	return _store.reduce_motion


## 아직 저장하지 않은 볼륨을 저장한다 (닫을 때).
func save_pending() -> void:
	if _volume_dirty and _store != null:
		_store.save_master_volume()
		_volume_dirty = false


func _on_swipe_button_pressed() -> void:
	_select(OptionsStore.ControlMode.SWIPE)


func _on_dpad_button_pressed() -> void:
	_select(OptionsStore.ControlMode.DPAD)


func _on_master_volume_changed(value: float) -> void:
	_store.set_master_volume(roundi(value))
	_store.apply_audio()
	_show_volume()
	_volume_dirty = true
	volume_changed.emit(_store.master_volume)


## 소리 끄기 / 켜기 (바로 저장).
func _on_mute_button_pressed() -> void:
	_store.toggle_mute()
	_store.apply_audio()
	_store.save_master_volume()
	_volume_dirty = false
	_refresh()
	volume_changed.emit(_store.master_volume)


func _on_master_volume_drag_ended(_value_changed: bool) -> void:
	save_pending()


func _on_reduce_motion_toggled(enabled: bool) -> void:
	_store.set_reduce_motion(enabled)
	_refresh()
	reduce_motion_changed.emit(enabled)


func _select(mode: OptionsStore.ControlMode) -> void:
	var changed: bool = mode != _store.control_mode
	_store.set_control_mode(mode)
	_refresh()
	if changed:
		control_mode_changed.emit(mode)


## 선택 표시는 저장된 값으로만 정한다 (토글 버튼 자체 동작에 맡기지 않음).
func _refresh() -> void:
	_swipe_button.set_pressed_no_signal(_store.control_mode == OptionsStore.ControlMode.SWIPE)
	_dpad_button.set_pressed_no_signal(_store.control_mode == OptionsStore.ControlMode.DPAD)
	_master_slider.set_value_no_signal(_store.master_volume)
	_show_volume()
	_reduce_motion_toggle.set_pressed_no_signal(_store.reduce_motion)
	_reduce_motion_toggle.text = "켜짐" if _store.reduce_motion else "꺼짐"


## 볼륨 버튼: 소리가 나면 파랑, 꺼져 있으면 흰색.
func _show_volume() -> void:
	_mute_button.text = "%d%%" % _store.master_volume
	_mute_button.set_pressed_no_signal(_store.master_volume > 0)

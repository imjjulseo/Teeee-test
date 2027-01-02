class_name PauseOverlay
extends CanvasLayer
## 일시정지 화면. 공정성을 위해 보드를 완전히 가린다 (기획서 9장).
## 버튼: 계속하기 / 다시 시작 / 홈으로 (E20), 위쪽 띠에 소리 켬·끔과 설정 (E40, E61). signal로만 알린다 (다시 시작·홈으로는 판 포기, 점수 미반영).
## 설정을 누르면 설정 창(QuickOptions: 조작·소리·효과 줄이기)으로 바뀌고 ×를 누르면 돌아온다. 바꾼 값은 signal로 알려 지금 판에 바로 반영된다.

signal resume_requested
signal restart_requested
signal main_menu_requested
## 일시정지 중에 설정을 바꿨다 (GameController가 지금 판에 반영).
signal reduce_motion_changed(enabled: bool)

@onready var _menu: Control = $Center
@onready var _options: Control = %Options
@onready var _quick: QuickOptions = %QuickOptions
@onready var _feedback: FeedbackWindow = %FeedbackWindow
@onready var _sound_button: Button = %SoundButton


func _ready() -> void:
	visible = false


## 설정 칸이 열려 있는지 (테스트/디버그용).
func is_options_open() -> bool:
	return _options.visible


func _on_state_changed(state: GameFlow.GameState) -> void:
	var was_visible: bool = visible
	var shown: bool = state == GameFlow.GameState.PAUSED
	if was_visible and not shown:
		OverlayIn.leave(_options if _options.visible else _menu, _backdrops())
	visible = shown
	if visible and not was_visible:
		ScreenSnap.take(get_viewport())  # 가리기 전의 판: 의견을 보낼 때만 쓴다
		_show_options(false)
		OverlayIn.play(_menu, _backdrops())
	elif was_visible and not visible:
		_feedback.close()
		_quick.save_pending()


## 창 뒤에서 함께 짙어지고 걷히는 막. 판은 첫 프레임부터 가려져야 하므로(B14) 색 막은 바로 덮고 무늬만 서서히.
func _backdrops() -> Array[CanvasItem]:
	return [$BackgroundImage as CanvasItem] as Array[CanvasItem]


func _on_resume_button_pressed() -> void:
	resume_requested.emit()


func _on_restart_button_pressed() -> void:
	restart_requested.emit()


func _on_main_menu_button_pressed() -> void:
	main_menu_requested.emit()


func _on_options_button_pressed() -> void:
	_quick.reload()
	_show_options(true)


func _on_back_button_pressed() -> void:
	_quick.save_pending()
	_show_options(false)


## 소리 끄기 / 켜기 (바로 저장, 설정 창의 볼륨과 같은 값).
func _on_sound_button_pressed() -> void:
	var store: OptionsStore = OptionsStore.new()
	store.toggle_mute()
	store.save_master_volume()
	Records.event("설정", "소리", -1.0, store.master_volume)
	store.apply_audio()
	_show_sound()


func _show_sound() -> void:
	var on: bool = OptionsStore.new().master_volume > 0
	_sound_button.set_pressed_no_signal(on)
	_sound_button.text = "소리 켬" if on else "소리 끔"


func _on_reduce_motion_changed(enabled: bool) -> void:
	reduce_motion_changed.emit(enabled)


func _show_options(on: bool) -> void:
	_options.visible = on
	_menu.visible = not on
	if on:
		OverlayIn.play(_options)
	else:
		_show_sound()

class_name CaptionMotion
extends RefCounted
## 튜토리얼 설명 칸의 움직임 (E75): 처음 뜰 때 아래(위)에서 올라오고, 설명이 바뀌면 칸 높이가 이어지며 글이 옆에서 들어오고, 사라질 때는 모습만 남아 흐려진다.
## 자리는 앵커 여백으로 잡혀 있어 여백을 함께 옮긴다 (글이 길어져 칸이 자라도 자리가 맞다). 효과 줄이기면 모두 없다.

const MOTION: MotionTheme = preload("res://resources/motion.tres")

var panel: PanelContainer
var content: Control
var icon: CaptionIcon
## 화면 끝에서 떨어진 거리 (위쪽 칸이면 +, 아래쪽이면 −).
var home: float = 0.0
var _tween: Tween


func _init(p_panel: PanelContainer, p_content: Control, p_icon: CaptionIcon) -> void:
	panel = p_panel
	content = p_content
	icon = p_icon


## 화면 끝에서 나타난다.
func enter() -> void:
	_stop()
	_rest()
	if not _animates():
		return
	var away: float = MOTION.caption_rise * (1.0 if home < 0.0 else -1.0)
	_tween = KeyframeAnim.run(panel, MOTION.caption_time, func(e: float) -> void:
		panel.modulate.a = clampf(e * 1.6, 0.0, 1.0)
		_place(home + away * (1.0 - e)), MOTION.caption_curve)
	icon.pop(MOTION.caption_time * 0.35)


## 떠 있는 채로 설명이 바뀌었다. before = 바뀌기 전 칸 높이.
func swap(before: float) -> void:
	_stop()
	_rest()
	if not _animates():
		return
	_tween = KeyframeAnim.run(panel, MOTION.swap_time, func(e: float) -> void:
		panel.pivot_offset = Vector2(panel.size.x / 2.0, 0.0 if home > 0.0 else panel.size.y)
		panel.scale.y = lerpf(before / maxf(panel.size.y, 1.0), 1.0, e)
		content.position.x = _content_left() + MOTION.swap_slide * (1.0 - e)
		content.modulate.a = clampf(e, 0.0, 1.0), MOTION.caption_curve)
	icon.pop(0.06)


## 같은 설명이 다시 떴다: 움직이지 않고 높이만 맞춘다.
func settle() -> void:
	_stop()
	_rest()


## 사라진다 (부른 쪽은 이어서 바로 숨긴다).
func leave() -> void:
	_stop()
	OverlayIn.leave(panel)
	_rest()


func _animates() -> bool:
	return panel.is_inside_tree() and not OptionsStore.new().reduce_motion


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


## 움직임 없는 제자리. 칸 높이는 지금 내용에 맞춰 다시 잡는다: 아이콘 · 퍼즐 줄을 지웠다 다시 켜는 사이에 자리를 잡으면 낮은 높이로 굳고,
## 앞 설명과 내용 높이가 같으면 엔진이 다시 늘려 주지 않는다 (글과 그림이 칸 밖으로 나가던 것, E76).
func _rest() -> void:
	panel.modulate.a = 1.0
	panel.size = Vector2(panel.size.x, 0.0)
	_place(home)
	panel.scale = Vector2.ONE
	content.position.x = _content_left()
	content.modulate.a = 1.0


func _place(offset: float) -> void:
	panel.offset_top = offset
	panel.offset_bottom = offset


func _content_left() -> float:
	return panel.get_theme_stylebox(&"panel").get_margin(SIDE_LEFT)

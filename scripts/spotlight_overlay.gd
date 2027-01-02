class_name SpotlightOverlay
extends CanvasLayer
## 스포트라이트 (기획서 8.8장, HTML #tsp · #tspCap): 화면을 살짝 어둡게 덮고 볼 곳(holes)만 가장자리가 부드럽게 밝힌다 (SpotlightDim).
## 아래(또는 위)에 설명 칸: 왼쪽 아이콘(CaptionIcon) · 진행 막대(SegmentBar) · 제목 · 설명 · 퍼즐 줄(Foot = TutorialPuzzleBar) · 오른쪽 노란 버튼 또는 탭 고리.
## 칸이 뜨고 바뀌고 사라지는 움직임은 CaptionMotion, 밝은 자리의 움직임은 SpotlightDim이 맡는다 (E75). 건너뛰기는 칸 위 테두리에 걸친 알약 버튼.
## 메뉴 화면의 처음 볼 때 안내(open_card)는 설명 칸 대신 제목 띠 + 종이 + "확인" 창을 쓴다 (피그마 "처음 방문 안내", E71).
## - TAP: 아무 곳이나 누르면 tapped (판은 주인이 멈춘다). 버튼 문구가 있으면 그 버튼으로.
## - ACT: 판을 직접 조작한다 — 어두운 막이 손을 막지 않는다 (설명만 떠 있다).
## 버튼이 둘이면(alt_text) 두 번째 버튼은 alt_pressed (첫 사용 질문의 "바로 시작"). 건너뛰기를 누르면 skip_requested. 구멍 자리는 주인이 매 프레임 update_holes로 넘긴다 (캔버스 좌표).

signal tapped
signal skip_requested
signal alt_pressed
## 설명 칸이 화면 아래를 덮는지 (열리면 true, 닫히거나 위쪽에 뜨면 false). HUD가 아래 안내를 숨긴다.
signal bottom_covered(covered: bool)

enum Mode { TAP, ACT }

## 설명 칸이 화면 끝에서 떨어진 거리 (낮은 화면이면 짧게: 판 아래 줄을 가리지 않게), 낮은 화면의 기준 높이.
@export var caption_margin: float = 60.0
@export var short_margin: float = 26.0
@export var short_below: float = 2120.0
## 건너뛰기 알약이 칸 위 테두리 밖으로 나오는 비율과 칸 오른쪽 끝에서의 거리.
@export_range(0.0, 1.0) var skip_outside: float = 0.62
@export var skip_inset: float = 30.0
## 닫은 뒤 이만큼 안에 다음 설명이 열리면 칸이 사라지지 않고 이어서 바뀐다(초).
@export var close_grace: float = 0.12
## 직접 해 보는 칸(ACT)에 제목이 없을 때 붙는 제목. 설명만 보는 칸(TAP)과 구분한다 (노란 테두리 TaskPanel).
@export var act_head: String = "직접 해 보기"

var mode: Mode = Mode.TAP
var _open: bool = false
## 닫혔지만 다음 설명을 기다리며 남아 있는 시간 (0 이하면 없음).
var _closing_left: float = 0.0
var _motion: CaptionMotion
var _shown_text: String = ""
## 이 시각(ms, Time.get_ticks_msec)까지는 눌러도 넘어가지 않는다 (lock_taps).
var _tap_locked_until: int = 0

@onready var _blocker: Control = %Blocker
@onready var _dim: SpotlightDim = %Dim
@onready var _caption: PanelContainer = %Caption
@onready var _card: PanelContainer = %Card
@onready var _card_head: Label = %CardHead
@onready var _card_text: Label = %CardText
@onready var _card_button: Button = %CardButton
@onready var _icon: CaptionIcon = %Icon
@onready var _segments: SegmentBar = %Segments
@onready var _head: Label = %CaptionHead
@onready var _text: Label = %CaptionText
@onready var _button: Button = %CaptionButton
@onready var _alt_button: Button = %AltButton
@onready var _skip: Button = %SkipButton
@onready var _tap_hint: TapRing = %TapHint


func _ready() -> void:
	_motion = CaptionMotion.new(_caption, %CaptionContent as Control, _icon)
	_caption.visible = false
	_hide_all()


## 설명을 띄운다. top이면 화면 위쪽에.
func open(p_mode: Mode, head: String, text: String, holes: Array[Rect2], button_text: String = "", skippable: bool = true, top: bool = false,
		alt_text: String = "") -> void:
	var was_up: bool = _caption.visible and (_caption.anchor_top == 0.0) == top
	var before: float = _caption.size.y
	var same: bool = was_up and _open and _shown_text == text and mode == p_mode
	mode = p_mode
	_tap_locked_until = 0
	_open = true
	_closing_left = 0.0
	_icon.show_icon(CaptionIcon.Kind.NONE)
	_segments.show_progress(0, 0)
	_leave_card()
	_caption.visible = true
	_caption.theme_type_variation = &"TaskPanel" if mode == Mode.ACT else &"CaptionPanel"
	if mode == Mode.ACT and head.is_empty():
		head = act_head
	_head.text = WordWrap.keep_words(head)
	_head.visible = not head.is_empty()
	_show_text(text)
	_button.visible = not button_text.is_empty()
	_button.text = button_text
	_alt_button.visible = not alt_text.is_empty()
	_alt_button.text = alt_text
	_skip.visible = skippable
	_tap_hint.visible = mode == Mode.TAP and button_text.is_empty()
	_blocker.visible = mode == Mode.TAP
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE if mode == Mode.ACT else Control.MOUSE_FILTER_STOP
	_place_caption(top)
	bottom_covered.emit(not top)
	_dim.show_holes(holes)
	if not was_up:
		_motion.enter.call_deferred()
	elif not same:
		_motion.swap.call_deferred(before)
	else:
		_motion.settle.call_deferred()


func _show_text(text: String) -> void:
	_shown_text = text
	_text.text = WordWrap.keep_words(text)
	_text.visible = not text.is_empty()


## 메뉴 화면의 처음 볼 때 안내 창. 볼 곳(holes)을 밝히는 것은 open과 같고, "확인"을 누르면 tapped.
func open_card(head: String, text: String, holes: Array[Rect2], top: bool = false) -> void:
	mode = Mode.TAP
	_tap_locked_until = 0
	_open = true
	_closing_left = 0.0
	_leave_card()
	_hide_caption()
	_blocker.visible = true
	_head.text = head
	_show_text(text)
	_card_head.text = head
	_card_text.text = WordWrap.keep_words(text)
	_card.anchor_top = 0.0 if top else 1.0
	_card.anchor_bottom = _card.anchor_top
	_card.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	_card.offset_top = caption_margin if top else -caption_margin
	_card.offset_bottom = _card.offset_top
	_card.visible = true
	bottom_covered.emit(not top)
	if holes.is_empty():
		_dim.cover()
	else:
		_dim.show_holes(holes)
	OverlayIn.play(_card)


## 누르면 다음으로 넘어가는 곳 (테스트·스모크용): 안내 창의 확인, 설명 칸의 버튼, 없으면 설명 칸.
func next_control() -> Control:
	if _card.visible:
		return _card_button
	return _button if _button.visible else _caption as Control


## 눌러야 할 버튼 밖을 눌렀다: 버튼이 살짝 커졌다 돌아온다 (HTML tnudge 0.3초, 30%에 1.06배).
func _nudge_button() -> void:
	var button: Button = next_control() as Button
	if button == null or OptionsStore.new().reduce_motion:
		return
	button.pivot_offset = button.size / 2.0
	KeyframeAnim.play(button, button, 0.3, [
		[0.0, {"scale": Vector2.ONE}], [0.3, {"scale": Vector2.ONE * 1.06}], [1.0, {"scale": Vector2.ONE}],
	], KeyframeAnim.EASE)


## 설명 칸 왼쪽 아이콘 (HTML icon: ㅗ 모양 · 족보 점 · 금화 · 시계 · 씨앗). open이 지우므로 open 뒤에 부른다.
func set_icon(kind: CaptionIcon.Kind, colors: PackedInt32Array = PackedInt32Array()) -> void:
	_icon.show_icon(kind, colors)


## 진행 막대 (count 0이면 숨김).
func set_progress(index: int, count: int) -> void:
	_segments.show_progress(index, count)


## 설명 칸 안의 퍼즐 줄 (수 · 되돌리기 · 처음부터 · 힌트).
func foot() -> TutorialPuzzleBar:
	return get_node("%Foot") as TutorialPuzzleBar  # 형제 노드의 _ready 전에도 부를 수 있게


## 조작 설명의 한 줄만 바꾼다 (진행 수 "2 / 5").
func set_text(text: String, head: String = "") -> void:
	_show_text(text)
	if not head.is_empty():
		_head.text = WordWrap.keep_words(head)


## 설명을 닫는다. 곧바로 다음 설명이 열리면 칸은 사라지지 않고 바뀐다 (close_grace).
func close() -> void:
	if not _open:
		return
	_open = false
	_tap_locked_until = 0
	_blocker.visible = false
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_covered.emit(false)
	_leave_card()
	_closing_left = close_grace
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		_hide_all()


func _process(delta: float) -> void:
	if _closing_left <= 0.0:
		return
	_closing_left -= delta
	if _closing_left <= 0.0:
		_hide_all()


func _hide_all() -> void:
	_closing_left = 0.0
	_blocker.visible = false
	_hide_caption()
	_card.visible = false
	_dim.hide_holes()


func _hide_caption() -> void:
	if _caption.visible:
		_motion.leave()
	_caption.visible = false
	_skip.visible = false


func _leave_card() -> void:
	if _card.visible:
		OverlayIn.leave(_card)
	_card.visible = false


func is_open() -> bool:
	return _open


func is_blocking() -> bool:
	return _open and mode == Mode.TAP


func update_holes(holes: Array[Rect2]) -> void:
	if _open:
		_dim.follow(holes)


func caption_head() -> String:
	return _head.text.replace(WordWrap.JOINER, "") if _open else ""


func caption_text() -> String:
	return _shown_text if _open else ""


## 칸은 내용 높이만큼, 아래(위) 끝에서 조금 떨어져 자란다.
func _place_caption(top: bool) -> void:
	_caption.anchor_top = 0.0 if top else 1.0
	_caption.anchor_bottom = _caption.anchor_top
	_caption.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	_motion.home = _margin() if top else -_margin()
	_caption.offset_top = _motion.home
	_caption.offset_bottom = _motion.home
	_place_skip.call_deferred()


func _margin() -> float:
	return short_margin if is_inside_tree() and get_viewport().get_visible_rect().size.y < short_below else caption_margin


## 건너뛰기 알약: 칸 위 테두리에 걸쳐 오른쪽 (위쪽 칸이면 아래 테두리에).
func _place_skip() -> void:
	var at_top: bool = _caption.anchor_top == 0.0
	var edge: float = _caption.position.y + _caption.size.y if at_top else _caption.position.y
	var x: float = _caption.position.x + _caption.size.x - _skip.size.x - skip_inset
	_skip.position = Vector2(x, edge - _skip.size.y * ((1.0 - skip_outside) if at_top else skip_outside))


## 칸이 커지거나 움직이면(떠오르는 중에도) 알약이 따라간다.
func _on_caption_moved() -> void:
	if is_node_ready():
		_place_skip()
		_skip.modulate.a = _caption.modulate.a


## 지금 띄운 설명을 seconds초 동안 눌러도 넘어가지 않게 한다 (판을 조작하던 터치가 이어져 바로 넘어가지 않게, E56).
func lock_taps(seconds: float) -> void:
	_tap_locked_until = Time.get_ticks_msec() + int(seconds * 1000.0)


## 설명이 막 떠서 아직 누를 수 없는지 (lock_taps).
func is_tap_locked() -> bool:
	return Time.get_ticks_msec() < _tap_locked_until


## 막이나 설명 칸을 누름 (TAP 모드, 버튼이 없을 때만 — 버튼이 있으면 그 버튼으로).
func _on_blocker_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		return
	get_viewport().set_input_as_handled()
	if is_tap_locked():
		return
	if mode != Mode.TAP:
		return
	if next_control() is Button:
		_nudge_button()
	else:
		tapped.emit()


func _on_caption_button_pressed() -> void:
	if is_tap_locked():
		return
	tapped.emit()


func _on_alt_button_pressed() -> void:
	alt_pressed.emit()


## 보이는 버튼 문구 (테스트/디버그용).
func button_texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for button: Button in [_alt_button, _button]:
		if _open and button.visible:
			texts.append(button.text)
	return texts


func _on_skip_button_pressed() -> void:
	skip_requested.emit()

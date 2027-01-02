class_name HudLayout
extends Control
## 게임 화면 HUD 배치 (안전 영역 안 전체, 가운데 정렬). 화면 모양에 따라 세 가지로 놓는다:
## - NORMAL (긴 폰): 디자인 그대로 — 제목 줄, 기록 세 칸, 족보, 캐릭터 줄, 판, 안내 칸 + 한 줄 설명.
## - COMPACT (9:16 폰): 제목 줄을 빼고 일시정지 버튼을 기록 칸 옆으로 올린다 → 판이 작아지지 않는다.
## - WIDE (태블릿·펼친 폴드·웹 가로 창): 정보 판을 판 너비만큼 넓히고 캐릭터 줄과 안내 칸을 판 아래 한 줄로 내린다
##   → 판이 커진다 (양옆이 비지 않게).
## HUD가 위에서 쓰는 높이는 space_changed, 판 아래에 비워 둘 높이는 bottom_space_changed로 알린다 (main.tscn HudSpace · BottomSpace).

signal space_changed(height: float)
signal bottom_space_changed(height: float)

enum Shape { NORMAL, COMPACT, WIDE }

## 안전 영역 높이가 이보다 낮으면 낮은 화면 배치.
@export var compact_below: float = 2120.0
## 안전 영역 너비가 이보다 넓으면 넓은 화면 배치.
@export var wide_from: float = 1250.0
## 디자인의 정보 판 너비.
@export var plate_width: float = 986.0
@export var top_margin: float = 20.0
## 판 아래 안내 칸이 쓰는 높이.
@export var bottom_space: float = 333.0
## 안내 칸의 위 끝 (안전 영역 아래에서부터)과 높이.
@export var hint_top: float = 295.0
@export var hint_height: float = 176.0
@export_group("Normal")
@export var plate_height: float = 573.0
@export var row_gap: float = 35.0
## 족보가 아직 없을 때(튜토리얼 앞부분) 정보 판 높이. 아래 자리는 그대로 비워 두어 판이 움직이지 않는다.
@export var bare_plate_height: float = 400.0
@export var bottom_gap: float = 37.0
@export_group("Compact")
@export var compact_plate_height: float = 354.0
@export var compact_bare_plate_height: float = 190.0
@export var compact_row_gap: float = 16.0
@export var compact_bottom_gap: float = 12.0
@export_group("Wide")
## 정보 판·아래 줄의 가장 넓은 너비와 화면 양옆 여백 (판의 최대 크기와 같은 폭).
@export var wide_max_width: float = 1362.0
@export var wide_side_margin: float = 36.0
## 판 위아래 간격, 아래 줄의 화면 아래 여백, 아래 줄에서 캐릭터 줄이 쓰는 비율 (내용이 더 길면 그만큼).
@export var wide_gap: float = 16.0
@export var wide_bottom_margin: float = 24.0
@export_range(0.0, 1.0) var wide_row_share: float = 0.62
## 메시지 글자 크기(px): 폰 / 넓은 화면의 짧은 칸.
@export var message_size: int = 39
@export var wide_message_size: int = 31

## 안내 칸에 능력 결과 같은 메시지가 떠 있는지 (넓은 화면은 칸이 좁아 메시지만 보인다).
var _has_message: bool = false
## 첫 이동을 기다리는 중 ("밀어서 시작").
var _waiting: bool = true
## 튜토리얼 설명 칸이 화면 아래를 덮고 있는지 (안내 칸이 그 밑으로 비치지 않게 숨긴다).
var _covered: bool = false
## 족보 카드가 하나라도 있는지.
var _has_recipes: bool = true
var _plate_tween: Tween

@onready var _plate: Control = %InfoPlate
@onready var _title: Control = %TitleLabel
@onready var _title_tiles: Control = %TitleTiles
@onready var _rule: Control = %TitleRule
@onready var _pause: Control = %PauseButton
@onready var _records: Control = %Records
@onready var _recipes: Control = %Recipes
@onready var _row: Control = %CharacterRow
@onready var _hint: Control = %HintPanel
@onready var _tiles: Control = %HintTiles
@onready var _mode_label: Control = %ModeLabel
@onready var _start_hint: Label = %StartHint
@onready var _start_caption: Control = %StartCaption
@onready var _message: Label = %MessageLabel


func _ready() -> void:
	resized.connect(_apply)
	_row.visibility_changed.connect(_apply)
	_apply()


func shape() -> Shape:
	if size.x >= wide_from:
		return Shape.WIDE
	return Shape.COMPACT if size.y < compact_below else Shape.NORMAL


## 첫 이동 전이면 "밀어서 시작"과 한 줄 설명을 보인다.
func set_waiting(waiting: bool) -> void:
	_waiting = waiting
	_refresh_hint()


## 메시지 줄이 비었는지 바뀌면 안내 칸의 다른 글을 숨기거나 되돌린다.
func set_message_shown(shown: bool) -> void:
	_has_message = shown
	_refresh_hint()


## 설명 칸이 아래 안내 자리를 덮거나 걷혔다.
func set_covered(covered: bool) -> void:
	_covered = covered
	_refresh_hint()


## 족보 카드가 생기거나 없어졌다: 정보 판이 그만큼 늘어나거나 줄어든다 (튜토리얼에서 족보를 처음 배울 때 펼쳐진다).
func set_has_recipes(has: bool) -> void:
	if has == _has_recipes:
		return
	_has_recipes = has
	var to: float = top_margin + _plate_visible_height(shape() == Shape.NORMAL)
	if _plate_tween != null:
		_plate_tween.kill()
	if not is_inside_tree() or OptionsStore.new().reduce_motion:
		_plate.offset_bottom = to
		return
	_plate_tween = create_tween()
	_plate_tween.tween_property(_plate, "offset_bottom", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _plate_visible_height(titled: bool) -> float:
	if _has_recipes:
		return _plate_full_height(titled)
	return bare_plate_height if titled else compact_bare_plate_height


func _plate_full_height(titled: bool) -> float:
	return plate_height if titled else compact_plate_height


func _apply() -> void:
	var now: Shape = shape()
	_message.add_theme_font_size_override("font_size", wide_message_size if now == Shape.WIDE else message_size)
	_place_plate(now)
	match now:
		Shape.WIDE:
			_place_wide_bottom()
		_:
			_place_phone(now)
	_refresh_hint()


## 정보 판과 그 안: 제목 줄은 긴 폰에만 있다.
func _place_plate(now: Shape) -> void:
	var titled: bool = now == Shape.NORMAL
	_title.visible = titled
	_title_tiles.visible = titled
	_rule.visible = titled
	_set_width(_plate, _wide_width() if now == Shape.WIDE else plate_width)
	_place(_plate, top_margin, _plate_visible_height(titled))
	_place(_pause, 24.0 if titled else 28.0, 127.0)
	_place(_records, 196.0 if titled else 26.0, 174.0 if titled else 134.0)
	_records.offset_right = -30.0 if titled else -190.0
	_place(_recipes, 396.0 if titled else 184.0, 142.0)


## 폰: 캐릭터 줄은 정보 판 아래, 안내 칸은 화면 아래.
func _place_phone(now: Shape) -> void:
	var titled: bool = now == Shape.NORMAL
	_anchor_vertical(_row, 0.0)
	_set_width(_row, plate_width)
	_place(_row, top_margin + _plate_full_height(titled) + (row_gap if titled else compact_row_gap), _row_height())
	_set_width(_hint, plate_width)
	_place(_hint, -hint_top, hint_height)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_message.offset_left = -270.0
	_message.offset_right = 440.0
	_place(_message, -hint_top, hint_height)
	space_changed.emit(_row.offset_bottom + (bottom_gap if titled else compact_bottom_gap))
	bottom_space_changed.emit(bottom_space)


## 넓은 화면: 판 아래 한 줄에 캐릭터 줄(왼쪽)과 안내 칸(오른쪽). 능력 없는 캐릭터면 안내 칸이 줄 전체를 쓴다.
func _place_wide_bottom() -> void:
	var width: float = _wide_width()
	var height: float = _row_height()
	var top: float = -wide_bottom_margin - height
	var row_width: float = maxf(roundf(width * wide_row_share), _row.get_combined_minimum_size().x) if _row.visible else 0.0
	var split: float = -width / 2.0 + row_width
	_anchor_vertical(_row, 1.0)
	_row.offset_left = -width / 2.0
	_row.offset_right = split
	_place(_row, top, height)
	_hint.offset_left = split + (wide_gap if _row.visible else 0.0)
	_hint.offset_right = width / 2.0
	_place(_hint, top, height)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.offset_left = _hint.offset_left + wide_gap
	_message.offset_right = _hint.offset_right - wide_gap
	_place(_message, top, height)
	space_changed.emit(top_margin + compact_plate_height + wide_gap)
	bottom_space_changed.emit(wide_bottom_margin + height + wide_gap)


## 안내 칸 안: 넓은 화면은 칸이 짧아 한 번에 하나만 (메시지 > "밀어서 시작" > 네 색과 "스와이프").
func _refresh_hint() -> void:
	var wide: bool = shape() == Shape.WIDE
	_hint.visible = not _covered
	_message.visible = not _covered
	_start_hint.visible = _waiting
	_start_caption.visible = _waiting and _hint.visible and not wide
	_tiles.visible = not wide or not (_has_message or _waiting)
	_mode_label.visible = _tiles.visible and not _has_message  # 알릴 글이 있으면 그 자리까지 쓴다
	_tiles.offset_left = 24.0 if wide else 38.0
	_mode_label.offset_right = -24.0 if wide else -76.0
	_start_hint.anchor_right = 1.0 if wide else 0.0
	_start_hint.offset_left = 0.0 if wide else 231.0
	_start_hint.offset_right = 0.0 if wide else 640.0
	_start_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if wide else HORIZONTAL_ALIGNMENT_LEFT


func _wide_width() -> float:
	return minf(size.x - wide_side_margin * 2.0, wide_max_width)


func _row_height() -> float:
	return _row.offset_bottom - _row.offset_top


func _set_width(control: Control, width: float) -> void:
	control.offset_left = -width / 2.0
	control.offset_right = width / 2.0


func _anchor_vertical(control: Control, anchor: float) -> void:
	control.anchor_top = anchor
	control.anchor_bottom = anchor


func _place(control: Control, top: float, height: float) -> void:
	control.offset_top = top
	control.offset_bottom = top + height

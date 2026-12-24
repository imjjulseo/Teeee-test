class_name HudLayout
extends Control
## 게임 화면 HUD 배치 (안전 영역 안 전체, 디자인 너비 986 기준 가운데). 화면 높이에 따라 두 가지로 놓는다:
## - 보통 (긴 폰): 디자인 그대로 — 제목 줄, 기록 세 칸, 족보, 캐릭터 줄.
## - 낮은 화면 (9:16, 태블릿): 제목 줄을 빼고 일시정지 버튼을 기록 칸 옆으로 올린다 → 판이 작아지지 않는다.
## HUD가 쓰는 높이는 space_changed로 알린다 (main.tscn HudSpace가 받아 판 자리를 정한다).
## 아래쪽은 조작 방법에 따라: 스와이프 = 안내 칸 안에 문구, 방향키 = 방향키 아래 한 줄.

signal space_changed(height: float)

## 안전 영역 높이가 이보다 낮으면 낮은 화면 배치.
@export var compact_below: float = 2080.0
@export var top_margin: float = 20.0
@export_group("Normal")
@export var plate_height: float = 573.0
@export var row_gap: float = 35.0
@export var bottom_gap: float = 20.0
@export_group("Compact")
@export var compact_plate_height: float = 384.0
@export var compact_row_gap: float = 16.0
@export var compact_bottom_gap: float = 12.0

@onready var _plate: Control = %InfoPlate
@onready var _title: Control = %TitleLabel
@onready var _pause: Control = %PauseButton
@onready var _bar: Control = %TimeBar
@onready var _records: Control = %Records
@onready var _recipes: Control = %Recipes
@onready var _row: Control = %CharacterRow
@onready var _hint: Control = %HintPanel
@onready var _message: Label = %MessageLabel


func _ready() -> void:
	resized.connect(_apply)
	_apply()


func is_compact() -> bool:
	return size.y < compact_below


## 조작 방법에 맞춰 아래 안내 자리를 바꾼다.
func set_control_mode(mode: OptionsStore.ControlMode) -> void:
	var swipe: bool = mode == OptionsStore.ControlMode.SWIPE
	_hint.visible = swipe
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if swipe else HORIZONTAL_ALIGNMENT_CENTER
	_message.offset_left = -270.0 if swipe else -493.0
	_message.offset_right = 230.0 if swipe else 493.0
	_message.offset_top = -200.0 if swipe else -72.0
	_message.offset_bottom = -24.0 if swipe else -12.0


func _apply() -> void:
	var compact: bool = is_compact()
	var height: float = compact_plate_height if compact else plate_height
	var gap: float = compact_row_gap if compact else row_gap
	_title.visible = not compact
	_place(_plate, top_margin, height)
	_place(_row, top_margin + height + gap, _row.offset_bottom - _row.offset_top)
	if compact:
		_place(_pause, 28.0, 127.0)
		_place(_records, 26.0, 134.0)
		_records.offset_right = -190.0
		_place(_bar, 180.0, 12.0)
		_place(_recipes, 214.0, 142.0)
	else:
		_place(_pause, 24.0, 127.0)
		_place(_records, 196.0, 174.0)
		_records.offset_right = -30.0
		_place(_bar, 168.0, 12.0)
		_place(_recipes, 396.0, 142.0)
	space_changed.emit(_row.offset_bottom + (compact_bottom_gap if compact else bottom_gap))


func _place(control: Control, top: float, height: float) -> void:
	control.offset_top = top
	control.offset_bottom = top + height

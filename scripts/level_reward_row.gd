class_name LevelRewardRow
extends VBoxContainer
## 레벨 보상 화면의 한 줄 (기획서 8.1장, E38 · E61): 왼쪽 레벨 칸, 보상(코인 · 등급 색 선택권), 그 아래 한 줄(열리는 것 또는 상태), 오른쪽 상태 알약 또는 "받기".
## 줄 아래 기둥이 다음 줄(아래 레벨)로 이어지고 경험치만큼 찬다. 받을 수 있는 줄은 노랑, 받은 줄은 칸만 초록 (E71).
## "받기"를 누르면 claim_requested (E36). 보상 종류와 문구는 ProgressionConfig가 정한다.

signal claim_requested(level: int)

enum State { REACHED, CURRENT, NEXT, AHEAD }

## 줄 모양 (테마 변형: 줄 판넬, 레벨 칸).
const LOOK_LOCKED: Array[StringName] = [&"LevelRowPanel", &"LevelTilePanel"]
const LOOK_CLAIMABLE: Array[StringName] = [&"LevelClaimRowPanel", &"LevelTileClaimPanel"]
const LOOK_DONE: Array[StringName] = [&"LevelDoneRowPanel", &"LevelTileDonePanel"]

var level: int = 0
var state: State = State.AHEAD
var _claimable: bool = false
var _has_ticket: bool = false
var _notes: PackedStringArray = PackedStringArray()

@onready var _card: PanelContainer = %Card
@onready var _tile: Panel = %Tile
@onready var _level_label: Label = %LevelLabel
@onready var _coin_icon: TextureRect = %CoinIcon
@onready var _coin_label: Label = %CoinLabel
@onready var _ticket_pill: GradePill = %TicketPill
@onready var _note_label: Label = %NoteLabel
@onready var _state_label: Label = %StateLabel
@onready var _claim_button: Button = %ClaimButton
@onready var _stem_box: Control = %StemBox
@onready var _stem_fill: Control = %StemFill


## stem_ratio = 아래 레벨로 이어지는 기둥이 찬 비율 (지난 레벨 1, 다음 레벨은 지금 경험치 비율).
func show_level(p_level: int, progression: ProgressionConfig, p_state: State, p_stem_ratio: float, claimable: bool = false) -> void:
	level = p_level
	state = p_state
	_level_label.text = str(level)
	var coins: int = progression.coins_for_level(level)
	_coin_icon.visible = coins > 0
	_coin_label.visible = coins > 0
	_coin_label.text = "%d 코인" % coins
	_has_ticket = progression.ticket_levels.has(level)
	_ticket_pill.visible = _has_ticket
	if _has_ticket:
		var grade: int = progression.ticket_levels[level]
		_ticket_pill.show_grade(grade, "%s 선택권" % CharacterData.GRADE_NAMES[grade])
	_notes = progression.stage_note(level)
	_notes.append_array(progression.unlock_notes(level))
	_stem_box.visible = level > 1
	_stem_fill.anchor_top = 1.0 - clampf(p_stem_ratio, 0.0, 1.0)
	show_claim(claimable)


## 받을 보상이 있으면 "받기" 버튼, 아니면 상태 알약.
func show_claim(claimable: bool) -> void:
	_claimable = claimable
	var reached: bool = state == State.REACHED or state == State.CURRENT
	var look: Array[StringName] = LOOK_CLAIMABLE if claimable else (LOOK_DONE if reached else LOOK_LOCKED)
	_card.theme_type_variation = look[0]
	_tile.theme_type_variation = look[1]
	_claim_button.visible = claimable
	_state_label.visible = not claimable
	_state_label.text = LevelRewardRow.state_text(state, level)
	_state_label.theme_type_variation = &"PillReceivedLabel" if reached else &"PillMutedLabel"
	_note_label.text = _note()
	_note_label.theme_type_variation = &"ClaimNoteLabel" if claimable else (&"DoneNoteLabel" if reached else &"OnPaperBoldLabel")


func is_claimable() -> bool:
	return _claimable


## 받기 버튼 (스모크가 누른다).
func claim_button() -> Button:
	return _claim_button


## 선택권이 있는 레벨인지 (등급 색 알약이 보인다).
func has_ticket() -> bool:
	return _has_ticket


## 기둥이 찬 비율 (테스트/디버그용).
func stem_ratio() -> float:
	return 1.0 - _stem_fill.anchor_top


## 보이는 보상 문구 (테스트/디버그용).
func rewards_text() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for label: Label in [_coin_label, _ticket_pill, _note_label] as Array[Label]:
		if label.visible:
			parts.append(label.text)
	return " / ".join(parts)


## 보상 아래 한 줄: 받을 수 있으면 그 말, 아니면 이 레벨에서 열리는 것, 없으면 언제 열리는지.
func _note() -> String:
	if _claimable:
		return "보상을 받을 수 있어요"
	if not _notes.is_empty():
		return " / ".join(_notes)
	match state:
		State.REACHED:
			return "보상을 받았어요"
		State.CURRENT:
			return "지금 레벨이에요"
	return "레벨 %d에 열려요" % level


func _on_claim_button_pressed() -> void:
	claim_requested.emit(level)


## 상태 알약의 글. Lv1은 보상이 없어 "받음"이 아니다.
static func state_text(p_state: State, p_level: int = 2) -> String:
	match p_state:
		State.REACHED, State.CURRENT:
			return "받음" if p_level >= ProgressStore.FIRST_REWARD_LEVEL else "시작"
		State.NEXT:
			return "다음"
	return "잠김"


## level 줄의 상태 (current = 지금 계정 레벨).
static func state_for(p_level: int, current: int) -> State:
	if p_level < current:
		return State.REACHED
	if p_level == current:
		return State.CURRENT
	return State.NEXT if p_level == current + 1 else State.AHEAD

class_name PuzzleBoardCard
extends VBoxContainer
## 퍼즐 판 카드 하나 (메뉴 > 퍼즐, E38 · E61): 무대에 번호 알약 · 이름 · 판 모양 미리보기, 최소 이동 횟수, 첫 클리어 보상(받았으면 별점), 퍼즐 시작.
## 앞 판을 풀기 전에는 무대를 어둡게 + 자물쇠, 시작할 수 없다. 시작을 누르면 chosen(id).

signal chosen(id: String)

var board_id: String = ""

@onready var _number: Label = %Number
@onready var _title: FitLabel = %BoardTitle
@onready var _mini: PuzzleMiniView = %Mini
@onready var _min_moves: Label = %MinMoves
@onready var _stars: StarRow = %Stars
@onready var _reward_row: Control = %RewardRow
@onready var _reward: Label = %RewardLabel
@onready var _lock: Control = %LockOverlay
@onready var _start: Button = %StartButton


## number = 목록 번호(1부터), min_moves = 최소 수, reward = 아직 받지 않은 첫 클리어 코인, open = 풀 수 있다 (PuzzleMenu).
func setup(def: PuzzleDef, number: int, min_moves: int, stars: int, reward: int, open: bool) -> void:
	board_id = def.id
	_number.text = "PUZZLE %02d" % number
	_title.show_text(def.title)
	_mini.show_def(def)
	_min_moves.text = "최소 이동 횟수 %d수" % min_moves
	_stars.show_stars(stars)
	_stars.visible = reward <= 0
	_reward_row.visible = reward > 0
	_reward.text = "첫 클리어 보상 %d 코인" % reward if reward > 0 else ""
	_lock.visible = not open
	_start.disabled = not open
	_start.text = "퍼즐 시작" if open else "앞 퍼즐을 풀면 열려요"


func stars_text() -> String:
	return _stars.shown_text()


func reward_text() -> String:
	return _reward.text


func number_text() -> String:
	return _number.text


func is_locked() -> bool:
	return _start.disabled


func start_button() -> Button:
	return _start


## 퍼즐 시작 (puzzle_board_card.tscn에서 연결).
func _on_start_button_pressed() -> void:
	chosen.emit(board_id)

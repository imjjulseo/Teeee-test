class_name PuzzleBoardCard
extends VBoxContainer
## 퍼즐 판 카드 하나 (메뉴 > 퍼즐, E38 · E61): 무대에 번호 알약 · 이름 · 판 모양 미리보기, 최소 이동 횟수, 별점 보상, 퍼즐 시작.
## 보상 줄: 풀기 전에는 별마다 받는 코인, 별이 모자라면 지금 별 + 더 받을 코인, 다 받았으면 별점만 (E63).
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
@onready var _reward_icon: Control = %RewardIcon
@onready var _reward_stars: StarRow = %RewardStars
@onready var _lock: Control = %LockOverlay
@onready var _start: Button = %StartButton


## number = 목록 번호(1부터), min_moves = 최소 수, reward = 보상 문구(다 받았으면 빈 문자열), open = 풀 수 있다 (PuzzleMenu).
func setup(def: PuzzleDef, number: int, min_moves: int, stars: int, reward: String, open: bool) -> void:
	board_id = def.id
	_number.text = "PUZZLE %02d" % number
	_title.show_text(def.title)
	_mini.show_def(def)
	_min_moves.text = "최소 이동 횟수 %d수" % min_moves
	_stars.show_stars(stars)
	_stars.visible = reward.is_empty()
	_reward_row.visible = not reward.is_empty()
	_reward.text = reward
	_reward_stars.show_stars(stars)
	_reward_stars.visible = stars > 0
	_reward_icon.visible = stars == 0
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

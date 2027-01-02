class_name PuzzleMenuScreen
extends Control
## 메뉴 > 퍼즐 (기획서 8.1 · 8.8장, E28·E38): 블록 모으기 판 카드를 한 장씩 좌우로 넘긴다(PuzzlePager, 이전 · 다음 버튼, 단계 구분 없이 1번부터, PuzzleMenu).
## 판마다 미리보기 + 최소 수 + 별점 보상 또는 별. 앞 판을 풀어야 다음 판이 열린다. 풀기는 PuzzleRequest를 적고 play_requested
## (puzzle_menu.tscn에서 씬 전환). 처음 열면 스포트라이트로 한 번 안내한다 (HTML spotOnce _pz, 튜토리얼 흐름의 마지막 단계).

signal play_requested

@export var book: PuzzleBook
@export var board_card_scene: PackedScene
## 처음 볼 때 안내 문구 (비어 있으면 안내 없이 본 것으로만 적는다).
@export var tips: FirstViewTips
@export var spotlight: SpotlightOverlay
## 저장 파일. 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
@export var save_path: String = ""

var store: PuzzleStore
var menu: PuzzleMenu
var _cards: Array[PuzzleBoardCard] = []
var _guides: GuideQueue

@onready var _pager: PuzzlePager = %Pager
@onready var _window: Control = %Window


func _ready() -> void:
	book = PuzzleBook.ensure_valid(book)
	store = PuzzleStore.new(save_path)
	menu = PuzzleMenu.new(book, store)
	var boards: Array[PuzzleDef] = menu.boards()
	for i: int in boards.size():
		var id: String = boards[i].id
		var card: PuzzleBoardCard = board_card_scene.instantiate() as PuzzleBoardCard
		_pager.add_child(card)
		card.setup(boards[i], i + 1, menu.min_moves(id), store.stars_of(id), menu.reward_text(id), menu.is_open(id))
		card.chosen.connect(_on_board_chosen)
		_cards.append(card)
	_pager.begin(boards.size(), _next_to_solve())
	(%TopBar as TopBar).setup(save_path)
	(%BottomNav as BottomNav).setup(save_path)
	_queue_guides(TutorialStore.new(save_path))


func cards() -> Array[PuzzleBoardCard]:
	return _cards


## 그 번호(0부터)의 판으로 바로 넘긴다 (테스트/디버그용).
func show_board(index: int) -> void:
	_pager.go_to(index, false)


## 처음 볼 때 안내가 떠 있는지 / 그 키 (테스트/디버그용).
func guide_key() -> String:
	return _guides.current_key() if _guides != null else ""


func _queue_guides(tutorial: TutorialStore) -> void:
	if tips == null or spotlight == null:
		tutorial.mark_seen(TutorialStore.SEEN_PUZZLES)
		return
	_guides = GuideQueue.new(spotlight, tutorial)
	var grid: Control = _window
	_guides.add(TutorialStore.SEEN_PUZZLES, tips.puzzles_head, tips.puzzles_text,
		func() -> Array[Rect2]: return [grid.get_global_rect()] as Array[Rect2])
	var nav: Control = %BottomNav as Control
	_guides.add(TutorialStore.SEEN_TOUR_END, tips.tour_end_head, tips.tour_end_text,
		func() -> Array[Rect2]: return [nav.get_global_rect()] as Array[Rect2], true, _refresh_bars)
	_guides.start(self)


func _on_spotlight_tapped() -> void:
	if _guides != null:
		_guides.next()
	_refresh_bars()


## 안내를 봤으니 메뉴가 모두 열린다.
func _refresh_bars() -> void:
	(%TopBar as TopBar).refresh()
	(%BottomNav as BottomNav).refresh()


## 처음 보일 판: 풀 차례인 판 (열린 마지막 판).
func _next_to_solve() -> int:
	var last_open: int = 0
	for i: int in _cards.size():
		if not _cards[i].is_locked():
			last_open = i
	return last_open


## 넘길 때마다 "2 / 11"과 이전 · 다음 버튼 (puzzle_menu.tscn에서 연결).
func _on_pager_scrolled(position_now: float, count: int) -> void:
	(%CurrentLabel as Label).text = str(roundi(position_now) + 1)
	(%TotalLabel as Label).text = "/ %d" % count
	(%PrevButton as Button).disabled = position_now <= 0.5
	(%NextButton as Button).disabled = position_now >= float(count) - 1.5


func _on_board_chosen(id: String) -> void:
	PuzzleRequest.board(id)
	play_requested.emit()

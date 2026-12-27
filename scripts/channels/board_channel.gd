class_name BoardChannel
extends Node
## 보드 화면(BoardView)용 이벤트 채널. GameController가 판마다 bind()로 세션 이벤트를 연결하고,
## 보드 쪽 View는 이 채널의 signal만 구독한다 (연결은 main.tscn에 명시).

signal board_created(board: Board)
## 능력이 판을 통째로 바꿨다 (거울). 칸은 그대로 두고 다시 그린다.
signal board_rearranged(board: Board)
signal character_ready(character: CharacterData)
signal move_started(result: Board.MoveResult)
signal move_blocked(result: Board.MoveResult)
signal matched(center: Vector2i, color: int, cells: Array[Vector2i])
signal cells_refilled(cells: Array[Vector2i])
## 능력(연금술사 "연금술")으로 색이 바뀐 칸.
signal cells_changed(cells: Array[Vector2i])
## 금화가 붙거나 사라진 칸.
signal coins_changed(cells: Array[Vector2i])
## 능력의 판 위 표시 (깃발·구역).
signal marks_changed(marks: Array[BoardMark])
## 이번 판의 능력 (없으면 null). 이펙트가 남은 시간 · 횟수를 읽기만 한다.
signal ability_ready(ability: Ability)
## 능력이 발동했다 · 족보가 진행하거나 완성됐다 (판 위의 능력 움직임과 완성 요리).
signal ability_triggered(message: String)
signal recipes_updated(recipes: RecipeSet, outcome: RecipeSet.ClearOutcome)
## 업적 지표가 올랐다: 상시형 능력이 일한 순간을 이펙트가 알아본다 (CharacterEffect.cue_metrics).
signal metric_changed(key: StringName)
## 능력이 블록을 터뜨렸다 (폭파범 연쇄).
signal cells_blasted(cells: Array[Vector2i], color: int)
## 블록 표시 방식 (색약·레트로, null = 보통).
signal display_style_changed(style: DisplayStyle)
## 튜토리얼이 퍼즐 모양을 깔았다 (판은 이미 다시 그렸다): origin(내 칸)에서 가까운 칸부터 튀어나오는 연출만.
signal cells_stamped(cells: Array[Vector2i], origin: Vector2i)
## 새 판이 깔렸다 (판 시작 때 한 번, board_created 다음): 왼쪽 열부터 차례로 나타나는 연출 (E45).
signal board_dealt


## 새 판의 세션 이벤트를 이 채널로 연결하고, 초기 상태(캐릭터 외형 → 보드)를 알린다.
func bind(session: GameSession, character: CharacterData) -> void:
	session.move_started.connect(move_started.emit)
	session.move_blocked.connect(move_blocked.emit)
	session.matched.connect(matched.emit)
	session.cells_refilled.connect(cells_refilled.emit)
	session.cells_changed.connect(cells_changed.emit)
	session.coins_changed.connect(coins_changed.emit)
	session.marks_changed.connect(marks_changed.emit)
	session.cells_blasted.connect(cells_blasted.emit)
	session.display_style_changed.connect(display_style_changed.emit)
	session.board_rearranged.connect(board_rearranged.emit)
	session.ability_triggered.connect(ability_triggered.emit)
	session.recipes_updated.connect(recipes_updated.emit)
	session.metrics.changed.connect(func(key: StringName, _amount: int) -> void: metric_changed.emit(key))
	character_ready.emit(character)
	ability_ready.emit(session.ability)
	display_style_changed.emit(session.display_style())
	board_created.emit(session.board)
	board_dealt.emit()
	marks_changed.emit(session.board_marks())

class_name MainMenu
extends Control
## 메인 화면 (기획서 8.1장, E38 · E61 · E71). 위 줄(TopBar), 경험치 2배 칸(충전 수, E44), 로고, 최고 기록, 받침 위의 장착한 캐릭터(%StartSlot, 보기만 함), 아래 줄(BottomNav).
## 아래 줄 가운데 홈 버튼을 위로 밀었다 놓으면 버튼이 받침 위 캐릭터 자리로 올라가며 게임이 시작된다 (BottomNav.start_swiped, E63).
## 메뉴 버튼은 튜토리얼 흐름(TutorialFlow)에 따라 열리고, 안내 중에는 지금 누를 버튼만 밝히고 나머지는 막는다 (%Gate, E62 · E75). 첫 뽑기 유도 단계에서는 밀어도 상점으로 간다 (shop_requested).
## 씬 전환은 main_menu.tscn에서 signal → SceneNavigator로 연결한다.

signal start_game_requested
signal shop_requested
## 안내할 것 없이 홈이 열렸다 (차례가 된 설문은 이때 뜬다, main_menu.tscn에서 SurveyHost에 연결).
signal settled

## 경험치 2배 충전 수치 (최대 개수 · 충전 시간).
@export var progression: ProgressionConfig
## 판을 이만큼 하기 전까지 스와이프 안내가 깜빡인다 (그 뒤에는 가만히 보인다).
@export var hint_games: int = 3
## 블록이 받침 위 자리로 올라가는 시간, 안내가 깜빡이는 주기.
@export var start_fly_time: float = 0.32
@export var hint_period: float = 1.2
## 저장 파일. 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
@export var save_path: String = ""

var flow: TutorialFlow
var unlocks: MenuUnlocks = MenuUnlocks.new()
var _starting: bool = false
var _reduce_motion: bool = false
## 경험치 2배: 가득 찼는지, 다음 한 개가 차는 시각, 남은 시간을 마지막으로 그린 시각 (유닉스 초).
var _boost_full: bool = true
var _boost_next_at: int = 0
var _boost_shown_at: int = 0

@onready var _top_bar: TopBar = %TopBar
@onready var _nav: BottomNav = %BottomNav
@onready var _best_label: FitLabel = %BestLabel
@onready var _start_slot: CharacterBlockView = %StartSlot
@onready var _hint: Control = %SwipeHint
@onready var _gate: FlowGate = %Gate


func _ready() -> void:
	flow = TutorialFlow.current(save_path)
	unlocks = flow.unlocks()
	_reduce_motion = OptionsStore.new(save_path).reduce_motion
	_top_bar.setup(save_path)
	_nav.setup(save_path)
	_best_label.show_text(NumberText.with_commas(BestScoreStore.new(save_path).best))
	_show_character(_nav.equipped())
	_show_boosts()
	_show_hint()
	if is_inside_tree():
		_set_block_reach.call_deferred()
		_start_guide.call_deferred()


## 받침 위에 장착한 캐릭터를 보인다.
func _show_character(data: CharacterData) -> void:
	if data == null:
		return
	_start_slot.show_character(data)
	(%CharacterName as Label).text = data.display_name


## 튜토리얼 안내: 지금 누를 버튼만 밝히고 나머지를 막는다. 자리가 정해진 뒤에 잰다.
func _start_guide() -> void:
	if flow.highlighted_entry() < 0:
		settled.emit()
		return
	await get_tree().process_frame
	if is_inside_tree() and not _starting:
		var lit: Array[Control] = _nav.guide_labels()
		if _hint.visible:
			lit.append(_hint)
		_gate.hold(_nav.guide_target(), lit, [_top_bar.options_button()] as Array[Control],
			FlowGate.Gesture.SWIPE_UP if flow.allows(MenuUnlocks.Entry.START) else FlowGate.Gesture.TAP, _nav.guide_inset())


## 안내로 화면을 막았는지 (테스트/디버그용).
func is_guiding() -> bool:
	return _gate.is_holding()


## 지금 메뉴 버튼이 눌릴 수 있는지 (테스트/디버그용).
func is_entry_enabled(entry: MenuUnlocks.Entry) -> bool:
	return flow.allows(entry)


## 빛나는 버튼 (없으면 -1).
func highlighted_entry() -> int:
	return flow.highlighted_entry()


## 스와이프 안내가 보이는지 (테스트/디버그용).
func shows_swipe_hint() -> bool:
	return _hint.visible


## 경험치 2배 칸: 충전된 만큼 왼쪽부터 채운다 (E44). 칸 수는 씬에 고정(최대 5).
func _show_boosts() -> void:
	progression = ProgressionConfig.ensure_valid(progression)
	var now: int = ExpBoost.now()
	var progress: ProgressStore = ProgressStore.new(save_path)
	var charges: int = progress.boost_charges(progression, now)
	var cells: Array[Node] = %BoostCells.get_children()
	for i: int in cells.size():
		(cells[i] as Control).theme_type_variation = &"BoostCellFullPanel" if i < charges else &"BoostCellPanel"
	_boost_full = charges >= progression.boost_max
	_boost_next_at = now + progress.boost_seconds_to_next(progression, now)
	_show_boost_timer(now)


## 칸 오른쪽의 다음 충전까지 남은 시간 (가득 찼으면 "충전 완료"). 0이 되면 칸을 다시 채운다.
func _show_boost_timer(now: int) -> void:
	var label: Label = %BoostTimer as Label
	label.visible = not _boost_full
	(%BoostFull as Label).visible = _boost_full
	if _boost_full:
		return
	var left: int = _boost_next_at - now
	if left <= 0:
		_show_boosts()
		return
	label.text = "다음 충전 %s" % MainMenu.clock_text(left)
	_boost_shown_at = now


func _process(_delta: float) -> void:
	if _boost_full:
		return
	var now: int = ExpBoost.now()
	if now != _boost_shown_at:  # 1초에 한 번만 글자를 바꾼다
		_show_boost_timer(now)


## 남은 초를 "4:59:07"로.
static func clock_text(seconds: int) -> String:
	var left: int = maxi(seconds, 0)
	return "%d:%02d:%02d" % [left / 3600, (left % 3600) / 60, left % 60]


## 보이는 남은 시간 글 (가득 찼으면 빈 문자열, 테스트/디버그용).
func boost_timer_text() -> String:
	return (%BoostTimer as Label).text if (%BoostTimer as Label).visible else ""


## 채워진 경험치 2배 칸 수 (테스트/디버그용).
func shown_boosts() -> int:
	var filled: int = 0
	for cell: Node in %BoostCells.get_children():
		filled += 1 if (cell as Control).theme_type_variation == &"BoostCellFullPanel" else 0
	return filled


## 홈 버튼을 받침 위 캐릭터 자리까지 끌어 올릴 수 있게 한다. 자리가 정해진 뒤에 잰다.
func _set_block_reach() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		_nav.set_block_reach(_nav.block().global_position.y - _start_spot().y)


## 홈 버튼이 올라가 앉는 자리: 받침 위 캐릭터와 가운데가 맞게 (크기가 서로 달라 왼쪽 위를 맞추면 옆으로 샌다, E62).
func _start_spot() -> Vector2:
	return _start_slot.get_global_rect().get_center() - _nav.block().get_global_rect().size / 2.0


func _show_hint() -> void:
	_hint.visible = flow.allows(MenuUnlocks.Entry.START)  # 다른 버튼을 누를 차례면 안내가 어긋나지 않게
	var is_new: bool = AchievementStore.new(save_path).stat("games") < hint_games
	if _hint.visible and is_new and is_inside_tree() and not _reduce_motion:
		var tween: Tween = _hint.create_tween().set_loops()
		tween.tween_property(_hint, "modulate:a", 0.35, hint_period / 2.0).set_trans(Tween.TRANS_SINE)
		tween.tween_property(_hint, "modulate:a", 1.0, hint_period / 2.0).set_trans(Tween.TRANS_SINE)


## 받침 위 캐릭터는 보기만 하는 그림이다. 게임이 시작될 줄 알고 누르는지를 적는다 (입력은 그대로 흘려보낸다).
func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if (%SurveyHost as SurveyHost).is_open():
		return
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _start_slot.get_global_rect().has_point(click.position):
		Records.event("가운데 캐릭터 누름")


## 홈 버튼을 위로 밀었다 놓았다 (main_menu.tscn에서 BottomNav.start_swiped에 연결).
func _on_start_swiped() -> void:
	if _starting:
		return
	_starting = true
	_gate.release()
	if flow.start_goes_to_shop() or _reduce_motion or not is_inside_tree():
		_leave()
		return
	var block: Control = _nav.block()
	var seat: Rect2 = _start_slot.get_global_rect()
	block.pivot_offset = Vector2.ZERO
	_start_slot.pivot_offset = _start_slot.size / 2.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_start_slot, "scale", Vector2.ONE * 0.4, start_fly_time * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_start_slot, "modulate:a", 0.0, start_fly_time * 0.7)
	tween.tween_property(block, "global_position", seat.position, start_fly_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(block, "scale", seat.size / block.size, start_fly_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(_leave)


func _leave() -> void:
	if flow.start_goes_to_shop():
		shop_requested.emit()
	else:
		start_game_requested.emit()

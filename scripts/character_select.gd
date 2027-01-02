class_name CharacterSelect
extends Control
## 캐릭터 화면 (기획서 8.1장, E38): 위 줄, 좌우로 넘기는 캐릭터 정보(CharacterCarousel), 아래 줄. 카드 목록 없이 바로 정보가 보인다.
## 장착은 CharacterCollection으로 처리한다. 해금은 상점에서 한다 (E36). 튜토리얼 · 체험은 TrialRequest에 캐릭터를 적고 trial_started
## (character_select.tscn에서 게임 씬 전환에 연결). 열릴 때 아래 줄의 캐릭터 버튼에서 타일이 올라와 정보의 타일이 된다.

signal trial_started

@export var roster: CharacterRoster
## 튜토리얼 · 체험 (튜토리얼이 있는 캐릭터만).
@export var lessons: CharacterTutorialBook
## 처음 볼 때 안내 (처음 열면 설명한다, 8.8장).
@export var tips: FirstViewTips
@export var spotlight: SpotlightOverlay
## 블록이 올라오는 시간.
@export var rise_time: float = 0.28
## 저장 파일. 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
@export var save_path: String = ""

var collection: CharacterCollection
var _characters: Array[CharacterData] = []
var _best: BestScoreStore
var _guides: GuideQueue
## 첫 안내에서 넘겨 보기 전에 보이던 판 (-1 = 넘겨 보라고 하지 않는 중, E76).
var _browse_from: int = -1
## 넘겨 본 캐릭터 (테스트 기록).
var _looks: CharacterLooks = CharacterLooks.new()

@onready var _top_bar: TopBar = %TopBar
@onready var _nav: BottomNav = %BottomNav
@onready var _carousel: CharacterCarousel = %Carousel
@onready var _flying: CharacterBlockView = %FlyingBlock
@onready var _gate: FlowGate = %Gate


func _ready() -> void:
	collection = CharacterCollection.new(roster, ProgressStore.new(save_path), CharacterStore.new(save_path))
	_best = BestScoreStore.new(save_path)
	_characters = collection.sorted()
	_top_bar.setup(save_path)
	_nav.setup(save_path)
	var start_index: int = _index_of(TrialRequest.take_return_character())  # 체험하고 돌아오면 그 캐릭터 판
	if start_index < 0:
		start_index = _characters.find(collection.equipped_character())
	_carousel.setup(_characters.size(), _render_page, start_index)
	_flying.visible = false
	var guided: bool = _queue_guide(TutorialStore.new(save_path))
	if not guided and is_inside_tree():
		_hold_gate.call_deferred()
	if not guided and is_inside_tree() and not OptionsStore.new(save_path).reduce_motion:
		_play_block_rise.call_deferred()


func _index_of(id: StringName) -> int:
	for i: int in _characters.size():
		if _characters[i].id == id:
			return i
	return -1


## 넘기는 판 (테스트/디버그용).
func carousel() -> CharacterCarousel:
	return _carousel


## 지금 보이는 캐릭터.
func shown_character() -> CharacterData:
	return _characters[_carousel.index]


## 그 캐릭터의 판으로 바로 넘긴다 (테스트/디버그용).
func show_character(id: StringName) -> void:
	for i: int in _characters.size():
		if _characters[i].id == id:
			_carousel.go_to(i, false)
			return


## 지금 장착한 캐릭터 id.
func selected_id() -> StringName:
	return collection.equipped_character().id


## 처음 볼 때 안내가 떠 있는지 (테스트/디버그용).
func is_guiding() -> bool:
	return _guides != null and _guides.is_open()


func _render_page(info: CharacterInfo, index: int) -> void:
	var data: CharacterData = _characters[index]
	info.show_for_equip(data, collection.status_of(data), collection.is_veiled(data), _best.best_of(data.id),
		lessons != null and lessons.find(data.id) != null)


## 처음 열면 넘기는 판 안내 (HTML spotOnce _chr). 본 기록은 튜토리얼 흐름(게임 시작이 빛남)에도 쓴다. 안내를 띄우면 true.
func _queue_guide(tutorial: TutorialStore) -> bool:
	if tips == null or spotlight == null:
		tutorial.mark_seen(TutorialStore.SEEN_CHARACTERS)
		return false
	_guides = GuideQueue.new(spotlight, tutorial)
	var area: Control = _carousel
	if not _guides.add(TutorialStore.SEEN_CHARACTERS, tips.characters_head, tips.characters_text,
			func() -> Array[Rect2]: return [area.get_global_rect()] as Array[Rect2]):
		return false
	_carousel.input_enabled = false
	_guides.start(self)
	return true


func _on_spotlight_tapped() -> void:
	if _guides != null:
		_guides.next()
	_carousel.input_enabled = not is_guiding()
	_nav.refresh()
	if not is_guiding():
		_browse_from = _carousel.index
	_hold_gate()


## 첫 안내 중 (E75 · E76): 안내가 넘겨 보라고 했으니 먼저 한 번 넘겨 보게 하고, 그다음 홈 버튼을 가리킨다. 무대(넘기기 · 캐릭터 누르기)는 그동안에도 된다.
## 장착과 튜토리얼 / 체험은 안내가 끝난 뒤에 눌린다.
func _hold_gate() -> void:
	if is_guiding():
		return
	var home: Control = _nav.guide_target()
	var open: Array[Control] = [_top_bar.options_button(), _carousel.stage_area()]
	if home != null and _browse_from >= 0:
		_gate.hold(_carousel.stage_area(), [_carousel] as Array[Control], open, FlowGate.Gesture.SWIPE_SIDE)
		return
	var lit: Array[Control] = _nav.guide_labels()
	lit.append(_carousel)
	_gate.hold(home, lit, open, FlowGate.Gesture.TAP, _nav.guide_inset())


## 한 번 넘겨 봤다: 이제 홈 버튼을 가리킨다.
func _check_browsed() -> void:
	if _browse_from >= 0 and _carousel.index != _browse_from:
		_browse_from = -1
		_hold_gate()


## 아래 줄의 캐릭터 버튼에서 타일이 올라와 정보의 타일이 된다.
func _play_block_rise() -> void:
	await get_tree().process_frame  # 자리가 정해진 뒤
	if not is_inside_tree():
		return
	var page: CharacterInfo = _carousel.current_page()
	var from: Control = _nav.current_icon()
	var to: Control = page.block()
	_flying.show_character(page.character, collection.is_veiled(page.character))
	_flying.global_position = from.global_position
	_flying.size = from.size
	_flying.visible = true
	to.modulate.a = 0.0
	page.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_flying, "global_position", to.global_position, rise_time)
	tween.tween_property(_flying, "size", to.size, rise_time)
	tween.tween_property(page, "modulate:a", 1.0, rise_time)
	tween.chain().tween_callback(func() -> void:
		_flying.visible = false
		to.modulate.a = 1.0)


## 넘기는 판이 움직였다: 가까운 판의 캐릭터를 보고 있는 것으로 센다.
func _on_carousel_scrolled(position: float, _count: int) -> void:
	if not _characters.is_empty():
		var seen: CharacterData = _characters[clampi(roundi(position), 0, _characters.size() - 1)]
		_looks.look_at(seen, collection.progress.is_unlocked(seen.id))
		_check_browsed()


func _on_character_touched() -> void:
	_looks.touch()


func _exit_tree() -> void:
	_looks.write()


## 판의 장착하기 (character_select.tscn에서 연결).
func _on_equip_requested(character: CharacterData) -> void:
	if collection.equip(character):
		_carousel.refresh()
		_nav.refresh()


## 판의 튜토리얼 · 체험: 체험 판을 캐릭터 튜토리얼부터 (끝나면 이 화면으로).
func _on_lesson_requested(character: CharacterData) -> void:
	TrialRequest.character_id = character.id
	TrialRequest.return_character_id = character.id
	trial_started.emit()

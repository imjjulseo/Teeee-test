class_name BottomNav
extends Control
## 메뉴 화면 공통 아래 줄 (기획서 8.1장, E38·E43·E61·E63): 상점 · 캐릭터 · [홈 = 장착한 캐릭터 블록] · 업적 · 퍼즐. 설정은 위 줄의 톱니바퀴.
## 지금 화면의 버튼은 자기 색 타일로 솟아 있고, 다시 누르면 메인으로 간다. 버튼은 튜토리얼 흐름(TutorialFlow)에 따라 잠기고, 지금 누를 버튼이 빛난다.
## 안내 중에는 빛나는 버튼(과 지금 화면 버튼)만 눌린다 (E62). 메인은 guide_rects로 그 버튼만 밝히고 나머지를 어둡게 한다.
## 가운데 캐릭터 블록은 홈 버튼: 다른 화면에서는 작고 누르면 메인으로 간다. 메인에서는 크고, 위로 밀었다 놓으면 start_swiped (메인이 게임을 시작한다). 메인에서 누르기만 하면 아무 일도 없다.
## 받을 수 있는 업적 보상이 있으면 업적 버튼에 점. 주인 화면이 _ready에서 setup을 부르고, 상태가 바뀌면 refresh를 부른다.
## 솟은 타일은 화면 내용 위에 그려진다 — 팝업(설명창·뽑기 결과·확인창)은 z_index 2라 그 위를 덮는다.

signal start_swiped

## 메인이 아닐 때의 홈 버튼 자리 (1020 너비 줄 기준)와 이름 자리.
const HOME_SMALL: Rect2 = Rect2(447, 76, 126, 126)
const HOME_SMALL_LABEL: Rect2 = Rect2(426, 213, 168, 44)
## 솟은 버튼 둘레의 홈 크기.
const TAB_CUTOUT: float = 174.0

## 이 화면 (START = 메인, OPTIONS = 설정은 아래 줄에 버튼이 없다).
@export var current: MenuUnlocks.Entry = MenuUnlocks.Entry.START
@export var roster: CharacterRoster
@export var achievements: AchievementBook
## 지금 화면 버튼이 솟아오르는 시간, 솟는 높이(px), 솟기 전 타일 배율, 솟은 버튼의 그림 배율.
@export var pop_time: float = 0.23
@export var pop_rise: float = 35.0
@export var pop_from_scale: float = 0.66
@export var active_icon_scale: float = 0.94
## 솟은 업적 버튼의 알림 점이 함께 올라가는 높이(px).
@export var dot_rise: float = 58.0
## 잠긴 버튼의 투명도.
@export var locked_alpha: float = 0.35
## 줄 높이(선반 아래 끝까지)와, 안전 영역 여백이 없을 때 화면 아래 끝에서 띄우는 거리(px).
@export var dock_height: float = 272.0
@export var min_bottom_gap: float = 16.0
## 레벨 버튼을 빛낼 때 쓰는 위 줄 (없으면 빛내지 않는다).
@export var top_bar: TopBar

var _save_path: String = ""
var _popped: bool = false
var _icon_rest: float = 0.0
var _dot_rest: float = 0.0


func _ready() -> void:
	set_notify_transform(true)
	_fit_to_bottom()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_RESIZED:
		_fit_to_bottom()


func setup(save_path: String = "") -> void:
	_save_path = save_path
	refresh()


## 화면 아래 끝에 붙지 않게 한다: 안전 영역이 이미 띄운 만큼은 빼고 더한다.
func _fit_to_bottom() -> void:
	if not is_inside_tree():
		return
	var below: float = maxf(get_viewport_rect().size.y - get_global_rect().end.y, 0.0)
	custom_minimum_size.y = dock_height + maxf(min_bottom_gap - below, 0.0)


## 저장 파일의 지금 값으로 잠금 · 알림 점 · 빛남을 다시 보인다.
func refresh() -> void:
	var flow: TutorialFlow = TutorialFlow.current(_save_path)
	for entry: MenuUnlocks.Entry in _buttons():
		var button: Button = _buttons()[entry]
		button.disabled = entry != current and not flow.allows(entry)
		_show_locked(button, not flow.unlocks().is_open(entry))
		button.modulate.a = locked_alpha if button.disabled and flow.unlocks().is_open(entry) else 1.0
		(button.get_node("Label") as Label).theme_type_variation = &"DockActiveLabel" if entry == current else &"DockLabel"
	_show_home_button(flow.allows(MenuUnlocks.Entry.START))
	(%AchievementsDot as Control).visible = flow.allows(MenuUnlocks.Entry.ACHIEVEMENTS) and _has_claimable_achievement()
	_glow(flow.highlighted_entry())
	_pop_current()


## 아직 열리지 않은 버튼은 아이콘 대신 자물쇠 (열렸지만 안내 중이라 못 누르는 버튼은 흐리게만).
func _show_locked(button: Button, locked: bool) -> void:
	(button.get_node("Icon") as CanvasItem).self_modulate.a = 0.0 if locked else 1.0
	(button.get_node("Lock") as CanvasItem).visible = locked


## 가운데 캐릭터 블록 (메인의 시작 연출이 위치를 본다).
func block() -> CharacterBlockView:
	return %Block as CharacterBlockView


## 장착한 캐릭터 (캐릭터 목록이 없으면 null).
func equipped() -> CharacterData:
	if roster == null:
		return null
	return CharacterCollection.new(roster, ProgressStore.new(_save_path), CharacterStore.new(_save_path)).equipped_character()


## 이 화면 버튼의 그림 (캐릭터 화면의 올라오는 연출이 위치를 본다). 버튼이 없는 화면이면 null.
func current_icon() -> Control:
	var button: Button = _buttons().get(current, null)
	return button.get_node("Tile") as Control if button != null else null


## 지금 화면 버튼이 솟아 있는지 (테스트/디버그용).
func is_popped(entry: MenuUnlocks.Entry) -> bool:
	return _buttons().has(entry) and (_buttons()[entry].get_node("Tile") as Control).visible


## 홈 블록을 위로 끌어 올릴 수 있는 거리 (메인: 시작 칸까지).
func set_block_reach(distance: float) -> void:
	(%BlockGesture as BlockGesture).max_lift = distance


## 받을 업적 보상 표시가 보이는지 (테스트/디버그용).
func shows_achievement_dot() -> bool:
	return (%AchievementsDot as Control).visible


func _buttons() -> Dictionary[MenuUnlocks.Entry, Button]:
	return {
		MenuUnlocks.Entry.SHOP: %ShopButton as Button,
		MenuUnlocks.Entry.CHARACTERS: %CharactersButton as Button,
		MenuUnlocks.Entry.ACHIEVEMENTS: %AchievementsButton as Button,
		MenuUnlocks.Entry.PUZZLES: %PuzzlesButton as Button,
	}


## 가운데 홈 버튼 = 장착한 캐릭터. 메인이면 크게(위로 밀어 시작), 다른 화면이면 작게(눌러서 메인으로).
func _show_home_button(open: bool) -> void:
	var gesture: BlockGesture = %BlockGesture as BlockGesture
	var label: Label = %HomeLabel as Label
	var on_main: bool = current == MenuUnlocks.Entry.START
	gesture.tap_enabled = open and not on_main
	gesture.swipe_enabled = open and on_main
	block().show_character(equipped())
	if on_main:
		return
	gesture.modulate.a = 1.0 if open else locked_alpha
	label.modulate.a = gesture.modulate.a
	gesture.position = HOME_SMALL.position
	gesture.size = HOME_SMALL.size
	label.theme_type_variation = &"DockLabel"
	label.position = HOME_SMALL_LABEL.position
	label.size = HOME_SMALL_LABEL.size


func _has_claimable_achievement() -> bool:
	if achievements == null:
		return false
	var tracker: AchievementTracker = AchievementTracker.new(achievements, AchievementStore.new(_save_path), ProgressStore.new(_save_path))
	tracker.check_common(BestScoreStore.new(_save_path).best)  # 뽑기·상점으로 모은 캐릭터 등 판 밖의 변화
	return tracker.has_claimable()


## 안내 중에 밝힐 곳: 지금 누를 버튼과 그 이름 (화면 좌표). 안내가 없으면 빈 목록.
func guide_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var target: Control = (%Glow as GlowRing).target
	if target == null:
		return rects
	var label: Control = (%HomeLabel if target == block() else target.get_node_or_null("../Label")) as Control
	rects.append(target.get_global_rect())
	if label != null:
		rects.append(label.get_global_rect())
	return rects


## 지금 누를 버튼 (이 화면 버튼은 빼고). 시작은 가운데 홈 버튼(메인이 아니면 눌러서 메인으로), 레벨은 위 줄.
func _glow(entry: int) -> void:
	var glow: GlowRing = %Glow as GlowRing
	if entry == MenuUnlocks.Entry.START:
		glow.follow(block())
	elif entry == current:
		glow.follow(null)
	elif entry == MenuUnlocks.Entry.LEVEL:
		glow.follow(top_bar.level_button() if top_bar != null else null)
	elif _buttons().has(entry as MenuUnlocks.Entry):
		glow.follow(_buttons()[entry as MenuUnlocks.Entry].get_node("Icon") as Control)
	else:
		glow.follow(null)


## 지금 화면 버튼이 솟아오른다 (처음 한 번, 효과 줄이기면 바로).
func _pop_current() -> void:
	var button: Button = _buttons().get(current, null)
	if button == null or _popped:
		return
	_popped = true
	var tile: Control = button.get_node("Tile") as Control
	var icon: Control = button.get_node("Icon") as Control
	var cutout: Control = %Cutout as Control
	tile.visible = true
	tile.pivot_offset = Vector2(tile.size.x / 2.0, tile.size.y)
	icon.pivot_offset = icon.size / 2.0
	_icon_rest = icon.position.y
	_dot_rest = (%AchievementsDot as Control).position.y
	cutout.size = Vector2.ONE * TAB_CUTOUT
	cutout.position = button.position + Vector2((button.size.x - cutout.size.x) / 2.0, 0.0)
	cutout.pivot_offset = Vector2(cutout.size.x / 2.0, cutout.size.y)
	if not is_inside_tree() or OptionsStore.new(_save_path).reduce_motion:
		_set_pop(1.0, tile, icon, cutout)
		return
	_set_pop(0.0, tile, icon, cutout)
	create_tween().tween_method(_set_pop.bind(tile, icon, cutout), 0.0, 1.0, pop_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_pop(amount: float, tile: Control, icon: Control, cutout: Control) -> void:
	tile.modulate.a = amount
	tile.scale = Vector2.ONE * lerpf(pop_from_scale, 1.0, amount)
	cutout.scale = tile.scale
	if current == MenuUnlocks.Entry.ACHIEVEMENTS:
		(%AchievementsDot as Control).position.y = _dot_rest - dot_rise * amount
	icon.position.y = _icon_rest - pop_rise * amount
	icon.scale = Vector2.ONE * lerpf(1.0, active_icon_scale, amount)


## 버튼: 이 화면이면 메인으로, 아니면 그 화면으로.
func _open(entry: MenuUnlocks.Entry, navigator: SceneNavigator) -> void:
	if entry == current:
		(%MenuNavigator as SceneNavigator).go()
	else:
		navigator.go()


func _on_shop_button_pressed() -> void:
	_open(MenuUnlocks.Entry.SHOP, %ShopNavigator as SceneNavigator)


func _on_characters_button_pressed() -> void:
	_open(MenuUnlocks.Entry.CHARACTERS, %CharacterNavigator as SceneNavigator)


func _on_achievements_button_pressed() -> void:
	_open(MenuUnlocks.Entry.ACHIEVEMENTS, %AchievementsNavigator as SceneNavigator)


func _on_puzzles_button_pressed() -> void:
	_open(MenuUnlocks.Entry.PUZZLES, %PuzzlesNavigator as SceneNavigator)


## 메인에서 홈 버튼을 덜 밀고 놓았다 (게임이 시작되지 않는다).
func _on_block_fell_back(lifted: bool) -> void:
	Records.event("홈 버튼 덜 밂" if lifted else "홈 버튼 누르기만")


## 홈: 메인으로.
func _on_block_tapped() -> void:
	(%MenuNavigator as SceneNavigator).go()


## 메인에서 위로 밀었다: 메인이 게임을 시작한다.
func _on_block_swiped_up() -> void:
	start_swiped.emit()

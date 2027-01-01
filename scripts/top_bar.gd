class_name TopBar
extends Control
## 메뉴 화면 공통 위 줄 (기획서 8.1장, E38·E61): 레벨 버튼(Lv · 경험치 바 · 받을 보상 표시), 지갑(코인 · 다이아), 설정 톱니바퀴.
## 판넬은 화면 맨 위(상태 표시줄 · 노치 뒤)까지 이어지고 내용은 안전 영역 안에 놓인다.
## 레벨 버튼을 누르면 레벨 화면, 톱니바퀴를 누르면 설정 화면으로 가고, 둘 다 닫으면 지금 화면으로 돌아온다.
## 지갑을 누르면 상점의 충전 탭으로 간다 (E66). 상점 안에서는 charge_requested로 탭만 바꾼다.
## 주인 화면이 _ready에서 setup을 부르고, 재화가 바뀌면 refresh를 부른다.

signal charge_requested

const SHOP_SCENE: String = "res://scenes/shop.tscn"

@export var progression: ProgressionConfig
## 내용 높이, 노치가 있을 때의 위 여백, 화면 맨 위에서 내용까지 가장 좁은 거리 (판넬 테두리에 닿지 않게).
@export var content_height: float = 153.0
@export var top_padding: float = 14.0
@export var min_top_distance: float = 40.0

var _save_path: String = ""


func _ready() -> void:
	set_notify_transform(true)
	_fit_to_notch()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_fit_to_notch()


func setup(save_path: String = "") -> void:
	_save_path = save_path
	refresh()


## 저장 파일의 지금 값으로 다시 보인다.
func refresh() -> void:
	progression = ProgressionConfig.ensure_valid(progression)
	var progress: ProgressStore = ProgressStore.new(_save_path)
	(%LevelLabel as Label).text = "Lv %d" % progress.level
	(%ExpFill as Control).anchor_right = clampf(float(progress.experience) / maxi(progression.exp_to_next(progress.level), 1), 0.0, 1.0)
	(%WalletLabel as WalletView).show_amounts(progress.coins, progress.diamonds)
	var open: bool = TutorialFlow.current(_save_path).allows(MenuUnlocks.Entry.LEVEL)
	level_button().disabled = not open
	(%ClaimMark as Control).visible = open and not progress.claimable_levels().is_empty()


## 보상을 받았다: 값을 다시 읽고, 늘어난 코인이 from(누른 자리)에서 지갑으로 날아간다 (효과 줄이기면 바로).
func collect_from(from: Rect2) -> void:
	var wallet: WalletView = %WalletLabel as WalletView
	var before: int = wallet.coins()
	refresh()
	if not OptionsStore.new(_save_path).reduce_motion:
		wallet.collect(before, from)


func level_button() -> Button:
	return %LevelButton as Button


## 첫 안내 중에도 늘 눌리는 설정 버튼.
func options_button() -> Button:
	return %OptionsButton as Button


## 판넬을 화면 맨 위까지 올리고, 노치가 없으면 내용을 테두리 아래로 조금 내린다.
func _fit_to_notch() -> void:
	if not is_inside_tree():
		return
	var above: float = maxf(global_position.y, 0.0)
	(%Plate as Control).offset_top = -above
	var padding: float = maxf(top_padding, min_top_distance - above)
	(%Column as Control).offset_top = padding
	custom_minimum_size.y = padding + content_height


## 이 줄이 놓인 화면의 씬 경로 (레벨 · 설정 화면이 닫을 때 돌아올 곳).
func _host_scene() -> String:
	return owner.scene_file_path if owner != null else ""


func _on_wallet_pressed() -> void:
	Records.event("지갑 누름")
	if _host_scene() == SHOP_SCENE:
		charge_requested.emit()
	elif TutorialFlow.current(_save_path).allows(MenuUnlocks.Entry.SHOP):
		ShopRequest.open_charge()
		(%ShopNavigator as SceneNavigator).go()


func _on_level_button_pressed() -> void:
	if owner is LevelRewardsScreen:  # 이미 레벨 화면
		return
	LevelRewardsScreen.return_scene = _host_scene()
	(%LevelNavigator as SceneNavigator).go()


func _on_options_button_pressed() -> void:
	OptionsMenu.return_scene = _host_scene()
	ScreenSnap.take(get_viewport())  # 설정에서 의견을 보내면 이 화면이 함께 간다
	(%OptionsNavigator as SceneNavigator).go()

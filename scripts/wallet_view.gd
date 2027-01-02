class_name WalletView
extends HBoxContainer
## 지갑 표시 (메뉴 화면 위 줄): 코인과 다이아 칸. UiAssets에 아이콘 이미지가 있으면 "●" "◆" 대신 아이콘.
## 주인이 show_amounts를 _ready보다 먼저 불러도 되게 자식은 그때그때 찾는다.

## 지갑을 눌렀다 (chargeable일 때, 위 줄이 충전 화면으로 보낸다).
signal pressed

@export var assets: UiAssets
## 누를 수 있다 (위 줄: 상점의 충전 탭으로).
@export var chargeable: bool = false
@export var font_size: int = 39
## 그림 한 변(px).
@export var icon_size: int = 54

## 지금 보이는 글자 (아이콘이 없으면 "● 340  ◆ 25", 있으면 "340  25").
var text: String:
	get:
		return "%s  %s" % [(%CoinAmount as Label).text, (%DiamondAmount as Label).text]

var _styled: bool = false
var _coins: int = 0
var _count_tween: Tween


func _ready() -> void:
	_apply_style()
	mouse_filter = Control.MOUSE_FILTER_STOP if chargeable else Control.MOUSE_FILTER_IGNORE


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if chargeable and click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed \
			and Rect2(Vector2.ZERO, size).has_point(click.position):
		pressed.emit()


func show_amounts(coins: int, diamonds: int) -> void:
	_apply_style()
	if _count_tween != null:
		_count_tween.kill()
	_coins = coins
	_show_coins(coins)
	(%DiamondAmount as Label).text = ("%s" if (%DiamondIcon as Control).visible else "◆ %s") % NumberText.with_commas(diamonds)


func _show_coins(coins: int) -> void:
	(%CoinAmount as Label).text = ("%s" if (%CoinIcon as Control).visible else "● %s") % NumberText.with_commas(coins)


## 코인이 from(화면 자리)에서 날아와 지갑 숫자가 before부터 지금 값까지 차오른다.
func collect(before: int, from: Rect2) -> void:
	if before >= _coins or assets == null or assets.coin_icon == null or not is_inside_tree():
		return
	var after: int = _coins
	_show_coins(before)
	var icon: Control = %CoinIcon as Control
	var flight: CoinFlight = CoinFlight.launch(self, assets.coin_icon, from.get_center(), icon.get_global_rect().get_center(), after - before)
	flight.landed.connect(_count_up.bind(before, after))


func _count_up(before: int, after: int) -> void:
	if after != _coins:  # 그 사이 값이 또 바뀌었다
		return
	_count_tween = create_tween()
	_count_tween.tween_method(func(value: float) -> void: _show_coins(roundi(value)), float(before), float(after), CoinFlight.MOTION.coin_count_time)
	var icon: Control = %CoinIcon as Control
	icon.offset_transform_enabled = true
	icon.offset_transform_pivot_ratio = Vector2.ONE / 2.0
	KeyframeAnim.run(icon, CoinFlight.MOTION.coin_count_time, func(t: float) -> void: icon.offset_transform_scale = Vector2.ONE * (1.0 + 0.3 * sin(t * PI * 3.0) * (1.0 - t)), KeyframeAnim.LINEAR)


## 지금 코인 (차오르는 중에도 마지막 값).
func coins() -> int:
	return _coins


## 글자 크기와 아이콘 이미지를 한 번 맞춘다.
func _apply_style() -> void:
	if _styled:
		return
	_styled = true
	for label: Label in [%CoinAmount as Label, %DiamondAmount as Label]:
		label.add_theme_font_size_override("font_size", font_size)
	_set_icon(%CoinIcon as TextureRect, assets.coin_icon if assets != null else null)
	_set_icon(%DiamondIcon as TextureRect, assets.diamond_icon if assets != null else null)


func _set_icon(icon: TextureRect, texture: Texture2D) -> void:
	icon.texture = texture
	icon.visible = texture != null
	icon.custom_minimum_size = Vector2.ONE * icon_size

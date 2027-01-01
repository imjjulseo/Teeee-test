class_name CurrencyCard
extends PanelContainer
## 충전 탭의 묶음 카드 하나: 묶음 그림 · 수 · 값 버튼.

## 묶음을 골랐다. 버튼이 잠겨 있어도("준비 중") 누르면 보낸다: 살 수 있는지는 받는 쪽이 정한다.
signal chosen(pack: CurrencyPack)

@export var assets: UiAssets

var pack: CurrencyPack


## for_coins: 코인 묶음 (다이아로 산다). enabled = 지금 살 수 있다.
func show_pack(p_pack: CurrencyPack, for_coins: bool, enabled: bool, closed_text: String = "") -> void:
	pack = p_pack
	var currency: Texture2D = assets.coin_icon if for_coins else assets.diamond_icon
	(%PackIcon as TextureRect).texture = pack.icon if pack.icon != null else currency
	(%PackAmount as Label).text = NumberText.with_commas(pack.amount)
	var button: Button = price_button()
	button.text = closed_text if not closed_text.is_empty() else CurrencyCard.price_text(pack, for_coins)
	button.disabled = not enabled


func price_button() -> Button:
	return %PriceButton as Button


## "◆ 40" 또는 "1,500원"
static func price_text(p_pack: CurrencyPack, for_coins: bool) -> String:
	var price: String = NumberText.with_commas(p_pack.price)
	return "◆ %s" % price if for_coins else "%s원" % price


func _on_price_button_pressed() -> void:
	chosen.emit(pack)


## 잠긴 버튼은 pressed를 보내지 않아 직접 본다.
func _on_price_button_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if price_button().disabled and click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed \
			and Rect2(Vector2.ZERO, price_button().size).has_point(click.position):
		chosen.emit(pack)

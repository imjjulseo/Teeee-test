class_name ChargePage
extends PanelContainer
## 상점의 충전 탭 (기획서 8.5장, E66): 다이아 묶음(현금)과 코인 묶음(다이아). 고른 묶음만 알리고 사는 일은 ShopScreen이 한다.
## 카드 수는 StoreConfig의 묶음 수로 정해지므로 코드에서 인스턴스화한다.

signal diamonds_chosen(pack: CurrencyPack)
signal coins_chosen(pack: CurrencyPack)

@export var card_scene: PackedScene

var _diamond_cards: Array[CurrencyCard] = []
var _coin_cards: Array[CurrencyCard] = []


func setup(store: StoreConfig) -> void:
	_diamond_cards = _fill(%DiamondGrid as GridContainer, store.diamond_packs, diamonds_chosen)
	_coin_cards = _fill(%CoinGrid as GridContainer, store.coin_packs, coins_chosen)


## 지갑과 결제 상태에 맞춰 살 수 있는 것만 켠다.
func refresh(shop: CurrencyShop, payments: PaymentProvider) -> void:
	for card: CurrencyCard in _diamond_cards:
		card.show_pack(card.pack, false, payments.is_available(), "" if payments.is_available() else "준비 중")
	for card: CurrencyCard in _coin_cards:
		card.show_pack(card.pack, true, shop.can_buy_coins(card.pack))


## 카드 (테스트/디버그용).
func cards(for_coins: bool) -> Array[CurrencyCard]:
	return _coin_cards if for_coins else _diamond_cards


func _fill(grid: GridContainer, packs: Array[CurrencyPack], picked: Signal) -> Array[CurrencyCard]:
	var made: Array[CurrencyCard] = []
	for pack: CurrencyPack in packs:
		var card: CurrencyCard = card_scene.instantiate() as CurrencyCard
		card.pack = pack
		card.chosen.connect(picked.emit)
		grid.add_child(card)
		made.append(card)
	return made

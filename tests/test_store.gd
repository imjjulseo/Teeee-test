extends "res://tests/framework/test_case.gd"
## 충전과 부활 (기획서 8.4 · 8.5장, E66): 다이아 묶음, 다이아로 코인 사기, 테스트 결제, 광고 / 다이아 부활, 충전 탭.

const SceneWiring = preload("res://tests/framework/scene_wiring.gd")
const TEST_SAVE: String = "user://test_store_save.cfg"


func _clean() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func before_each() -> void:
	_clean()


func after_each() -> void:
	_clean()


func _store() -> StoreConfig:
	return (load("res://resources/progression.tres") as ProgressionConfig).store


func _progress(diamonds: int) -> ProgressStore:
	var progress: ProgressStore = ProgressStore.new(TEST_SAVE)
	progress.add_currency(0, diamonds)
	return progress


# --- 묶음 ---------------------------------------------------------------------

func test_shipped_packs() -> void:
	var store: StoreConfig = _store()
	assert_true(store.validate().is_empty(), "%s" % [store.validate()])
	assert_true(store.diamond_packs.size() >= 1 and store.coin_packs.size() >= 1)
	for packs: Array[CurrencyPack] in [store.diamond_packs, store.coin_packs] as Array[Array]:
		for i: int in range(1, packs.size()):
			assert_true(packs[i].amount > packs[i - 1].amount, "bigger packs later")
			assert_true(float(packs[i].price) / packs[i].amount <= float(packs[i - 1].price) / packs[i - 1].amount, "bigger packs are not worse")


## 코인은 싼 대신 랜덤, 캐릭터는 비싼 대신 확실하게: 1회 뽑기에 드는 다이아가 가장 싼 캐릭터보다 싸다.
func test_a_pull_costs_less_than_any_character() -> void:
	var gacha: GachaConfig = load("res://resources/gacha.tres") as GachaConfig
	var pull: float = _store().pull_cost_in_diamonds(gacha.pull_price())
	assert_true(pull > 0.0 and pull < gacha.shop_price(CharacterData.Grade.RARE), "%.1f diamonds per pull" % pull)


func test_design_doc_lists_the_packs() -> void:
	var doc: String = FileAccess.get_file_as_string("res://docs/game_design.md")
	var coins: PackedStringArray = PackedStringArray()
	for pack: CurrencyPack in _store().coin_packs:
		coins.append("%s ◆%d" % [NumberText.with_commas(pack.amount), pack.price])
	var diamonds: PackedStringArray = PackedStringArray()
	for pack: CurrencyPack in _store().diamond_packs:
		diamonds.append("%s %s원" % [NumberText.with_commas(pack.amount), NumberText.with_commas(pack.price)])
	assert_true(doc.contains("**코인** %s, **다이아** %s." % [" · ".join(coins), " · ".join(diamonds)]))


func test_buy_coins_with_diamonds() -> void:
	var pack: CurrencyPack = _store().coin_packs[0]
	var shop: CurrencyShop = CurrencyShop.new(_progress(pack.price + 5))
	assert_true(shop.can_buy_coins(pack) and shop.buy_coins(pack))
	var saved: ProgressStore = ProgressStore.new(TEST_SAVE)
	assert_eq([saved.coins, saved.diamonds], [pack.amount, 5], "paid and saved")
	assert_false(shop.can_buy_coins(pack) or shop.buy_coins(pack), "not enough diamonds")
	saved = ProgressStore.new(TEST_SAVE)
	assert_eq([saved.coins, saved.diamonds], [pack.amount, 5], "nothing changed")


## 큰 묶음일수록 다른 그림 (뭉치 · 보자기 · 카트 · 트럭).
func test_every_pack_has_its_own_picture() -> void:
	var seen: Array[Texture2D] = []
	for pack: CurrencyPack in _store().diamond_packs + _store().coin_packs:
		assert_true(pack.icon != null and not seen.has(pack.icon), String(pack.id))
		seen.append(pack.icon)


# --- 결제 ---------------------------------------------------------------------

func test_payment_provider_follows_test_payment() -> void:
	var store: StoreConfig = _store().duplicate() as StoreConfig
	var results: Array[bool] = []
	var done: Callable = func(success: bool) -> void: results.append(success)
	store.test_payment = true
	var payments: PaymentProvider = PaymentProvider.create(store)
	assert_true(payments.is_available())
	assert_true(payments.question(store.diamond_packs[0]).contains("테스트"), "says it is a test")
	payments.purchase(store.diamond_packs[0], done)
	store.test_payment = false
	payments = PaymentProvider.create(store)
	assert_false(payments.is_available(), "no payment until the store kit is connected")
	payments.purchase(store.diamond_packs[0], done)
	assert_eq(results, [true, false] as Array[bool])


# --- 부활 ---------------------------------------------------------------------

func test_revive_by_ad_costs_nothing_and_counts_once() -> void:
	var policy: PaidRevivePolicy = PaidRevivePolicy.new(_progress(0), 20, true)
	assert_true(policy.can_offer(null), "no diamonds but an ad")
	assert_false(policy.can_pay())
	policy.by_ad = true
	policy.consume(null)
	assert_false(policy.can_offer(null), "once per game, by either way")
	policy.reset()
	assert_true(policy.can_offer(null), "a new game")


func test_revive_by_diamonds_and_without_ads() -> void:
	var progress: ProgressStore = _progress(25)
	var policy: PaidRevivePolicy = PaidRevivePolicy.new(progress, 20, true)
	policy.consume(null)
	assert_eq(progress.diamonds, 5, "paid")
	assert_false(policy.can_offer(null))
	policy = PaidRevivePolicy.new(progress, 20, false)
	assert_false(policy.can_offer(null), "neither ads nor enough diamonds")


func test_revive_panel_shows_what_is_possible() -> void:
	var channel: FlowChannel = FlowChannel.new()
	var panel: RevivePanel = (load("res://scenes/revive_panel.tscn") as PackedScene).instantiate() as RevivePanel
	panel.notification(Node.NOTIFICATION_READY)
	SceneWiring.connect_like("res://scenes/main.tscn", {"GameController/FlowChannel": channel, "RevivePanel": panel})
	var ad: Button = panel.get_node("%AdReviveButton") as Button
	var pay: Button = panel.get_node("%ReviveButton") as Button
	var end: Button = panel.get_node("%EndButton") as Button
	channel.revive_offered.emit(100, 20, 5, 10.0, true)
	assert_true(ad.visible and ad.disabled and end.disabled, "nothing can be pressed at first")
	channel.revive_ready.emit()
	assert_true(pay.disabled and not ad.disabled and not end.disabled, "an ad but not enough diamonds")
	channel.revive_offered.emit(100, 20, 50, 10.0, false)
	assert_true(pay.disabled, "a new offer waits again")
	channel.revive_ready.emit()
	assert_true(not ad.visible and not pay.disabled, "diamonds only")
	panel.free()
	channel.free()


func test_rewarded_ad_pays_only_when_watched_to_the_end() -> void:
	var ad: RewardedAd = (load("res://scenes/rewarded_ad.tscn") as PackedScene).instantiate() as RewardedAd
	ad.notification(Node.NOTIFICATION_READY)
	var results: Array[bool] = []
	ad.finished.connect(func(rewarded: bool) -> void: results.append(rewarded))
	var reward: Button = ad.get_node("%RewardButton") as Button
	ad.play(3.0)
	assert_true(ad.is_showing() and reward.disabled, "not yet")
	(ad.get_node("%CloseButton") as Button).pressed.emit()
	assert_eq(results, [false] as Array[bool], "closed early")
	ad.play(0.0)
	assert_false(reward.disabled)
	reward.pressed.emit()
	assert_eq(results, [false, true] as Array[bool])
	assert_false(ad.is_showing())
	ad.free()


# --- 화면 ---------------------------------------------------------------------

func test_charge_page_cards() -> void:
	var store: StoreConfig = _store()
	var page: ChargePage = (load("res://scenes/charge_page.tscn") as PackedScene).instantiate() as ChargePage
	page.setup(store)
	assert_eq([page.cards(true).size(), page.cards(false).size()], [store.coin_packs.size(), store.diamond_packs.size()])
	var picked: Array[CurrencyPack] = []
	page.coins_chosen.connect(func(pack: CurrencyPack) -> void: picked.append(pack))
	page.cards(true)[1].chosen.emit(page.cards(true)[1].pack)
	assert_eq(picked, [store.coin_packs[1]] as Array[CurrencyPack])
	page.free()


func test_charge_request_is_taken_once() -> void:
	assert_false(ShopRequest.take_charge())
	ShopRequest.open_charge()
	assert_true(ShopRequest.is_pending() and ShopRequest.take_charge())
	assert_false(ShopRequest.is_pending() or ShopRequest.take_charge())

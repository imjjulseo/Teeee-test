class_name ShopScreen
extends Control
## 상점 화면 (기획서 8.1 · 8.5장, E38 · E66). 위 줄 · 아래 줄 + 탭 세 개 (열면 뽑기부터, 위 줄 지갑으로 들어오면 충전):
## - 뽑기: 머신 단계, 상자(누르거나 "뽑기"), 등급 확률. 광고 보상은 자리가 정해질 때까지 숨긴다 (%AdButton).
## - 선택: 등급 구역(ShopGradeSection, 씬에 등급마다): 머리줄, 선택권 수·[사용]·[합성], 그 등급 캐릭터 카드 (E37·E38).
##   카드 아래에 가격(◆ 80) · 선택([사용]이 켜졌을 때) · 보유. 누르면 캐릭터 설명창(CharacterSheet.open_for_shop)이 열리고 장착 자리에 구매 자리.
##   합성·구매·선택권 사용은 ConfirmDialog로 묻고, 캐릭터를 얻으면 뽑기와 같은 획득 카드(GachaReveal)를 보인다 (E62).
## - 충전: 다이아 묶음(현금, PaymentProvider)과 코인 묶음(다이아, CurrencyShop) — ChargePage (E66).
## 규칙은 CharacterShop(뽑기·합성·광고)과 CharacterCollection(선택권·다이아 해금)이 정하고, 이 화면은 보여 주기만 한다.
## 캐릭터 카드 수는 로스터로 정해지므로 코드에서 인스턴스화한다.

signal trial_started

enum Tab { GACHA, SHOP, CHARGE }

## 테스트 기록에 적는 탭 이름.
const TAB_NAMES: Dictionary[int, String] = {Tab.GACHA: "뽑기", Tab.SHOP: "선택", Tab.CHARGE: "충전"}

const SHORT_OF_DIAMONDS: String = "다이아가 부족해요"

@export var roster: CharacterRoster
@export var progression: ProgressionConfig
@export var theme_data: BoardTheme
## 설명창의 "튜토리얼 · 체험" (튜토리얼이 있는 캐릭터만).
@export var lessons: CharacterTutorialBook
## 튜토리얼 흐름 (첫 뽑기 고정·1회분 코인)과 그 안내.
@export var tutorial: TutorialScript
@export var spotlight: SpotlightOverlay
## 저장 파일. 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
@export var save_path: String = ""

var shop: CharacterShop
var currency: CurrencyShop
var payments: PaymentProvider
var collection: CharacterCollection
var tab: Tab = Tab.GACHA
## 상자가 열리는 중 (결과 카드를 닫을 때까지 다시 뽑지 않는다).
var busy: bool = false
var _reduce_motion: bool = false
var _sections: Array[ShopGradeSection] = []
var _ticket_use: TicketSelection = TicketSelection.new()
## 확인창에서 "확인"을 누르면 할 일.
var _pending_confirm: Callable
var _last: CharacterShop.PullResult
## 설명창으로 본 캐릭터 (테스트 기록).
var _looks: CharacterLooks = CharacterLooks.new()
var _tutorial_store: TutorialStore
var _flow: TutorialFlow
## 방금 뽑은 것이 튜토리얼 흐름의 첫 뽑기였다 (결과를 닫으면 안내).
var _first_pull: bool = false
## 첫 뽑기 코인 선물 창이 떠 있는지.
var _gift_open: bool = false

@onready var _top_bar: TopBar = %TopBar
@onready var _nav: BottomNav = %BottomNav
@onready var _page: Control = %Page
@onready var _gacha_tab: Button = %GachaTab
@onready var _shop_tab: Button = %ShopTab
@onready var _charge_tab: Button = %ChargeTab
@onready var _gacha_page: Control = %GachaPage
@onready var _shop_page: Control = %ShopPage
@onready var _charge_page: ChargePage = %ChargePage
@onready var _opening: BoxOpening = %BoxOpening
@onready var _tap_label: Label = %TapLabel
@onready var _pull_button: Button = %PullButton
@onready var _title: Label = %Title
@onready var _tier_label: Label = %TierLabel
@onready var _ad_button: Button = %AdButton
@onready var _sections_box: VBoxContainer = %Sections
@onready var _reveal: GachaReveal = %Reveal
@onready var _sheet: CharacterSheet = %CharacterSheet
@onready var _confirm: ConfirmDialog = %ConfirmDialog
@onready var _gate: FlowGate = %Gate


func _ready() -> void:
	progression = ProgressionConfig.ensure_valid(progression)
	collection = CharacterCollection.new(roster, ProgressStore.new(save_path), CharacterStore.new(save_path), progression.gacha)
	shop = CharacterShop.new(collection)
	currency = CurrencyShop.new(collection.progress)
	payments = PaymentProvider.create(progression.store)
	_reduce_motion = OptionsStore.new(save_path).reduce_motion
	_tutorial_store = TutorialStore.new(save_path)
	_flow = TutorialFlow.new(_tutorial_store, AchievementStore.new(save_path).stat("games"))
	_top_bar.setup(save_path)
	_nav.setup(save_path)
	_build_shop_list()
	_charge_page.setup(progression.store)
	set_tab(_first_tab())
	if _has_first_pull_gift():
		_show_gift.call_deferred()
	elif _flow.is_first_pull():
		_show_pull_guide.call_deferred()
	else:
		_hold_nav.call_deferred()


## 체험을 마치고 돌아왔으면 선택, 위 줄 지갑으로 들어왔으면 충전, 아니면 뽑기.
func _first_tab() -> Tab:
	var charge: bool = ShopRequest.take_charge()
	if TrialRequest.take_back_to_shop():
		return Tab.SHOP
	return Tab.CHARGE if charge else Tab.GACHA


## 튜토리얼 흐름의 첫 뽑기 전 처음 들어오면 1회분 코인을 준다 (한 번만).
func _has_first_pull_gift() -> bool:
	return tutorial != null and tutorial.gift_first_pull and _flow.is_first_pull() and not _tutorial_store.has_seen(TutorialStore.SEEN_GACHA_GIFT)


## 선물 창 → "확인"을 누르면 코인이 지갑으로 날아간 뒤 뽑기 안내로 이어진다 (E75, 예전에는 말없이 늘어나 있었다).
func _show_gift() -> void:
	if spotlight == null or not is_inside_tree():
		_take_first_pull_gift()
		return
	_gift_open = true
	spotlight.open_card(tutorial.gift_head, tutorial.gift_text % NumberText.with_commas(shop.pull_price()), [] as Array[Rect2])


func _take_first_pull_gift() -> void:
	_gift_open = false
	_tutorial_store.mark_seen(TutorialStore.SEEN_GACHA_GIFT)
	collection.progress.add_currency(shop.pull_price(), 0, WalletLedger.GIFT)


func _show_pull_guide() -> void:
	if spotlight == null or not is_inside_tree():
		return
	await get_tree().process_frame  # 버튼 자리가 정해진 뒤
	if not is_inside_tree():
		return
	spotlight.open(SpotlightOverlay.Mode.ACT, "첫 뽑기", "코인으로 상자를 열면 캐릭터가 나와요", [] as Array[Rect2], "", false)
	_gate.hold(_pull_button, [%DeliveryBox as Control] as Array[Control], [_top_bar.options_button(), %DeliveryBox as Control] as Array[Control])


## 첫 안내 중이면 다음에 갈 아래 줄 버튼만 눌린다 (E75).
func _hold_nav() -> void:
	_gate.hold(_nav.guide_target(), _nav.guide_labels(), [_top_bar.options_button()] as Array[Control], FlowGate.Gesture.TAP, _nav.guide_inset())


## 첫 뽑기 안내가 떠 있는지 (테스트/디버그용).
func is_guiding() -> bool:
	return spotlight != null and spotlight.is_open()


func _on_spotlight_tapped() -> void:
	spotlight.close()
	if _gift_open:
		_take_first_pull_gift()
		_top_bar.collect_from((%DeliveryBox as Control).get_global_rect())
		_show_pull_guide()
		return
	_hold_nav()


func set_tab(p_tab: Tab) -> void:
	tab = p_tab
	_title.text = {Tab.GACHA: "캐릭터 뽑기", Tab.SHOP: "캐릭터 선택권", Tab.CHARGE: "코인과 다이아"}[tab]
	_gacha_page.visible = tab == Tab.GACHA
	_shop_page.visible = tab == Tab.SHOP
	_charge_page.visible = tab == Tab.CHARGE
	_gacha_tab.set_pressed_no_signal(tab == Tab.GACHA)
	_shop_tab.set_pressed_no_signal(tab == Tab.SHOP)
	_charge_tab.set_pressed_no_signal(tab == Tab.CHARGE)
	Records.enter("상점 탭", TAB_NAMES[tab])
	_refresh()


## 마지막 뽑기 결과 (테스트/디버그용).
func last_result() -> CharacterShop.PullResult:
	return _last


func ticket_rows() -> Array[TicketRow]:
	var rows: Array[TicketRow] = []
	for section: ShopGradeSection in _sections:
		rows.append(section.ticket_row())
	return rows


func shop_card_for(id: StringName) -> ShopCard:
	for section: ShopGradeSection in _sections:
		for card: ShopCard in section.cards():
			if card.character.id == id:
				return card
	return null


# --- 만들기 --------------------------------------------------------------------

func _build_shop_list() -> void:
	for node: Node in _sections_box.get_children():
		var section: ShopGradeSection = node as ShopGradeSection
		section.setup(theme_data.grade_color(section.grade), progression.gacha.next_grade(section.grade), collection.gacha_pool(section.grade))
		_sections.append(section)


# --- 보이기 --------------------------------------------------------------------

func _refresh() -> void:
	var progress: ProgressStore = collection.progress
	_top_bar.refresh()
	for other: Button in [_shop_tab, _charge_tab]:  # 첫 뽑기 안내 중에는 뽑기만 (E62)
		other.mouse_filter = Control.MOUSE_FILTER_IGNORE if _flow.is_first_pull() else Control.MOUSE_FILTER_STOP
	_refresh_gacha(progress)
	_refresh_shop(progress)
	_charge_page.refresh(payments)


func _refresh_gacha(progress: ProgressStore) -> void:
	var gacha: GachaConfig = progression.gacha
	var tier: GachaTier = gacha.tier_for(progress.level)
	var price: int = shop.pull_price()
	_pull_button.text = "1회 뽑기  %d 코인" % price
	_pull_button.disabled = busy
	_tap_label.text = "상자를 누른 뒤 커터를 위로 밀어 보세요"
	_show_rates(tier)
	_tier_label.text = ShopScreen.tier_text(gacha, progress.level)
	var left: int = shop.ads_left(CharacterShop.today())
	_ad_button.text = "광고 보고 ◆ %d (오늘 %d/%d)" % [gacha.ad_diamonds, gacha.ad_daily_max - left, gacha.ad_daily_max]
	_ad_button.disabled = left <= 0


func _refresh_shop(progress: ProgressStore) -> void:
	var gacha: GachaConfig = progression.gacha
	for section: ShopGradeSection in _sections:
		var tickets: int = progress.ticket_count(section.grade)
		_ticket_use.sync(section.grade, tickets)
		section.show_shop(gacha.is_shop_open(section.grade, progress.level), gacha.shop_level(section.grade))
		section.ticket_row().show_count(tickets, shop.can_fuse(section.grade), _ticket_use.is_on(section.grade), gacha.fuse_count)
		for card: ShopCard in section.cards():
			card.show_action(collection.purchase_action(card.character, _ticket_use.is_on(section.grade)))


## 등급 확률 알약 4개 (씬의 순서 = GachaTier.ROLL_ORDER: 신화 → 희귀).
func _show_rates(tier: GachaTier) -> void:
	var pills: Array[Node] = %RateRow.get_children()
	for i: int in pills.size():
		var grade: int = GachaTier.ROLL_ORDER[i]
		(pills[i] as GradePill).show_grade(grade, ShopScreen.rate_text(tier, grade))


## "신화 0.1%"
static func rate_text(tier: GachaTier, grade: int) -> String:
	return "%s %s%%" % [CharacterData.GRADE_NAMES[grade], Ability.format_number(tier.rate_of(grade) if tier != null else 0.0)]


## "뽑기 머신 1단계"
static func tier_text(gacha: GachaConfig, level: int) -> String:
	return "뽑기 머신 %d단계" % gacha.tier_number(level)


# --- 입력 ----------------------------------------------------------------------

## 상자나 "뽑기" 버튼 (shop.tscn에서 연결): 상자를 여는 화면을 띄운다. 코인은 커터를 끝까지 밀었을 때 쓴다 (E71).
func _on_pull_requested() -> void:
	if busy or _opening.visible:
		return
	if not shop.can_pull():
		_notice("코인이 부족해요", "뽑기")
		return
	if spotlight != null:
		spotlight.close()
	_gate.release()
	_opening.begin(shop.pull_price(), not _flow.is_first_pull())  # 첫 뽑기는 그만둘 수 없다 (E75)


## 커터를 끝까지 밀었다: 코인을 쓰고 결과를 정한 뒤 상자를 연다.
func _on_box_cut() -> void:
	_first_pull = tutorial != null and _flow.is_first_pull()
	_last = shop.pull(tutorial.first_pull if _first_pull else ([] as Array[StringName]))
	if _last == null:
		_opening.close()
		_refresh()
		return
	if _first_pull:  # 첫 캐릭터: 바로 장착하고 흐름을 넘긴다
		collection.equip(_last.character)
		_tutorial_store.got_first_character(_last.character.id)
		_flow = TutorialFlow.new(_tutorial_store, _flow.games_played)
	busy = true
	_refresh()
	_opening.play(_last.character, _reduce_motion)


## 열지 않고 돌아왔다: 첫 뽑기 안내 중이었으면 다시 안내한다.
func _on_box_cancelled() -> void:
	Records.event("상자 취소")
	if _flow.is_first_pull():
		_show_pull_guide()


## 다 열렸다: 상자가 걷히는 동안 튀어나온 캐릭터가 획득 카드의 제자리로 날아가 앉는다 (E75).
func _on_box_opened() -> void:
	var from: Rect2 = _opening.prize_rect()
	if _reduce_motion:
		_opening.close()
	else:
		_opening.fade_out()
	_show_reveal(_last, from)


## 획득 화면: 위 줄만 남기고 상점 내용 자리에 결과를 보인다 (뽑기 · 선택권 · 다이아 구매).
func _show_reveal(result: CharacterShop.PullResult, from: Rect2 = Rect2()) -> void:
	_page.visible = false
	_nav.visible = false
	_reveal.show_result(result, not _reduce_motion, from)


func _on_reveal_closed() -> void:
	busy = false
	_page.visible = true
	_nav.visible = true
	_refresh()
	_nav.refresh()
	if _first_pull and spotlight != null:
		_first_pull = false
		spotlight.open_card("%s 획득!" % _last.character.display_name,
			"바로 장착했어요.\n캐릭터 화면에서 능력을 확인해 보세요", [] as Array[Rect2])


func _on_gacha_tab_pressed() -> void:
	set_tab(Tab.GACHA)


func _on_shop_tab_pressed() -> void:
	set_tab(Tab.SHOP)


## 충전 탭 버튼과 위 줄 지갑. 상자가 열리는 중이거나 첫 뽑기 안내 중에는 옮기지 않는다.
func _on_charge_tab_pressed() -> void:
	if not busy and _page.visible and not _flow.is_first_pull():
		_sheet.close()
		set_tab(Tab.CHARGE)


func _on_coins_chosen(pack: CurrencyPack) -> void:
	Records.event("묶음 누름", "코인 %d" % pack.amount)
	if not currency.can_buy_coins(pack):
		_notice(SHORT_OF_DIAMONDS, "코인 %d" % pack.amount)
	else:
		_ask("다이아 %s개로\n코인 %s개를 살까요?" % [NumberText.with_commas(pack.price), NumberText.with_commas(pack.amount)], "구매", _buy_coins.bind(pack))


func _buy_coins(pack: CurrencyPack) -> void:
	if currency.buy_coins(pack):
		_refresh()


## 아직 팔지 않는 묶음("준비 중")을 눌러도 알려 온다: 어떤 묶음에 관심이 있는지만 적는다.
func _on_diamonds_chosen(pack: CurrencyPack) -> void:
	Records.event("묶음 누름", "다이아 %d" % pack.amount)
	if payments.is_available():
		_ask(payments.question(pack), "받기", _pay_for.bind(pack))


func _pay_for(pack: CurrencyPack) -> void:
	payments.purchase(pack, func(success: bool) -> void:
		if success:
			currency.grant_diamonds(pack)
			_refresh())


func _on_ad_button_pressed() -> void:
	if shop.claim_ad(CharacterShop.today()):
		_refresh()


func _on_use_toggled(grade: int) -> void:
	_ticket_use.toggle(grade, collection.progress.ticket_count(grade))
	_refresh()


## [합성]: 정말 할지 묻는다.
func _on_fuse_requested(grade: int) -> void:
	if not shop.can_fuse(grade):
		return
	_ask("%s 선택권 %d장을\n%s 선택권 1장으로 합성할까요?" % [CharacterData.GRADE_NAMES[grade], progression.gacha.fuse_count,
		CharacterData.GRADE_NAMES[progression.gacha.next_grade(grade)]], "합성", _fuse.bind(grade))


func _fuse(grade: int) -> void:
	if shop.fuse(grade):
		_refresh()


## 캐릭터 줄을 눌렀다: 설명창.
func _on_character_chosen(character: CharacterData) -> void:
	_open_sheet(character)


func _open_sheet(character: CharacterData) -> void:
	_looks.look_at(character, collection.progress.is_unlocked(character.id))
	_sheet.open_for_shop(character, collection.purchase_action(character, _ticket_use.is_on(character.grade)),
		BestScoreStore.new(save_path).best_of(character.id), lessons != null and lessons.find(character.id) != null)


## 설명창의 구매 자리: 정말 할지 묻는다.
func _on_purchase_requested(character: CharacterData) -> void:
	var action: CharacterCollection.PurchaseAction = collection.purchase_action(character, _ticket_use.is_on(character.grade))
	match action.kind:
		CharacterCollection.Purchase.DIAMOND when not collection.offer_for(character).affordable:
			_notice(SHORT_OF_DIAMONDS, character.display_name)
		CharacterCollection.Purchase.DIAMOND:
			_ask("%s 캐릭터를\n%s에 해금할까요?" % [character.display_name, action.text], "해금", _buy.bind(character))
		CharacterCollection.Purchase.TICKET:
			_ask("%s 선택권 1장을 써서\n%s 캐릭터를 해금할까요?" % [CharacterData.GRADE_NAMES[character.grade], character.display_name],
				"사용", _use_ticket.bind(character))


func _buy(character: CharacterData) -> void:
	if collection.buy_with_diamonds(character):
		_after_purchase(character)


func _use_ticket(character: CharacterData) -> void:
	if collection.unlock_with_ticket(character):
		_ticket_use.clear(character.grade)  # 다음 캐릭터에 무심코 쓰지 않게
		_after_purchase(character)


## 선택권이나 다이아로 얻었다: 설명창을 닫고 획득 카드를 보인다.
func _after_purchase(character: CharacterData) -> void:
	_refresh()
	_sheet.close()
	_show_reveal(CharacterShop.PullResult.unlocked(character))


func _ask(message: String, accept_text: String, on_accept: Callable) -> void:
	_pending_confirm = on_accept
	_confirm.ask(message, accept_text)


func _notice(message: String, wanted: String) -> void:
	Records.event("부족 알림", wanted)
	_confirm.notice(message)


func _on_confirm_accepted() -> void:
	if _pending_confirm.is_valid():
		_pending_confirm.call()
	_pending_confirm = Callable()


## 확인창에서 그만뒀다.
func _on_confirm_declined() -> void:
	Records.event("확인창에서 그만둠", _confirm.message().replace("\n", " "))


## 설명창이 닫혔다 / 안의 캐릭터를 눌러 봤다.
func _on_sheet_closed() -> void:
	_looks.look_away()


func _on_sheet_character_touched() -> void:
	_looks.touch()


func _exit_tree() -> void:
	_looks.write()


## 설명창의 튜토리얼 · 체험: 끝나면 상점으로 돌아온다.
func _on_lesson_requested(character: CharacterData) -> void:
	TrialRequest.character_id = character.id
	TrialRequest.back_to_shop = true
	trial_started.emit()

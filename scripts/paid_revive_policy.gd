class_name PaidRevivePolicy
extends RevivePolicy
## 광고나 다이아로 부활 (기획서 8.4장, E10 · E66): 0초에 광고를 볼 수 있거나 다이아가 cost개 이상이면 제안한다. 판당 1번.
## 어느 쪽으로 부활하는지는 by_ad (광고를 끝까지 봤으면 true) — 다이아면 받아들일 때 cost개를 쓴다.

var store: ProgressStore
var cost: int
var ads_ready: bool
var by_ad: bool = false

var _used: bool = false


func _init(p_store: ProgressStore, p_cost: int, p_ads_ready: bool = false) -> void:
	store = p_store
	cost = p_cost
	ads_ready = p_ads_ready


func can_offer(_session: GameSession) -> bool:
	return not _used and (ads_ready or can_pay())


func can_pay() -> bool:
	return store.diamonds >= cost


func consume(_session: GameSession) -> void:
	_used = by_ad or store.spend_diamonds(cost, WalletLedger.REVIVE)
	by_ad = false


func reset() -> void:
	_used = false
	by_ad = false

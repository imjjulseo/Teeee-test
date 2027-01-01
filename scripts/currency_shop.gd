class_name CurrencyShop
extends RefCounted
## 충전 (기획서 8.5장, E66): 다이아로 코인 묶음을 사고, 결제가 끝난 다이아 묶음을 지갑에 넣는다. 수치는 StoreConfig.

var progress: ProgressStore


func _init(p_progress: ProgressStore) -> void:
	progress = p_progress


func can_buy_coins(pack: CurrencyPack) -> bool:
	return progress.diamonds >= pack.price


func buy_coins(pack: CurrencyPack) -> bool:
	if not can_buy_coins(pack) or not progress.spend_diamonds(pack.price, WalletLedger.CHARGE, "코인 %d" % pack.amount):
		return false
	progress.add_currency(pack.amount, 0, WalletLedger.CHARGE, "코인 %d" % pack.amount)
	return true


## 결제가 끝난 다이아 묶음을 준다.
func grant_diamonds(pack: CurrencyPack) -> void:
	progress.add_currency(0, pack.amount, WalletLedger.CHARGE, "다이아 %d" % pack.amount)

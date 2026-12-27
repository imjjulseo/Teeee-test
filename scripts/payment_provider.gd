class_name PaymentProvider
extends RefCounted
## 현금 결제가 붙는 자리 (E66). 앱 마켓 결제를 넣을 때 이 클래스를 상속해 purchase를 채우면 화면은 그대로다.
## 기본은 결제 없음: 다이아 묶음이 "준비 중"으로 보인다.


static func create(config: StoreConfig) -> PaymentProvider:
	return TestPaymentProvider.new() if config.test_payment else PaymentProvider.new()


func is_available() -> bool:
	return false


## 사기 전에 묻는 말.
func question(_pack: CurrencyPack) -> String:
	return ""


## 결제하고 결과를 done(성공: bool)으로 알린다.
func purchase(_pack: CurrencyPack, done: Callable) -> void:
	done.call(false)

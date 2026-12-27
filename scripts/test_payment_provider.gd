class_name TestPaymentProvider
extends PaymentProvider
## 테스트 결제: 돈 없이 바로 성공한다. 묻는 창에 테스트라고 적는다.


func is_available() -> bool:
	return true


func question(pack: CurrencyPack) -> String:
	return "테스트 결제라 돈이 나가지 않아요\n다이아 %s개를 받을까요?" % NumberText.with_commas(pack.amount)


func purchase(_pack: CurrencyPack, done: Callable) -> void:
	done.call(true)

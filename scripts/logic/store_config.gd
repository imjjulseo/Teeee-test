class_name StoreConfig
extends Resource
## 충전(재화 구매)과 부활 광고의 수치 (resources/store.tres, 기획서 8.4 · 8.5장, E66). ProgressionConfig.store로 참조한다. 값은 모두 (임시).

## 현금으로 사는 다이아 묶음.
@export var diamond_packs: Array[CurrencyPack] = []
## 다이아로 사는 코인 묶음. 코인은 뽑기에 쓰므로 싸지만 무엇이 나올지 모른다 — 1회 뽑기 값이 가장 싼 캐릭터 값보다 싸야 한다.
@export var coin_packs: Array[CurrencyPack] = []
@export_group("Test")
## 스토어 결제가 붙기 전의 테스트 결제: 돈 없이 다이아를 바로 준다. false면 다이아 묶음이 "준비 중"으로 잠긴다.
@export var test_payment: bool = false
## 광고 도구가 붙기 전의 테스트 광고: 자리 화면을 잠깐 보이고 부활시킨다. false면 광고 부활 버튼이 없다.
@export var test_ads: bool = true
## 테스트 광고를 끝까지 본 것으로 치는 시간(초).
@export var test_ad_seconds: float = 3.0


## 코인 묶음 중 가장 비싸게 산 1회 뽑기가 몇 다이아인지 (캐릭터를 바로 사는 값과 비교).
func pull_cost_in_diamonds(pull_price: int) -> float:
	var worst: float = 0.0
	for pack: CurrencyPack in coin_packs:
		worst = maxf(worst, float(pack.price) * pull_price / pack.amount)
	return worst


func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	for pack: CurrencyPack in diamond_packs + coin_packs:
		if pack == null or not pack.is_valid():
			errors.append("packs need id, amount and price")
			break
	if test_ad_seconds < 0.0:
		errors.append("test_ad_seconds must be >= 0")
	return errors


static func ensure_valid(config: StoreConfig) -> StoreConfig:
	if config == null:
		push_error("StoreConfig: config is null, using defaults")
		return StoreConfig.new()
	var errors: PackedStringArray = config.validate()
	if errors.is_empty():
		return config
	push_error("StoreConfig: invalid settings, using defaults instead: %s" % ", ".join(errors))
	return StoreConfig.new()

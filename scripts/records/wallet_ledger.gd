class_name WalletLedger
extends RefCounted
## 지갑 장부 (docs/playtest_plan.md 5장): ProgressStore가 저장할 때마다 지난번과 비교해, 늘거나 준 재화마다 한 줄을 적는다.
## 값을 비교해서 적으므로 빠지는 것이 없다. 이유를 주지 않은 변화는 "알 수 없음"으로 남는다.

const COINS: String = "코인"
const DIAMONDS: String = "다이아"
const NO_REASON: String = "알 수 없음"

## 이유.
const RUN: String = "판"
const LEVEL: String = "레벨 보상"
const PULL: String = "뽑기"
const DUPLICATE: String = "뽑기 중복"
const FUSE: String = "합성"
const TICKET_USE: String = "선택권 사용"
const CHARACTER: String = "캐릭터 구매"
const CHARGE: String = "충전"
const REVIVE: String = "부활"
const ACHIEVEMENT: String = "업적"
const PUZZLE: String = "퍼즐"
const AD: String = "광고"
const GIFT: String = "첫 뽑기 선물"
const TEST_GIFT: String = "테스트 선물"
const DEBUG: String = "디버그"

var _last: Dictionary[String, int] = {}


func _init(progress: ProgressStore) -> void:
	_last = WalletLedger.balances(progress)


## 지난번 뒤로 바뀐 재화를 적는다. target = 무엇에 썼는지(캐릭터 id, "Lv5", 퍼즐 id).
func settle(progress: ProgressStore, reason: String, target: String) -> void:
	var next: Dictionary[String, int] = WalletLedger.balances(progress)
	Records.note_level(progress.level)
	for currency: String in next:
		var change: int = next[currency] - _last.get(currency, 0)
		if change != 0:
			Records.add(Records.LEDGER, {
				"재화": currency,
				"얼마": change,
				"이유": reason if not reason.is_empty() else NO_REASON,
				"대상": target,
				"남은 양": next[currency],
			})
		if currency == DIAMONDS and change < 0 and Records.is_on():
			Records.my_diary().note_diamonds(reason)
	_last = next


static func balances(progress: ProgressStore) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {COINS: progress.coins, DIAMONDS: progress.diamonds}
	for grade: int in CharacterData.GRADE_NAMES.size():
		found["%s 선택권" % CharacterData.GRADE_NAMES[grade]] = progress.ticket_count(grade)
	return found

class_name ExpBoost
extends RefCounted
## 경험치 2배 충전 (기획서 8.2장, E44). 순수 계산 — 저장은 ProgressStore가 한다.
## interval초마다 1개씩 차고 max개에서 멈춘다. 가득 찬 동안은 시간이 쌓이지 않고, 하나 쓰면 그때부터 다시 센다.
## 시각은 유닉스 초. 기기 시계가 뒤로 가면 그 시각부터 다시 센다 (충전이 줄지는 않는다).

## 충전 수.
var count: int = 0
## 지금 차고 있는 한 개가 시작된 시각 (0 = 아직 세지 않음).
var since: int = 0


func _init(p_count: int = 0, p_since: int = 0) -> void:
	count = maxi(p_count, 0)
	since = maxi(p_since, 0)


## 지금 시각 (유닉스 초).
static func now() -> int:
	return int(Time.get_unix_time_from_system())


## now까지 찬 만큼 반영한다. 값이 바뀌었으면 true (저장할 것).
func settle(p_now: int, max_count: int, interval: int) -> bool:
	var before_count: int = count
	var before_since: int = since
	count = mini(count, max_count)
	if since <= 0 or p_now < since or count >= max_count or interval <= 0:
		since = p_now
	else:
		var gained: int = (p_now - since) / interval
		count = mini(count + gained, max_count)
		since = p_now if count >= max_count else since + gained * interval
	return count != before_count or since != before_since


## 하나 쓴다 (settle 뒤에 부른다). 없으면 false.
func spend(p_now: int, max_count: int) -> bool:
	if count <= 0:
		return false
	if count >= max_count:
		since = p_now  # 가득 차 있었으면 지금부터 다시 센다
	count -= 1
	return true


## 다음 한 개까지 남은 초 (가득 찼으면 0).
func seconds_to_next(p_now: int, max_count: int, interval: int) -> int:
	if count >= max_count:
		return 0
	return maxi(since + interval - p_now, 0)

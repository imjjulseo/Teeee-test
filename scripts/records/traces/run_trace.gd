class_name RunTrace
extends RefCounted
## 한 판을 지켜보며 한 갈래의 지표를 재는 부품 (docs/playtest_plan.md 1장 · 4-2장). RunReport가 여럿을 모아 판 기록 한 줄을 만든다.
## 세션의 signal만 듣고 판을 바꾸지 않는다. 지난 판을 되살릴 때(InputLog.replay)도 같은 부품으로 잰다.
## 새 지표 = 맞는 부품에 칸 하나, 새 갈래 = 하위 클래스 하나.

var session: GameSession
var config: RecordConfig


## 판이 깔린 뒤 한 번 (첫 이동 전).
func watch(p_session: GameSession, p_config: RecordConfig) -> void:
	session = p_session
	config = p_config
	_connect()


## 세션 signal을 잇는다.
func _connect() -> void:
	pass


## 판이 흐르는 프레임마다 (delta = 실제로 흐른 판 시간).
func sample(_delta: float) -> void:
	pass


## 판 기록 한 줄에 자기 칸을 채운다 (판이 끝났을 때).
func fill(_row: Dictionary) -> void:
	pass


## 판 경과 시간(초).
func now() -> float:
	return session.stats.play_time


## 시트에 적을 초 (소수 2자리, 없으면 빈 칸).
static func seconds(value: float) -> Variant:
	return snappedf(value, 0.01) if value >= 0.0 and value < INF else ""


## times(오름차순)에서 window초 안에 가장 많이 든 개수.
static func busiest(times: PackedFloat32Array, window: float) -> int:
	var best: int = 0
	var first: int = 0
	for last: int in times.size():
		while times[last] - times[first] > window:
			first += 1
		best = maxi(best, last - first + 1)
	return best

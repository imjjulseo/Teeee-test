class_name CoinSpawner
extends TimedSystem
## 금화가 붙는 시각 (기획서 4.4장, 1128j): 판 경과 시계로 coin_spawn_interval초마다 CoinSystem.try_spawn을 부른다.
## 금화의 수명·줍기는 CoinSystem(리필 시계)이 맡는다.

var _coins: CoinSystem
var _interval: float
var _next_in: float


func _init(coins: CoinSystem, config: GameConfig) -> void:
	_coins = coins
	_interval = config.coin_spawn_interval
	_next_in = _interval


func clock() -> TimedSystem.Clock:
	return TimedSystem.Clock.PLAY


func time_to_next_event() -> float:
	return maxf(_next_in, 0.0)


func advance(dt: float) -> void:
	_next_in -= dt
	while _next_in <= TimedSystem.EPSILON:
		_next_in += _interval
		_coins.try_spawn()
class_name CoinTrace
extends RunTrace
## 코인 블록 지표: 생기고 · 줍고 · 사라진 수.

var _spawned: int = 0
var _expired: int = 0
var _most_at_once: int = 0
var _longest_chain: int = 0


func _connect() -> void:
	session.coins_changed.connect(_on_coins_changed)
	session.coins_collected.connect(_on_coins_collected)


## 코인이 붙었거나(칸에 있다) 수명이 다해 사라졌다.
func _on_coins_changed(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		if session.board.has_coin(cell):
			_spawned += 1
		else:
			_expired += 1


## 이어 줍기 chain번째까지 합이 amount가 되게 한 번에 주운 블록 수를 거꾸로 센다.
func _on_coins_collected(amount: int, chain: int) -> void:
	var left: int = amount
	var step: int = chain
	while left > 0 and step > 0:
		left -= session.get_config().coin_value * step
		step -= 1
	_most_at_once = maxi(_most_at_once, chain - step)
	_longest_chain = maxi(_longest_chain, chain)


func fill(row: Dictionary) -> void:
	row["주운 코인"] = session.collected_coins()
	row["코인 블록 생김"] = _spawned
	row["코인 블록 사라짐"] = _expired
	row["코인 블록 한 번에"] = _most_at_once
	row["코인 이어 줍기"] = _longest_chain

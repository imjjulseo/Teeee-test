class_name ChargeOrbitEffect
extends CharacterEffect
## 달고나 뽑기 (도박사): 남은 ×2 기회만큼 우산 달고나가 둘레를 돈다.


func orbit_count(fx: BoardFx) -> int:
	return (fx.ability as AllInAbility).charges

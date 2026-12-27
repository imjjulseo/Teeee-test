class_name CurrencyPack
extends Resource
## 충전 탭에서 파는 묶음 하나 (기획서 8.5장, E66): 다이아 묶음은 현금(원), 코인 묶음은 다이아로 산다.

## 스토어 상품 번호 (실제 결제를 붙일 때 앱 마켓에 등록하는 이름).
@export var id: StringName = &""
@export var amount: int = 0
## 값. 다이아 묶음은 원, 코인 묶음은 다이아.
@export var price: int = 0
## 묶음 그림 (뭉치 · 보자기 · 카트 · 트럭). 비어 있으면 재화 아이콘.
@export var icon: Texture2D


func is_valid() -> bool:
	return id != &"" and amount > 0 and price > 0

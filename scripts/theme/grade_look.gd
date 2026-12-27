class_name GradeLook
extends Resource
## 등급별 화려함 (E65): 낮은 등급은 칸 안에 들어가고 이펙트가 작다. 높은 등급일수록 크고 화려하다.

## 캐릭터가 칸 밖으로 나갈 수 있는 폭 (칸 px, 양옆 각각 / 위쪽). 칸 사이 틈의 절반(4)까지는 옆 칸에 닿지 않는다.
@export var overflow_side: float = 0.0
@export var overflow_top: float = 0.0
## 손잡이 · 숟가락처럼 몸통에서 튀어나온 부분이 더 나가도 되는 폭 (칸 px).
@export var overflow_part: float = 0.0
## 이펙트 크기 · 개수 배율.
@export var effect_size: float = 1.0
@export var effect_amount: float = 1.0

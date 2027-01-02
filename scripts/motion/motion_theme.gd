class_name MotionTheme
extends Resource
## 창 · 튜토리얼 칸 · 화면 이동의 움직임 수치 (기획서 7.2장, E75, resources/motion.tres). 시간은 초, 길이는 화면 px(1080 기준), 곡선은 CSS cubic-bezier.
## 판 위 연출은 BoardTheme에 있다. 효과 줄이기를 켜면 여기 있는 움직임은 모두 없다.

@export_group("Window")
## 창이 나타날 때: 걸리는 시간, 처음 배율, 곡선(마지막 숫자가 1보다 크면 살짝 넘쳤다 돌아온다), 커지는 기준점(높이 비율).
@export var window_time: float = 0.42
@export var window_from: float = 0.82
@export var window_curve: Vector4 = Vector4(0.2, 1.0, 0.3, 1.32)
@export_range(0.0, 1.0) var window_pivot: float = 0.78
## 창 안의 칸들이 차례로 나타나는 간격 · 시간 · 처음 배율, 가장 많이 늦추는 칸 수.
@export var item_gap: float = 0.05
@export var item_time: float = 0.34
@export var item_from: float = 0.9
@export var item_max: int = 7
## 창 뒤 막이 짙어지는 시간.
@export var backdrop_time: float = 0.22
## 창이 사라질 때.
@export var leave_time: float = 0.17
@export var leave_to: float = 0.92

@export_group("Guide")
## 설명 칸이 아래에서 올라오는 시간 · 거리 · 곡선.
@export var caption_time: float = 0.48
@export var caption_rise: float = 150.0
@export var caption_curve: Vector4 = Vector4(0.2, 1.0, 0.3, 1.22)
## 설명이 바뀔 때: 칸 높이가 바뀌는 시간, 글이 옆에서 들어오는 거리.
@export var swap_time: float = 0.34
@export var swap_slide: float = 54.0
## 밝은 자리가 다음 자리로 옮겨 가는 시간, 처음 좁혀 들어오는 여유(px).
@export var hole_time: float = 0.5
@export var hole_from: float = 380.0
@export var hole_curve: Vector4 = Vector4(0.3, 0.9, 0.25, 1.0)
@export var dim_time: float = 0.3
## 설명 아이콘이 튀어나오는 시간과 평소 움직임의 주기.
@export var icon_pop_time: float = 0.5
@export var icon_period: float = 1.8

@export_group("Reveal")
## 획득 카드: 카드가 떠오르는 시간 · 거리 · 곡선.
@export var rise_time: float = 0.55
@export var rise_distance: float = 210.0
@export var rise_curve: Vector4 = Vector4(0.2, 0.9, 0.25, 1.0)
## 캐릭터가 카드 자리로 날아가는 시간 · 휘는 높이 · 곡선, 상자에서 나오지 않았을 때 내려오는 높이.
@export var fly_time: float = 0.62
@export var fly_arc: float = 70.0
@export var fly_curve: Vector4 = Vector4(0.45, 0.0, 0.2, 1.0)
@export var drop_height: float = 320.0
## 앉을 때 눌리는 정도와 펴지는 시간.
@export var land_squash: float = 0.14
@export var land_time: float = 0.45
## 상자 화면이 걷히는 시간.
@export var box_fade_time: float = 0.4

@export_group("Press")
## 버튼을 누르는 동안의 배율, 눌리는 시간, 놓으면 돌아오는 시간 · 곡선.
@export var press_scale: float = 0.94
@export var press_time: float = 0.07
@export var release_time: float = 0.32
@export var release_curve: Vector4 = Vector4(0.2, 1.4, 0.4, 1.5)

@export_group("Screen")
## 화면이 열릴 때 내용이 차례로 들어오는 시간 · 기다리는 시간(앞 화면이 걷힐 때까지) · 간격 · 거리 · 곡선.
@export var enter_time: float = 0.42
@export var enter_wait: float = 0.07
@export var enter_gap: float = 0.055
@export var enter_slide: float = 120.0
@export var enter_curve: Vector4 = Vector4(0.2, 0.9, 0.25, 1.06)
## 게임을 시작하고 끝낼 때 블록이 화면을 덮는 시간 · 걷히는 시간, 블록 한 변, 한 블록이 커지는 데 쓰는 비율.
@export var tiles_cover_time: float = 0.34
@export var tiles_clear_time: float = 0.42
@export var tiles_size: float = 180.0
@export_range(0.05, 1.0) var tiles_overlap: float = 0.45

@export_group("Coins")
## 받은 코인이 지갑으로 날아가는 시간 · 코인 사이 간격 · 처음 튀어 오르는 거리 · 크기, 보이는 코인 수(코인 10마다 하나).
@export var coin_fly_time: float = 0.62
@export var coin_gap: float = 0.045
@export var coin_burst: float = 130.0
@export var coin_size: float = 78.0
@export var coins_min: int = 6
@export var coins_max: int = 10
## 지갑 숫자가 차오르는 시간.
@export var coin_count_time: float = 0.5

class_name UiAssets
extends Resource
## 화면 공통 디자인 이미지 자리 (한 장 이미지, PNG 기본, resources/ui_assets.tres). 비어 있으면 지금처럼 글자·도형으로 그린다.
## 넣는 방법과 권장 크기는 docs/art_assets.md 3장.

@export_group("Common")
## 인트로·메인 화면 로고 ("Appetiles" 글자 대신).
@export var logo: Texture2D
## 지갑(위 줄)과 판 HUD 코인 앞의 "●" "◆" 대신 (버튼·문장 안의 ● ◆는 글자 그대로 둔다).
@export var coin_icon: Texture2D
@export var diamond_icon: Texture2D
## 튜토리얼 설명의 시계 판 (바늘은 게임이 그려 돌린다)과, 누를 곳을 가리키는 손 (손끝이 위).
@export var clock_face: Texture2D
@export var guide_hand: Texture2D

@export_group("Bottom Nav")
## 아래 줄 버튼 그림 ("상점" 같은 글자 대신).
@export var shop_icon: Texture2D
@export var characters_icon: Texture2D
@export var achievements_icon: Texture2D
@export var puzzle_icon: Texture2D
## 위 줄의 설정 톱니바퀴 (비면 코드로 그린 톱니바퀴).
@export var options_icon: Texture2D

@export_group("Main")
## 게임 시작 스와이프 안내 (위쪽 화살표, "▲" 대신).
@export var swipe_hint: Texture2D

@export_group("Screens")
## 창 닫기 (설정 · 상점 설명창, "×" 대신).
@export var close_icon: Texture2D
## 업적 화면 "모두 받기" 앞 그림.
@export var download_icon: Texture2D
## 잠긴 퍼즐 판 자물쇠 ("잠김" 글자 대신).
@export var lock_icon: Texture2D
## 별점의 채운 별 · 빈 별 ("★" "☆" 대신).
@export var star_on: Texture2D
@export var star_off: Texture2D

@export_group("Delivery Box")
## 뽑기 택배 상자 (E71): 닫힌 상자 · 안쪽 · 빛 · 커터 · 위로 화살표. box_brand = 이름표 안의 상표 (게임 로고를 줄인 그림).
@export var box: Texture2D
@export var box_inside: Texture2D
@export var box_glow: Texture2D
@export var box_brand: Texture2D
@export var cutter: Texture2D
@export var box_arrow: Texture2D
@export_group("Backgrounds")
## 화면 바탕 (세로 화면을 덮게 늘린다, 비면 단색 토큰): 홈 · 인트로 / 메뉴 / 게임판 · 퍼즐 / 결과 · 설정 · 팝업 / 상자 개봉.
@export var bg_home: Texture2D
@export var bg_menu: Texture2D
@export var bg_play: Texture2D
@export var bg_popup: Texture2D
@export var bg_box: Texture2D
## 무대: 캐릭터 정보 / 뽑기 상자 / 퍼즐 미리보기 / 홈의 캐릭터 받침.
@export var stage_character: Texture2D
@export var stage_box: Texture2D
@export var stage_puzzle: Texture2D
@export var stage_home: Texture2D

class_name CharacterData
extends Resource
## 캐릭터 1명의 데이터 (기획서 5.2장): 표시 정보, 캐릭터 족보(능력 발동 색 순서), 능력, 외형.
## 능력의 동작과 수치는 ability(Ability 하위 클래스 리소스)에 있다.
## 색 ID: 0 노랑, 1 빨강, 2 파랑, 3 초록 (E16).

## 등급 (기획서 5.2장 표). 뽑기 확률·상점 가격·선택권이 등급별이다. 히든은 히든 업적으로만 얻는다.
enum Grade { BASIC, RARE, HERO, LEGEND, MYTH, HIDDEN }

## 등급 이름 (Grade 순서).
const GRADE_NAMES: PackedStringArray = ["기본", "희귀", "영웅", "전설", "신화", "히든"]
## 등급 문자 (Grade 순서, HUD 캐릭터 줄). 희귀 C · 영웅 B · 전설 A · 신화 S (E26의 선택권 표기와 같은 줄), 히든 H.
const GRADE_LETTERS: PackedStringArray = ["", "C", "B", "A", "S", "H"]

## HTML 프로토타입과 같은 id (저장·업적·도감의 키).
@export var id: StringName = &""
@export var display_name: String = ""
@export var grade: Grade = Grade.BASIC
## 능력. null이면 능력 없음.
@export var ability: Ability
## 캐릭터 카드·발동 배너의 짧은 능력 이름 (예: "촉진"). 배너는 "촉진!".
@export var ability_name: String = ""
## 능력 규칙 요약 (기획서 5.2장 표의 "능력" 칸과 같다). 화면에는 summary를 쓴다.
@export_multiline var ability_description: String = ""
## 화면에 보이는 한 줄 설명 (발동 배너, 뽑기 결과, 캐릭터 튜토리얼 소개). 말투는 docs/copy_guide.md.
@export_multiline var summary: String = ""
## 캐릭터 상세 시트 (8.1장)의 효과 자세한 설명. 비어 있으면 능력 설명을 쓴다.
@export_multiline var detail_effect: String = ""
## 능력이 둘인 캐릭터의 두 번째 능력 (예지안 예지, 방화광 진화, E43). 늘 켜져 있는 상시형. 비어 있으면 능력이 하나.
@export var second_ability_name: String = ""
@export_multiline var second_detail: String = ""
## 캐릭터 정보에서 두 번째 능력을 먼저 설명한다 (예지안: 예지 → 예언).
@export var second_first: bool = false
## 캐릭터 족보: 이 색 순서대로 블록을 깨면 능력 발동. 비어 있으면 발동형이 아니다.
@export var condition_colors: PackedInt32Array = PackedInt32Array()

@export_group("Appearance")
## 움직이는 모습 · 재료 블록 · 이펙트 (CharacterSkin, 주방 컨셉 E65). 그림이 커서 경로만 두고 load_skin()으로 읽는다.
@export_file("*.tres") var skin_path: String = ""
## 캐릭터 이미지 (한 장). 판 위 플레이어·캐릭터 카드·상세 시트·뽑기 결과·상점 줄·뽑기 목록에 쓴다. 비어 있으면 아래 색으로 그린다.
@export var portrait: Texture2D
## 흰색 아이콘 (투명 바탕). HUD 캐릭터 줄과 메뉴의 캐릭터 타일에서 캐릭터 색 네모 위에 그린다. 비어 있으면 이름 첫 글자.
@export var icon: Texture2D
## 메뉴 타일을 통째로 대신하는 이미지 (기본 캐릭터의 파란 블록). 판 위 플레이어에는 쓰지 않는다.
@export var tile_art: Texture2D
## 메뉴 타일의 바탕색 (투명이면 accent_color).
@export var tile_color: Color = Color(0, 0, 0, 0)
## 캐릭터 색: 발동 섬광·배너, 능력 배경 효과, 캐릭터 카드 테두리.
@export var accent_color: Color = Color("e6f0f2")
@export var player_fill: Color = Color("1d1f26")
@export var player_border: Color = Color("ffffff")


## 움직이는 모습을 읽는다 (없으면 null → 이미지 한 장이나 색으로 그린다).
func load_skin() -> CharacterSkin:
	return load(skin_path) as CharacterSkin if not skin_path.is_empty() else null


## HUD 캐릭터 줄에 쓸 이미지 (없으면 null → 캐릭터 색 칸 + 첫 글자).
func hud_icon() -> Texture2D:
	return icon if icon != null else portrait


## 메뉴의 캐릭터 타일 색.
func menu_color() -> Color:
	return tile_color if tile_color.a > 0.0 else accent_color


## 화면에 보일 한 줄 설명. summary가 비어 있으면 규칙 요약을 쓴다.
func player_summary() -> String:
	return summary if not summary.is_empty() else ability_description


## 등급 문자 (기본은 빈 문자열).
func grade_letter() -> String:
	return GRADE_LETTERS[grade] if grade >= 0 and grade < GRADE_LETTERS.size() else ""


## 능력이 있다 (발동형 또는 상시형).
func has_ability() -> bool:
	return ability != null


## 발동형: 캐릭터 족보를 완성하면 능력이 발동한다. 상시형은 족보가 없다.
func has_recipe() -> bool:
	return ability != null and not condition_colors.is_empty()


## 캐릭터 족보를 채우려면 판에 있어야 하는 색 수 (가장 큰 색 ID + 1, 족보가 없으면 0).
func colors_needed() -> int:
	var needed: int = 0
	if has_recipe():
		for color: int in condition_colors:
			needed = maxi(needed, color + 1)
	return needed

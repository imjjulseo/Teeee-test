class_name DesignTokens
extends Resource
## 디자인 토큰 (기획서 7.3장, E14): 화면 색을 용도 이름으로 모은다. 화면은 값이 아니라 이 이름을 쓴다 —
## 라벨·판넬은 프로젝트 테마(ui_theme.tres, UiThemeBuilder가 이 값으로 만든다)의 변형으로, 단색 사각형은 TokenRect로.
## 라이트/다크를 정하면(베타 뒤) 이 리소스를 하나 더 만들어 테마를 다시 만들면 된다. 판 색(블록·문양·연출)은 BoardTheme.
## 테마에는 토큰이 THEME_TYPE 형식의 색으로도 들어가 Control이 get_theme_color(이름, THEME_TYPE)로 읽는다.

const THEME_TYPE: StringName = &"Tokens"

@export_group("Background")
## 화면 바탕.
@export var background: Color = Color("1e41a0")
## 설정 화면 바탕.
@export var background_settings: Color = Color("0d1330")
## 판을 가리는 화면 (일시정지).
@export var overlay: Color = Color("0d1330")
## 뒤를 어둡게 덮는 막 (시트·결과 카드 / 뽑기 결과).
@export var scrim: Color = Color(0.0509804, 0.0745098, 0.188235, 0.72)
@export var scrim_strong: Color = Color(0.0509804, 0.0745098, 0.188235, 0.84)

@export_group("Surface")
## 버튼·카드 바탕 / 한 단계 밝은 바탕 (누른 버튼·보조 버튼).
@export var panel: Color = Color("393e54")
@export var panel_raised: Color = Color("404656")
## 버튼·카드 테두리.
@export var line: Color = Color("4b5170")
## 튜토리얼 설명 칸.
@export var caption: Color = Color(0.156863, 0.164706, 0.211765, 0.97)
## 설명 칸 위 건너뛰기 알약.
@export var pill: Color = Color(0.109804, 0.113725, 0.176471, 0.92)
## 스포트라이트가 덮는 어두운 막.
@export var spotlight_dim: Color = Color(0.0392157, 0.0705882, 0.2, 0.5)
## 능력 배너.
@export var banner: Color = Color(0.109804, 0.113725, 0.176471, 0.94)
## 목록 한 줄 바탕.
@export var row: Color = Color("393e54")
## 진행 막대 바탕.
@export var track: Color = Color("191b29")
## 슬라이더 바탕.
@export var control_track: Color = Color("d6cfc5")
## 선택한 버튼·탭.
@export var selected: Color = Color("477ce4")
## 흰 테두리.
@export var outline: Color = Color("ffffff")

@export_group("Play screen")
## 플레이 화면 새 디자인 (Figma "Main 2" 22번): 화면 바탕, 짙은 남색(테두리·점수 칸), 종이색 칸, 정보 판 회색.
@export var play_background: Color = Color("1e41a0")
@export var ink: Color = Color("1c1d2d")
@export var paper: Color = Color("f9f5ed")
@export var plate: Color = Color("d6d6d6")
## 종이색 칸의 안쪽 선, 판 테두리(가장 짙은 색), 정보 판 위 시간 막대 바탕, 아래 안내 칸.
@export var paper_edge: Color = Color("ded5c8")
@export var board_edge: Color = Color("111727")
@export var plate_track: Color = Color(0.109804, 0.113725, 0.176471, 0.18)
@export var hint_panel: Color = Color("193688")
## 시간 칸 막대 (남은 시간만큼 칠함) / 10초 미만.
@export var time_gauge: Color = Color("bedeff")
@export var time_gauge_low: Color = Color("ffc4c8")
## 안내 칸의 작은 네 색 (장식).
@export var block_yellow: Color = Color("ffbc18")
@export var block_red: Color = Color("fa424f")
@export var block_blue: Color = Color("488aff")
@export var block_green: Color = Color("57bd5b")
## 글자: 종이색 위 숫자·제목, 종이색 위 작은 제목, 짙은 칸 위 작은 제목, 캐릭터 이름, 등급, 안내 칸.
@export var text_ink: Color = Color("222329")
@export var text_on_paper: Color = Color("666574")
@export var text_on_ink: Color = Color("c0cceb")
@export var text_navy: Color = Color("123a61")
@export var text_paper_muted: Color = Color("89887b")
@export var text_hint: Color = Color("bbd2ff")
## 플레이 화면 맨 아래 한 줄 설명 (첫 이동 전).
@export var text_hint_caption: Color = Color("dce6ff")

@export_group("Menu")
## 메뉴 화면 새 디자인 (Figma "Main 2" 01~21번, E61). 창 안쪽 바탕, 그 위 카드, 창 그림자.
@export var window_inner: Color = Color("282a36")
@export var deck_card: Color = Color("393e54")
@export var window_shadow: Color = Color(0.0627451, 0.0745098, 0.152941, 0.65)
@export var caption_shadow: Color = Color(0.0392157, 0.054902, 0.14902, 0.45)
## 위 줄 테두리, 레벨 막대(채움 · 바탕), 지갑 칸과 테두리.
@export var header_edge: Color = Color("1a1c32")
@export var level_fill: Color = Color("e2204f")
@export var level_track: Color = Color("e9dfc9")
@export var wallet: Color = Color("fffcf4")
@export var wallet_edge: Color = Color("212226")
## 아래 줄: 바탕, 아래쪽 그림자 모서리, 지금 화면 이름 바탕, 시작 버튼, 지금 화면 버튼의 색(윗면 · 아래 모서리), 알림 점.
@export var dock: Color = Color("282932")
@export var dock_edge: Color = Color("000000")
@export var dock_label: Color = Color("525264")
@export var play: Color = Color("e2204f")
@export var nav_shop: Color = Color("edba4b")
@export var nav_shop_edge: Color = Color("8d6415")
@export var nav_character: Color = Color("43bdad")
@export var nav_character_edge: Color = Color("36763a")
@export var nav_achievement: Color = Color("c0305f")
@export var nav_achievement_edge: Color = Color("8e303e")
@export var nav_puzzle: Color = Color("3d5ec2")
@export var nav_puzzle_edge: Color = Color("1f51a6")
@export var notify: Color = Color("fa743e")
## 뽑기 상자 · 캐릭터 뒤의 무대 (위 → 아래 색, 가운데 빛, 고리).
@export var stage_top: Color = Color("233664")
@export var stage_bottom: Color = Color("13234d")
@export var stage_glow: Color = Color(0.196078, 0.368627, 0.8, 0.35)
@export var stage_orbit: Color = Color(0.45098, 0.603922, 1, 0.45)
## 알약 · 칩 · 기록 칸 · 막대 바탕 (종이색 위).
@export var pill_muted: Color = Color("e7e4de")
@export var chip: Color = Color("e9dfc9")
@export var record_tile: Color = Color("e7e3dc")
@export var track_paper: Color = Color("e2dcd2")
@export var divider: Color = Color("d6cfc5")
@export var row_shade: Color = Color(0, 0, 0, 0.5)
@export var stage_confetti: Color = Color("ff6183")
@export var grade_basic: Color = Color("454c69")
@export var fuse: Color = Color("262b46")
## 보상 칸, 받을 수 있는 줄(바탕 · 테두리 · 레벨 칸), 받은 줄(바탕 · 테두리), 완료 초록, 진행 막대 초록.
@export var reward_tile: Color = Color("424753")
@export var claim_row: Color = Color("fff4ce")
@export var claim_line: Color = Color("f5c300")
@export var claim_tile: Color = Color("da8833")
@export var done_row: Color = Color("e1f6ea")
@export var done_line: Color = Color("20a970")
@export var done: Color = Color("167b61")
@export var gain: Color = Color("35a867")
## 막대: 레벨 화면(바탕), 퍼즐 화면의 기록 줄 · 설명 칸.
@export var level_hud_track: Color = Color("46485b")
@export var record_strip: Color = Color("173178")
@export var tip_panel: Color = Color("162f76")
## 비침 (바탕이 없는 버튼).
@export var clear: Color = Color(0, 0, 0, 0)

@export_group("Text")
## 기본 글자 (짙은 바탕 위).
@export var text: Color = Color("f9f5ed")
## 색 버튼 · 짙은 알약 위, 화면 제목 띠, 종이색 위 본문, 비활성 버튼, 칩, 아래 줄, 지갑 숫자, 업적 목표 숫자, 받을 수 있는 줄의 설명.
@export var text_on_dark: Color = Color("ffffff")
@export var text_strip: Color = Color("d6d6d6")
@export var text_body: Color = Color("514f59")
@export var text_disabled: Color = Color("6d6d74")
@export var text_shade: Color = Color("bdbdbd")
@export var text_fuse: Color = Color("dfe4f3")
@export var text_chip: Color = Color("57483f")
@export var text_dock: Color = Color("a4927d")
@export var text_wallet: Color = Color("534535")
@export var text_goal: Color = Color("737169")
@export var text_claim: Color = Color("974e12")
## 보조 문구 (회청색).
@export var text_muted: Color = Color("c0cceb")
## 설명·주석 (회색).
@export var text_dim: Color = Color("a3b0d6")
## 강조 바탕 위의 글자.
@export var text_on_accent: Color = Color("222329")

@export_group("Accent")
## 강조 (재화·제목·별).
@export var accent: Color = Color("fbc400")
## 따뜻한 강조 (최고 기록·떠오르는 점수).
@export var accent_warm: Color = Color("ffd23f")
## 정보 (진행 막대 채움·소제목·상태).
@export var info: Color = Color("5cbff9")
## 다이아 (코인의 강조색과 구분).
@export var diamond: Color = Color("6fd3ff")
## 되돌릴 수 없는 행동의 글자 (설정의 진행 초기화).
@export var warn: Color = Color("e61e4f")


## 토큰 이름 목록 (이 리소스의 색 속성).
func names() -> Array[StringName]:
	var list: Array[StringName] = []
	for property: Dictionary in get_property_list():
		if property["type"] == TYPE_COLOR and (property["usage"] & PROPERTY_USAGE_STORAGE) != 0:
			list.append(StringName(property["name"]))
	return list


func has_token(token: StringName) -> bool:
	return names().has(token)


## 토큰 색 (없는 이름이면 오류를 남기고 분홍).
func color_of(token: StringName) -> Color:
	if not has_token(token):
		push_error("DesignTokens: unknown token %s" % token)
		return Color.MAGENTA
	return get(token)

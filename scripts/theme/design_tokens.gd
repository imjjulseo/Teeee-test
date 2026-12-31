class_name DesignTokens
extends Resource
## 디자인 토큰 (기획서 7.3장, E14): 화면 색을 용도 이름으로 모은다. 화면은 값이 아니라 이 이름을 쓴다 —
## 라벨·판넬은 프로젝트 테마(ui_theme.tres, UiThemeBuilder가 이 값으로 만든다)의 변형으로, 단색 사각형은 TokenRect로.
## 라이트/다크를 정하면(베타 뒤) 이 리소스를 하나 더 만들어 테마를 다시 만들면 된다. 판 색(블록·문양·연출)은 BoardTheme.
## 테마에는 토큰이 THEME_TYPE 형식의 색으로도 들어가 Control이 get_theme_color(이름, THEME_TYPE)로 읽는다.

const THEME_TYPE: StringName = &"Tokens"

@export_group("Background")
## 화면 바탕.
@export var background: Color = Color("1d3c8b")
## 설정 화면 바탕.
@export var background_settings: Color = Color("142451")
## 판을 가리는 화면 (일시정지).
@export var overlay: Color = Color("142451")
## 뒤를 어둡게 덮는 막 (시트·결과 카드 / 뽑기 결과).
@export var scrim: Color = Color(0.027451, 0.0470588, 0.14902, 0.73)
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
@export var control_track: Color = Color("d0cdc6")
## 선택한 버튼·탭.
@export var selected: Color = Color("497fe9")
## 흰 테두리.
@export var outline: Color = Color("ffffff")

@export_group("Play screen")
## 플레이 화면 새 디자인 (Figma "Main 2" 22번): 화면 바탕, 짙은 남색(테두리·점수 칸), 종이색 칸, 정보 판 회색.
@export var play_background: Color = Color("203f90")
@export var ink: Color = Color("1c1d2d")
@export var paper: Color = Color("f9f5ed")
@export var plate: Color = Color("d6d6d6")
## 종이색 칸의 안쪽 선, 판 테두리(가장 짙은 색), 정보 판 위 시간 막대 바탕, 아래 안내 칸.
@export var paper_edge: Color = Color("d9d4c9")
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
@export var text_ink: Color = Color("1b1e30")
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
@export var level_fill: Color = Color("f05872")
@export var level_track: Color = Color("d5dbeb")
@export var wallet: Color = Color("fcfcff")
@export var wallet_edge: Color = Color("506089")
## 아래 줄: 바탕, 아래쪽 그림자 모서리, 지금 화면 이름 바탕, 시작 버튼, 지금 화면 버튼의 색(윗면 · 아래 모서리), 알림 점.
@export var dock: Color = Color("1b2036")
@export var dock_edge: Color = Color("000000")
@export var dock_label: Color = Color("424d6c")
@export var play: Color = Color("eb214d")
## 위 줄 레벨 칸(바탕 · 테두리), "받기" 표시의 테두리, 단추 글자(흰 단추 위), 알림 점 테두리.
@export var level_chip: Color = Color("222c46")
@export var level_chip_edge: Color = Color("213253")
@export var claim_mark_edge: Color = Color("fff6e4")
@export var notify_edge: Color = Color("272837")
@export var nav_shop: Color = Color("edba4b")
@export var nav_shop_edge: Color = Color("8d6415")
@export var nav_character: Color = Color("43bdad")
@export var nav_character_edge: Color = Color("36763a")
@export var nav_achievement: Color = Color("c0305f")
@export var nav_achievement_edge: Color = Color("8e303e")
@export var nav_puzzle: Color = Color("3d5ec2")
@export var nav_puzzle_edge: Color = Color("1f51a6")
@export var notify: Color = Color("f26439")
## 뽑기 상자 · 캐릭터 뒤의 무대 (위 → 아래 색, 가운데 빛, 고리).
@export var stage_top: Color = Color("233664")
@export var stage_bottom: Color = Color("13234d")
@export var stage_glow: Color = Color(0.196078, 0.368627, 0.8, 0.35)
@export var stage_orbit: Color = Color(0.45098, 0.603922, 1, 0.45)
## 알약 · 칩 · 기록 칸 · 막대 바탕 (종이색 위).
@export var pill_muted: Color = Color("ece9e3")
@export var chip: Color = Color("eee6d8")
@export var record_tile: Color = Color("e7e3dc")
@export var track_paper: Color = Color("e2dcd2")
@export var divider: Color = Color("d7d4cf")
@export var row_shade: Color = Color(0.0745098, 0.101961, 0.168627, 0.34)
@export var stage_confetti: Color = Color("ff6183")
@export var grade_basic: Color = Color("454c69")
@export var fuse: Color = Color("242b47")
## 보상 칸, 받을 수 있는 줄(바탕 · 테두리 · 레벨 칸), 받은 줄(바탕 · 테두리), 완료 초록, 진행 막대 초록.
@export var reward_tile: Color = Color("424753")
## 레벨 보상: 제목 띠의 받을 보상 칸, 잠긴 줄과 받은 줄, 받은 줄의 상태 칸과 글.
@export var level_dot: Color = Color("6f7c9b")
@export var caption_chip: Color = Color("24489c")
@export var text_caption_chip: Color = Color("dfe9ff")
@export var locked_row: Color = Color("f8f8f6")
@export var received_row: Color = Color("fbfaf4")
@export var done_chip: Color = Color("dfede5")
@export var text_done: Color = Color("197d68")
## 업적: 창 틀(바탕 · 테두리)과 안쪽 목록, "보상 받기" 글, "수령 완료" 탭과 그 표시, 구역 제목. 잠긴 줄과 카드에 곱하는 색.
@export var achievement_frame: Color = Color("dbe3f2")
@export var achievement_frame_edge: Color = Color("132245")
@export var achievement_list: Color = Color("232e48")
@export var text_claim_tab: Color = Color("503600")
@export var received_tab: Color = Color("344259")
@export var received_mark: Color = Color("84e2b9")
@export var text_section: Color = Color("e0ecff")
@export var locked_tint: Color = Color(0.66, 0.67, 0.71)
## 상점 카드의 가격 알약과 글.
@export var price_pill: Color = Color("202233")
@export var text_price: Color = Color("ffcb21")
## 레벨 보상에서 받을 수 있는 줄의 테두리.
@export var claim_row_edge: Color = Color("ffc444")
## 설정 창 틀과 안쪽 종이, 일시정지 제목 옆 막대, 퍼즐 화면의 작은 글과 보상 칸.
@export var settings_frame: Color = Color("d7ddea")
@export var paper_bright: Color = Color("fbf9f3")
@export var pause_bar: Color = Color("cad6ec")
@export var text_puzzle: Color = Color("c9d6f8")
@export var text_puzzle_accent: Color = Color("ffd019")
@export var reward_strip: Color = Color("414860")
@export var puzzle_cell: Color = Color(0.670588, 0.811765, 1, 0.06)
@export var puzzle_cell_edge: Color = Color(0.709804, 0.827451, 0.992157, 0.18)
@export var empty_cell: Color = Color("373d57")
@export var empty_cell_edge: Color = Color("737c99")
## 결과 화면: 무늬 칸, 최고점 칸과 글, 레벨 칸 · 레벨 막대(양 끝 색), 경험치 2배 수 칸, 퍼즐 결과 창.
@export var score_tile: Color = Color("e7edf4")
@export var score_tile_mark: Color = Color("d8e0ef")
@export var best_box: Color = Color("e5eaf3")
@export var text_best_box: Color = Color("595d66")
@export var result_level: Color = Color("35496b")
@export var result_level_chip: Color = Color("15796b")
@export var result_track: Color = Color("181a2c")
@export var result_fill: Color = Color("5b9ff0")
@export var boost_count: Color = Color("a56a06")
@export var boost_label: Color = Color("ffcd20")
@export var result_reward: Color = Color("fbf7ee")
@export var puzzle_frame: Color = Color("262937")
@export var puzzle_frame_edge: Color = Color("e6e4dd")
@export var popup_edge: Color = Color("10142a")
## 뽑기 상자: 종이 · 안쪽 면 · 모서리, 잘린 틈, 캐릭터 뒤 칸(바탕 · 테두리), 취소 버튼, 획득의 NEW와 능력 줄.
@export var box_paper: Color = Color("d99a58")
@export var box_back: Color = Color("b9773c")
@export var box_edge: Color = Color("8f5628")
@export var box_slit: Color = Color("fff6d8")
@export var prize_tile: Color = Color("263e70")
@export var prize_tile_edge: Color = Color("122448")
@export var cancel_pill: Color = Color("1b2747")
@export var cancel_pill_edge: Color = Color("5b78b8")
@export var text_new: Color = Color("ffd34a")
@export var text_ability: Color = Color("c9d6f8")
## 뽑기 아래의 안내 글.
@export var text_note: Color = Color("d4d9e9")
## 플레이 정보판: 제목 아래 가는 선, 기록 칸 제목(어두운 칸 위), 캐릭터 줄(바탕 · 테두리 · 안쪽 선), 떠오르는 글자의 테두리와 그림자.
@export var plate_title: Color = Color("1d2b49")
@export var plate_rule: Color = Color("263b65")
@export var score_title: Color = Color("c0cceb")
@export var row_paper: Color = Color("fafaf6")
@export var row_edge: Color = Color(0.082, 0.153, 0.318, 0.65)
@export var row_line: Color = Color(0.784, 0.82, 0.875, 0.82)
@export var float_outline: Color = Color("152446")
@export var float_shadow: Color = Color("101734")
## 족보 카드의 배율 표 ×2 (바탕 · 글자).
@export var multiplier_chip: Color = Color("fff0a3")
@export var text_multiplier: Color = Color("413421")
@export var claim_row: Color = Color("fff6de")
@export var claim_line: Color = Color("f5c300")
@export var claim_tile: Color = Color("d9862b")
@export var done_row: Color = Color("eaf5f2")
@export var done_line: Color = Color("20a970")
@export var done: Color = Color("1c806c")
@export var gain: Color = Color("35a867")
## 막대: 레벨 화면(바탕), 퍼즐 화면의 기록 줄 · 설명 칸.
@export var level_hud_track: Color = Color("41485c")
## 경험치 2배 띠(바탕 · 테두리)와 빈 칸(바탕 · 테두리), 홈의 최고 기록 숫자 · 이름 · 안내 글.
@export var boost_strip: Color = Color("163676")
@export var boost_strip_edge: Color = Color(0.4352941, 0.6431373, 0.9294118, 0.33)
@export var boost_cell: Color = Color("1e3f87")
@export var boost_cell_edge: Color = Color("5683d7")
@export var home_score: Color = Color("ffd028")
@export var home_text: Color = Color("d9e7ff")
@export var home_hint: Color = Color("fcfaf1")
@export var record_strip: Color = Color("162f74")
@export var tip_panel: Color = Color("162f74")
## 비침 (바탕이 없는 버튼).
@export var clear: Color = Color(0, 0, 0, 0)

@export_group("Text")
## 기본 글자 (짙은 바탕 위).
@export var text: Color = Color("f9f5ed")
## 색 버튼 · 짙은 알약 위, 화면 제목 띠, 종이색 위 본문, 비활성 버튼, 칩, 아래 줄, 지갑 숫자, 업적 목표 숫자, 받을 수 있는 줄의 설명.
@export var text_on_dark: Color = Color("ffffff")
## 흰 단추 위의 글자.
@export var text_button: Color = Color("1d273f")
@export var text_strip: Color = Color("f9f7f0")
@export var text_body: Color = Color("514f59")
@export var text_disabled: Color = Color("666d7b")
@export var text_shade: Color = Color("bdbdbd")
@export var text_fuse: Color = Color("dfe4f3")
@export var text_chip: Color = Color("5a524c")
@export var text_dock: Color = Color("d7dcee")
@export var text_wallet: Color = Color("213255")
@export var text_goal: Color = Color("737169")
@export var text_claim: Color = Color("9d530b")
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

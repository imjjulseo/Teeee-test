# 디자인 이미지 넣기

모든 이미지 자리는 **비어 있으면 지금 그림(색·도형·글자)을 그대로 쓴다.** 이미지를 넣으면 그 자리만 바뀐다 (코드 수정 없음).
형식은 **PNG가 기본**(한 장 이미지, 투명 배경 가능). 움직이는 그림은 캐릭터만 받는다 (2장, 시트 한 장).
크기는 기준 해상도 **1080×1920**에서 1:1이다 (E31).

## 0. 공통 순서

1. 이미지 파일을 `assets/` 아래 종류별 폴더에 넣는다 (예: `assets/blocks/`, `assets/characters/`, `assets/effects/`, `assets/ui/`).
   Godot 에디터가 자동으로 가져온다 (`.import` 파일은 에디터가 만든다 — 직접 만들거나 고치지 않는다).
2. 아래 표의 **리소스 파일**을 에디터 파일시스템에서 더블클릭해 인스펙터를 연다.
3. 해당 칸에 이미지를 파일시스템에서 끌어다 놓는다 → 저장(Ctrl+S).
4. 게임을 실행해 확인한다.

## 1. 판 · 연출 — `resources/board_theme.tres` 의 **Art** 그룹

| 칸 | 넣을 이미지 | 크기 권장 | 쓰이는 곳 |
|---|---|---|---|
| `block_textures` | 블록 4장 (**문양까지 그린 완성 이미지**). 배열 순서 = 색 ID: **0 노랑 · 1 빨강 · 2 파랑 · 3 초록** | 정사각형 100px (판 칸 크기, 지금 200px로 넣음) | 판 칸 (`recipe_textures`가 비면 족보 카드의 색 점도) |
| `recipe_textures` | 족보 칸 4장 (바탕까지 그린 완성 이미지, 배열 순서 = 색 ID) | 정사각형 60px (지금 128px) | 족보 카드 · 캐릭터 줄의 족보 칸 |
| `recipe_card_texture` | 족보 카드 바탕 **흰색 한 장** — 다음에 깰 색(`recipe_card_colors`, 배열 순서 = 색 ID)으로 물들인다 | 306×142 | 족보 카드. `recipe_card_margins`(왼쪽·위·오른쪽·아래)는 늘어나지 않는 가장자리 |
| `seed_texture` | 씨앗(깨진 자리에서 자라는 칸) | 정사각형 (지금 120px) | 어두운 칸 안에서 `seed_scale`(처음 · 마지막 크기)만큼 커진다 |
| `coin_texture` | 금화 | 정사각형 (칸 오른쪽 위 약 절반 크기로 보임, 지금은 지갑과 같은 `assets/ui/coin.png`, E75) | 금화가 붙은 블록 |
| `swipe_hand` | 첫 판에서 미는 방향을 보여 주는 손 (지금 `assets/ui/guide_hand.png`, 손끝 자리는 `swipe_hand_tip`) | 240×280 | 튜토리얼 판 위 |
| `player_texture` | 기본 플레이어 | 정사각형 | 캐릭터 이미지가 없는 캐릭터의 판 위 모습 |
| `mark_textures` | 판 위 표시: "키 추가"로 종류 번호 → 이미지 | 칸 크기 비율 (구역은 3×3칸) | 아래 번호표 |
| `ability_flash_texture` | 능력 발동 섬광 (화면 전체) | 세로 화면 비율 | 캐릭터 색으로 물들어 잠깐 보였다 사라진다 |
| `effect_background_texture` | 능력 지속 효과 배경 (판 뒤 화면 전체) | 세로 화면 비율, 흰색 계열 | 효과 색으로 물들어 은은하게·끝날 때 깜빡임 |

`mark_textures` 종류 번호 (BoardMark.Kind):
`0` 깃발(갈 곳) · `1` 깃발(준비됨) · `2` 다음 깃발 (셋 다 서빙 로봇의 테이블, 지금 `assets/ui/marks/table_*.png`) · `3` 탐험 구역(3×3) · `5` 불 번짐 예고 ·
`6` 퍼즐 모을 블록 · `7` 목표 가운데 · `8` 목표 빈 자리 · `9` 목표 채운 자리 · `10` 먼저 설 칸 · `11` 당길 블록 ·
`12` 화살표(**오른쪽을 향한 이미지** — 방향에 맞춰 돌린다). `4`(수선사·사진사의 길)는 선이라 이미지를 쓰지 않는다.

**블록 이미지와 능력**: 이미지에 색이 칠해져 있으므로, 능력이 블록 색을 바꾸는 동안(색약 "뒤섞임", 뱀파이어 "피의 시간",
레트로 "흑백")에는 **모든 블록이 원래 그림(색 + 문양)으로** 그려지고 효과가 끝나면 이미지로 돌아온다.
지금은 캐릭터 모습(2장)이 있는 판이라 이 규칙 대신 캐릭터의 `gray_blocks` · `alias_blocks` 이미지가 나온다. `block_textures`는 메뉴의 퍼즐 카드 · 족보 점에 쓴다.

## 2. 캐릭터

### 2.1 움직이는 모습 — `resources/skins/<id>.tres` (CharacterSkin, E65)

그림은 `assets/characters/<id>/`에 있고, 스킨 리소스가 묶는다. 스킨(코스튬)을 더할 때도 이 폴더와 리소스를 한 벌 더 만들면 된다.

| 칸 | 넣을 이미지 | 비고 |
|---|---|---|
| `idle` · `match_anim` · `ability` | 움직임 시트 (SpriteAnim: 이미지 + 프레임 수 + fps + 한 칸 크기 또는 `regions`) | 좌표는 칸 px(96), 원점은 발(칸 아래 가운데). `idle`은 왕복(`ping_pong`)이나 이어 돌기(`loops`, 회전초밥의 레일처럼 한쪽으로만 도는 것) |
| `idle_left` · `match_left` · `ability_left` | 왼쪽을 볼 때 (글씨가 뒤집히면 안 되는 캐릭터만) | 비면 오른쪽 시트를 뒤집음 |
| `body` | 평소 모습이 차지하는 범위 | 등급별 크기 한도(`BoardTheme.grade_looks`)에 맞춰 줄이는 기준. 기본·희귀는 칸 안, 신화는 양옆 30px · 위 70px까지 |
| `core` | 그중 몸통 범위 (손잡이 · 숟가락 · 굴뚝을 뺌) | 이 부분의 가운데가 칸 가운데에 온다 (E67). 몸통이 네모에 가깝고 칸을 채울수록 어느 칸인지 잘 보인다 |
| `blocks` | 재료 블록 4장 (색 ID 순서: 노랑 · 빨강 · 파랑 · 초록, 문양까지 그린 완성 이미지) | 정사각형 |
| `gray_blocks` / `alias_blocks` | 흑백 4장 / (원래 색, 보이는 색) → 이미지 | 추억의 도시락 / 반반 훠궈 · 불닭 불사조 |
| `dish` | 족보를 완성하면 나오는 요리 | |
| `max_scale` | 가장 크게 그릴 배율 | 네모난 캐릭터는 0.69 = 칸을 꽉 채움 |
| `effect` | 판 위 이펙트 (`scripts/effects/`의 하위 클래스) | 조각 그림은 `assets/effects/kitchen_bits.webp` 한 장 |

### 2.2 얼굴 — `resources/characters/<id>.tres` 의 `portrait` · `icon`

`portrait`는 32명 모두 들어 있다 (`assets/characters/<id>/portrait.webp`). `icon`은 게임 화면 캐릭터 줄에만 다른 그림을 쓰고 싶을 때 넣고, 비어 있으면 portrait. 둘 다 없으면 이름 첫 글자.

캐릭터마다 한 장 (정사각형 권장). 게임 화면 캐릭터 줄 아이콘, 아래 줄 블록, 메인 시작 칸, 캐릭터 정보, 뽑기 결과 카드, 상점 카드에 쓰인다 (블록 그림은 `CharacterBlockView` 하나).
이미지가 있으면 채움색 대신 이미지, 테두리(등급 색 등)는 그대로. 얻기 전 히든 캐릭터는 계속 가려진다.
id는 기획서 5.2장 표 (`clock` = 전자레인지 등).

직접 그린 캐릭터 8명(회전초밥 · 초콜릿 상자 · 벽돌 화덕 · 파스타 기계 · 추억의 도시락 · 에스프레소 머신 · 음료 자판기 · 서빙 로봇)의 움직임 · 초상화 · 요리는 `docs/character_drafts/source/`의 스크립트로 다시 만든다 (`make_sheets.py [id …]` → `make_stills.py` → `godot --import`).

## 3. 화면 공통 — `resources/ui_assets.tres`

| 칸 | 쓰이는 곳 |
|---|---|
| `logo` | 인트로 로고 (900×390 영역, 비율 유지). 비면 색 칸 + "Appetiles" 글자. 지금 로고는 최종 디자인이 오기 전의 임시 그림 |
| `coin_icon` / `diamond_icon` | 위 줄 지갑, 게임 HUD의 코인 — "●" "◆" 글자 대신 (글자 크기 정사각형) |
| `shop_icon` · `characters_icon` · `achievements_icon` · `puzzle_icon` | 아래 줄 버튼 그림 (글자는 아래에 그대로) |
| `options_icon` | 위 줄의 설정 톱니바퀴 (66×66, 비면 코드로 그린 톱니바퀴) |
| `clock_face` | 튜토리얼 설명 칸의 시계 (바늘은 코드가 그린다, 240×240) |
| `guide_hand` | 첫 안내에서 누를 버튼을 가리키는 손 (손끝이 위 가운데에서 살짝 왼쪽, 240×280) |
| `swipe_hint` | 메인의 밀어서 시작 안내 (가로로 넓게, 96 높이) |
| `close_icon` | 창 닫기 × |
| `download_icon` | 업적 "모두 받기" 버튼의 화살표 |
| `lock_icon` | 잠긴 퍼즐 카드 · 잠긴 아래 줄 버튼의 자물쇠 |
| `bg_*` · `stage_*` | 화면 배경, 무대와 받침 (`assets/ui/bg/`) |
| `box` · `box_inside` · `box_glow` | 뽑기 택배 상자의 겉, 열린 안쪽, 빛 (`assets/ui/box/`) |
| `box_brand` | 상자 송장의 제목 (로고를 줄인 그림, 로고가 바뀌면 `assets/ui/box/brand.png`도 같이) |
| `cutter` · `box_arrow` | 커터, 위로 밀기 화살표 |
| `star_on` · `star_off` | 퍼즐 별점, 기록만 하는 업적의 별 (둘 다 넣어야 바뀐다) |

씬에서는 `UiImage` 노드가 `slot` 이름으로 이 칸을 읽고, 이미지가 있으면 글자(`fallback`)를 숨긴다. 새 자리는 `UiAssets`에 칸 하나 + 씬에 `UiImage` 하나로 늘린다.

설문에서 쓰는 그림은 `assets/survey/`에 있다: 눌러서 답하는 화면(`play.png` · `board.png`), 족보 카드 `card_*.png`, 미는 방향 `swipe_*.png`, 퍼즐 `puzzle.png`. 게임 화면을 찍은 것이라 디자인이 바뀌면 `smoke_survey_pictures.gd shoot`으로 다시 찍는다.

충전 탭의 묶음 그림은 `resources/store.tres`의 묶음마다 `icon` (240×180, `assets/ui/packs/`, SVG 원본은 `docs/character_drafts/charge/`). 비면 재화 아이콘.

버튼·설명 문장 안의 ◆ (예: 상점 카드 "◆ 80")는 글자 그대로다.

## 4. 판넬 · 버튼 모양 — `resources/ui_theme_spec.tres` 의 styles

1. `styles` 목록에서 바꿀 모양을 연다. 단추: `Button` 기본(흰색), `HotButton` 주 행동(빨강), `SlateButton` 취소 · 닫기, `SkyButton` 받기, `DoneButton` 다 됨(초록),
   `AccentButton` 노랑, `ChoiceButton` · `TabLeftButton` · `TabRightButton` · `ChipButton` 고르는 버튼, `KeyButton` 일시정지, `PillButton` 알약 (이미지는 `assets/ui/button_*.png`).
   창과 판넬: `WindowPanel` · `PopupWindowPanel` 창, `TitleStripPanel` 노란 제목 띠, `PaperCardPanel` 종이 카드, `CaptionPanel` · `TaskPanel` 설명 칸,
   `HeaderPanel` · `DockPanel` 위 · 아래 줄, `NavShopTile` … `NavPuzzleTile` 솟은 버튼의 색 타일, `ShopCardPanel` 상점 카드, `TicketRowPanel` 선택권 줄,
   `AchievementRowPanel` · `AchievementClaimPanel` 업적 줄(보통 · 받을 수 있음), `LevelRowPanel` · `LevelClaimRowPanel` · `LevelDoneRowPanel` 레벨 줄, `BannerPanel` 능력 배너,
   `PlayInfoPanel` · `PaperPanel` · `InkPanel` · `CharacterRowPanel` · `HintPanel` 게임 화면.
2. `texture`에 판넬 이미지, `texture_margins`에 **늘어나지 않는 가장자리 폭**(왼쪽·위·오른쪽·아래 px, 9분할)을 넣는다.
3. 테마를 다시 만든다:
   `godot --headless --path . -s tools/build_ui_theme.gd`
   (`resources/ui_theme.tres`는 이 도구가 만드는 파일이라 직접 고치지 않는다.)

이미지 판넬이 되면 그 모양의 토큰 색은 쓰지 않는다. 배너의 테두리 색(캐릭터 색)도 단색 모양일 때만 바뀐다.

## 5. 이미 있던 자리 (코드 수정 없음)

| 에셋 | 넣는 곳 |
|---|---|
| 효과음 | `scenes/sfx_player.tscn` → `sounds`에 ID별 오디오 |
| 폰트 | `resources/ui_theme_spec.tres`의 Default Font → 테마 다시 만들기 (`assets/fonts/README.md`) |
| 화면 색 | `resources/design_tokens.tres` → 테마 다시 만들기 |
| 앱 아이콘 | `assets/ui/app_icon.png`(프로젝트 · 웹) · `app_icon_192.png`(Android) · `app_icon_fg_432.png` + `app_icon_bg_432.png`(Android 적응형). iOS는 `export_presets.cfg`의 아이콘 칸이 비어 있음. `icon.svg`는 테스트용 더미 |

매치 파편은 지금 이미지 자리가 없다: `BurstEffect`가 HTML 파편을 코드로 그린다 (E32).

## 확인

`powershell -ExecutionPolicy Bypass -File tests/smoke/run_smoke.ps1 -Only smoke_art` — 모든 자리에 임시 이미지를 넣어
화면마다 찍는다 (`user://smoke_shots/smoke_art_*.png`). 실제 이미지를 넣은 뒤 전체 스모크로 배치가 깨지지 않는지 본다.

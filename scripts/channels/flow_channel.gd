class_name FlowChannel
extends Node
## 게임 흐름용 이벤트 채널: 상태 전환, 0초 도달, 결과, 판 시작 시 옵션, 메뉴로 나가기.
## 오버레이(일시정지·결과), 입력, 보드·HUD 연출, 씬 전환이 구독한다 (연결은 main.tscn에 명시).

signal state_changed(state: GameFlow.GameState)
## 새 판이 깔렸다 (첫 이동 전, 튜토리얼이 시작되기 전).
signal run_started(info: RunInfo)
## 남은 시간이 0이 됐다 (부활 확인·결과 전에 한 번).
signal time_up
## RESULT 진입 시 최종 점수, (갱신 후) 최고 점수, 판에서 주운 코인.
signal result_ready(score: int, best: int, is_new_best: bool, coins: int)
## RESULT 진입 시 이 판 캐릭터와 (갱신 후) 그 캐릭터 최고 점수 (E38).
signal character_best_ready(character: CharacterData, best: int)
## RESULT 진입 시 판 끝 정산(레벨·경험치)과 정산 전·후 보유 코인 (결과 화면이 차오르게 보여 준다).
signal rewards_ready(rewards: RunRewards.Result, coins_before: int, coins_after: int)
## RESULT 진입 시 쓸 수 있는 경험치 2배 충전 수 (E44).
signal exp_boost_ready(charges: int)
## 결과 화면에서 경험치 2배를 썼다: 한 번 더 얻은 경험치의 정산(바 구간)과 남은 충전 수.
signal exp_boost_applied(bonus: RunRewards.Result, charges_left: int)
## RESULT 진입 시 이번 판에 달성한 업적 [이름, 보상] (rewards_ready 다음, 없으면 빈 목록).
signal achievements_ready(lines: Array[PackedStringArray])
## REVIVE 진입 시 부활 제안: 점수, 비용(다이아), 가진 다이아, 부활하면 남는 시간.
signal revive_offered(score: int, cost: int, diamonds: int, seconds: float, ads_ready: bool)
## 부활 확인의 버튼이 눌리기 시작한다 (제안이 뜨고 revive_ready_time초 뒤, E75).
signal revive_ready
## REVIVE 동안 매 프레임: 남은 결정 시간 비율 (1 → 0).
signal revive_countdown(ratio: float)
## 부활 광고를 연다. seconds = 끝까지 본 것으로 치는 시간.
signal revive_ad_started(seconds: float)
## 게임 화면 시작 시 옵션의 효과 줄이기 (흔들림·파편·떠오르는 숫자 끔).
signal reduce_motion_ready(enabled: bool)
## 일시정지에서 메뉴로 나가기로 판을 포기함 (점수 미반영).
signal quit_to_menu
## 체험 판을 마치고 연 화면으로 돌아가려 한다 (back_to_characters · back_to_shop보다 먼저). 기록은 이 신호를 듣는다.
signal trial_leaving
## 체험 판을 마치고 캐릭터 화면으로.
signal back_to_characters
## 상점에서 연 체험 판을 마치고 상점으로.
signal back_to_shop
## 규칙 튜토리얼이 끝났다 (실전 판으로 다시 연다).
signal tutorial_finished
## RESULT 진입 시 튜토리얼 흐름이 메뉴로 이끄는지 (첫 실전 판 뒤: 다시 하기 숨김).
signal result_guided(menu_only: bool)

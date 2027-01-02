class_name OptionsMenu
extends Control
## 설정 창 (기획서 8.1장, E61): 위 줄의 톱니바퀴로 열고 ×를 누르면 연 화면으로 돌아간다. 한 페이지에 마스터 볼륨·효과 줄이기(QuickOptions, 일시정지 화면과 같은 부품),
## 튜토리얼 다시 보기, 진행 초기화, 디버그.
## - 진행 초기화: 누르면 확인창(ConfirmDialog, 피그마 "진행 초기화 확인", E71)으로 묻고, 받아들이면 설정만 남기고 진행을 지운 뒤 progress_reset (메뉴로).

## 진행을 초기화했다 (씬에서 메뉴로 가는 SceneNavigator에 연결).
signal progress_reset
## 규칙 튜토리얼을 다시 본다 (씬에서 게임 씬으로 가는 SceneNavigator에 연결).
signal tutorial_replay_requested

## ×가 돌아갈 화면 (위 줄이 적는다, 비면 메인).
static var return_scene: String = ""

const RESET_QUESTION: String = "진행 상황을 초기화할까요?"
const RESET_DETAIL: String = "지금까지의 기록과 보상이 사라져요"
const RESET_ACCEPT: String = "초기화"

## 저장 파일. 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
@export var save_path: String = ""

@onready var _quick: QuickOptions = %QuickOptions
@onready var _confirm: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	_quick.save_path = save_path
	_quick.reload()
	_show_build()
	if not OptionsMenu.return_scene.is_empty():
		(%CloseNavigator as SceneNavigator).target_scene = OptionsMenu.return_scene


## 기록을 모으는 앱이면 테스터 번호를(팀이 "몇 번이세요?"라고 물을 때 읽어 줄 것), 만들 때 빌드 이름을 적은 앱이면
## 빌드를 보인다(기기에 옛 판이 남아 있는지 확인용).
func _show_build() -> void:
	var parts: PackedStringArray = PackedStringArray()
	if Records.is_on():
		parts.append("테스터 번호 %s" % Records.me().tester)
	var build: String = str(ProjectSettings.get_setting("application/config/version", ""))
	if not build.is_empty():
		parts.append("빌드 %s" % build)
	var label: Label = %BuildLabel as Label
	label.text = "   ".join(parts)
	label.visible = not parts.is_empty()


func _on_reset_button_pressed() -> void:
	_confirm.ask(RESET_QUESTION, RESET_ACCEPT, RESET_DETAIL, true)


## 확인창에서 초기화를 골랐다 (options.tscn에서 연결).
func _on_reset_accepted() -> void:
	_quick.save_pending()
	Records.event("진행 초기화")
	SaveData.reset_progress(save_path)
	Records.note_level(ProgressStore.new(save_path).level)
	progress_reset.emit()


func master_volume() -> int:
	return _quick.master_volume()


func reduce_motion() -> bool:
	return _quick.reduce_motion()


## 규칙 튜토리얼 다시 보기: 다음 게임 씬을 튜토리얼 판으로 연다 (기록·보상 없음, 끝나면 메뉴로).
func _on_tutorial_button_pressed() -> void:
	_quick.save_pending()
	Records.event("튜토리얼 다시 보기")
	PlayRequest.replay_tutorial = true
	tutorial_replay_requested.emit()

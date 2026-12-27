class_name SkillPreview
extends Control
## 캐릭터 정보의 능력 미리보기 (기획서 8.1장, E65): 무대 위에 작은 판을 펴고 캐릭터가 혼자 매치하며 능력 이펙트를 보여 준다.
## 판과 이펙트는 본게임 BoardView 그대로, 두는 손은 SkillDemoPlayer. 끝나거나 화면을 떠나면 접는다.

signal started
signal finished
## 효과 줄이기 설정 (판 연출에 전달).
signal reduce_motion_ready(enabled: bool)

@export var book: SkillDemoBook
@export var config: GameConfig
@export var theme_data: BoardTheme
## 판이 펴지고 접히는 시간(초).
@export var fade_time: float = 0.18

var _player: SkillDemoPlayer
var _outro: float = 0.0
var _tween: Tween

@onready var _board_channel: BoardChannel = %BoardChannel
@onready var _hud_channel: HudChannel = %HudChannel


func _ready() -> void:
	visible = false
	set_process(false)


func is_playing() -> bool:
	return _player != null


## 지금 두고 있는 판 (테스트/디버그용, 없으면 null).
func session() -> GameSession:
	return _player.session if _player != null else null


func play(character: CharacterData) -> void:
	stop()
	_player = SkillDemoPlayer.new(character, book, config)
	_outro = book.outro_time
	visible = true
	set_process(true)
	reduce_motion_ready.emit(OptionsStore.new().reduce_motion)
	_board_channel.bind(_player.session, character)
	_hud_channel.bind(_player.session, character)
	modulate.a = 0.0
	_fade_to(1.0)
	started.emit()


## 바로 접는다.
func stop() -> void:
	if _player == null:
		return
	_player = null
	visible = false
	set_process(false)
	theme_data.skin = null
	finished.emit()


func _process(delta: float) -> void:
	_player.advance(minf(delta, config.max_frame_delta))
	if not _player.is_done():
		return
	_outro -= delta
	if _outro <= 0.0:
		set_process(false)
		_fade_to(0.0).tween_callback(stop)


func _fade_to(alpha: float) -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", alpha, fade_time)
	return _tween


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		stop()

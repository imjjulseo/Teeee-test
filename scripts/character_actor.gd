class_name CharacterActor
extends Node2D
## 움직이는 캐릭터 그림 (CharacterSkin). 원점은 발(칸 아래 가운데)이다.
## 평소 움직임을 돌리다가 매치 · 능력 움직임을 한 번 하고 돌아온다. 능력 움직임 중에는 매치 움직임이 끼어들지 않는다.

enum Pose { IDLE, MATCH, ABILITY }

var skin: CharacterSkin
## 칸에서 잠깐 떨어져 서 있는 거리 (빙수 정빙기가 길 끝에 가 있을 때). 자리는 그대로고 그림만 옮긴다.
var shift: Vector2 = Vector2.ZERO:
	set(value):
		if shift != value:
			position += value - shift
			shift = value

var _pose: Pose = Pose.IDLE
var _time: float = 0.0
var _left: bool = false
var _size: float = 1.0
var _centering: Vector2 = Vector2.ZERO

@onready var _sprite: Sprite2D = $Sprite


func _process(delta: float) -> void:
	if skin == null:
		return
	_time += delta
	var frame: int = _anim().frame_at(_time)
	if frame < 0:
		_start(Pose.IDLE)
	else:
		_show(frame)


## 이 모습으로 그린다. size = 그림 배율 (CharacterSkin.fit_scale), centering = 몸통을 칸 가운데로 옮기는 거리. null이면 숨는다.
func wear(p_skin: CharacterSkin, size: float = 1.0, centering: Vector2 = Vector2.ZERO) -> void:
	visible = p_skin != null
	set_process(visible)
	if skin == p_skin and is_equal_approx(_size, size) and _centering.is_equal_approx(centering):
		return
	skin = p_skin
	_size = size
	_centering = centering
	_left = false
	_apply_scale()
	if skin != null:
		_start(Pose.IDLE)


func play_match() -> void:
	if skin != null and _pose != Pose.ABILITY:
		_start(Pose.MATCH)


func play_ability() -> void:
	if skin != null:
		_start(Pose.ABILITY)


## 지금 움직임 (테스트/디버그용).
func pose() -> Pose:
	return _pose


## 움직이는 쪽을 본다 (앞뒤가 있는 캐릭터만). dir_x가 0이면 그대로.
func face(dir_x: int) -> void:
	if skin == null or not skin.faces_move or dir_x == 0:
		return
	_left = dir_x < 0
	_apply_scale()


## 칸 바닥에서 머리까지의 높이 (칸 px).
func height() -> float:
	return -skin.body.position.y * _size - _centering.y if skin != null else 0.0


## 지금 화면에 그린 자리 (부모 좌표). 칸 밖으로 나가는지 검사할 때 쓴다.
func body_rect() -> Rect2:
	return _placed(skin.body) if skin != null else Rect2()


## 몸통(손잡이 등을 뺀 부분)을 그린 자리 (부모 좌표).
func core_rect() -> Rect2:
	return _placed(skin.core if skin.core.has_area() else skin.body) if skin != null else Rect2()


func _placed(area: Rect2) -> Rect2:
	return Rect2(position + _centering + area.position * _size, area.size * _size)


func _start(pose_id: Pose) -> void:
	_pose = pose_id
	_time = 0.0
	_show(0)


func _anim() -> SpriteAnim:
	match _pose:
		Pose.MATCH:
			return skin.match_left if _left and skin.match_left != null else skin.match_anim
		Pose.ABILITY:
			return skin.ability_left if _left and skin.ability_left != null else skin.ability
	return skin.idle_left if _left and skin.idle_left != null else skin.idle


func _show(frame: int) -> void:
	var anim: SpriteAnim = _anim()
	_sprite.texture = anim.texture
	_sprite.region_rect = anim.region(frame)
	_sprite.scale = Vector2.ONE * anim.pixel_scale
	_sprite.position = anim.origin(frame) + _centering / _size


func _apply_scale() -> void:
	scale = Vector2(-_size if _left else _size, _size)

class_name CharacterShow
extends Control
## 캐릭터 정보의 무대에 서는 움직이는 캐릭터 (기획서 8.1장, E72): 누르면 둘레에 나타난 재료 블록 넷을 받아먹고,
## 가끔은 이어서 능력 움직임이나 족보를 완성했을 때의 요리를 보여 준다. 판과 규칙은 없고 캐릭터만 나온다.
## 그림이 커서 처음 누를 때 읽는다. 그 전에는 무대의 멈춘 그림(CharacterBlockView)이 보이고, 그 자리 · 크기에 맞춰 선다.

## 무대에 서거나(움직이는 캐릭터가 멈춘 그림을 대신한다) 내려왔을 때.
signal appeared
signal vanished

## 블록을 받아먹은 뒤 이어서 보여 주는 것.
enum Encore { NONE, ABILITY, RECIPE }

## 멈춘 그림에서 캐릭터가 차지하는 비율 (portrait는 긴 쪽이 이만큼 차게 만들었다).
const STILL_FILL: float = 0.945

@export var theme_data: BoardTheme
## 멈춘 그림: 이 가운데에 같은 크기로 선다.
@export var still: Control
@export_group("Encore")
## 이어서 무언가를 보여 줄 확률과, 그중 능력 움직임일 확률 (나머지는 족보 완성).
@export_range(0.0, 1.0) var encore_chance: float = 0.5
@export_range(0.0, 1.0) var ability_share: float = 0.5
## 족보 완성 때 나오는 요리 수의 범위 (족보 칸 수와 같다).
@export var dish_count: Vector2i = Vector2i(2, 4)
@export_group("Layout")
## 보여 주는 동안 캐릭터가 작아지는 배율 (둘레에 블록이 들어갈 자리).
@export var show_ratio: float = 0.72
## 블록이 놓이는 거리와 크기 (캐릭터의 긴 쪽 길이에 대한 비율).
@export var block_reach: float = 0.66
@export var block_side: float = 0.27
@export_group("Pace")
## 물러서는 시간, 블록이 튀어나오는 시간, 먹기 전에 보여 주는 시간, 먹히는 시간, 다 보여 준 뒤 쉬는 시간(초).
@export var step_back_time: float = 0.14
@export var pop_time: float = 0.18
@export var look_time: float = 0.22
@export var eat_time: float = 0.24
@export var rest_time: float = 0.25

## 화면용 난수 (게임 seed와 무관).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _skin: CharacterSkin
var _tween: Tween
var _encore: Encore = Encore.NONE
## 캐릭터 배율(칸 px)과 몸통의 긴 쪽 길이 · 가운데 (칸 가운데 기준).
var _fit: float = 1.0
var _length: float = 1.0
var _middle: Vector2 = Vector2.ZERO
var _ratio: float = 1.0

@onready var _stand: Node2D = %Stand
@onready var _actor: CharacterActor = %Actor
@onready var _fx: BoardFx = %Fx
@onready var _dishes: Node2D = %Dishes
@onready var _blocks: Array[Sprite2D] = [%BlockUp, %BlockRight, %BlockDown, %BlockLeft]


func _ready() -> void:
	rng.randomize()
	_fx.actor_at = func() -> CharacterActor: return _actor if _actor.skin != null else null
	_leave()


## 무대에 서 있는지 (다 보여 준 뒤에도 서서 숨 쉰다).
func is_on_stage() -> bool:
	return _skin != null


## 지금 보여 주는 중인지. 그동안 다시 눌러도 끝까지 보여 준다.
func is_playing() -> bool:
	return _tween != null and _tween.is_running()


## 지금 캐릭터의 움직임과 떠 있는 요리 줄 수 (테스트/디버그용).
func pose() -> CharacterActor.Pose:
	return _actor.pose()


func dish_rows() -> int:
	return _dishes.get_child_count()


## 이번에 이어서 보여 준(보여 줄) 것.
func encore() -> Encore:
	return _encore


## 이어서 보여 줄 것을 뽑는다. 능력이 없으면 능력 움직임은 나오지 않는다.
func draw_encore(has_ability: bool) -> Encore:
	if rng.randf() >= encore_chance:
		return Encore.NONE
	return Encore.ABILITY if has_ability and rng.randf() < ability_share else Encore.RECIPE


## 블록 넷을 받아먹는다. 효과 줄이기면 아무것도 하지 않는다.
func play(character: CharacterData) -> void:
	if is_playing() or OptionsStore.new().reduce_motion:
		return
	if _skin == null and not _enter(character):
		return
	_encore = draw_encore(character.has_ability())
	var color: int = rng.randi_range(0, _skin.blocks.size() - 1)
	_tween = create_tween()
	_tween.tween_method(_place, _ratio, show_ratio, step_back_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_lay_blocks.bind(_skin.block_art(color)))
	_tween.tween_interval(pop_time + look_time)
	_tween.tween_callback(_eat_blocks.bind(color))
	_tween.tween_interval(eat_time)
	_tween.tween_callback(_perform_encore)
	_tween.tween_interval(_encore_time())
	_tween.tween_method(_place, show_ratio, 1.0, step_back_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## 바로 내려온다 (다른 캐릭터로 넘기거나 화면을 떠날 때).
func stop() -> void:
	if not is_on_stage():
		return
	if _tween != null:
		_tween.kill()
	_leave()
	vanished.emit()


func _enter(character: CharacterData) -> bool:
	_skin = character.load_skin()
	if _skin == null:
		return false
	var look: GradeLook = theme_data.grade_look(character.grade)
	var cell: float = theme_data.cell_size
	var centering: Vector2 = _skin.centering(cell, theme_data.actor_foot, look)
	_fit = _skin.fit_scale(cell, theme_data.actor_foot, look)
	_length = maxf(_skin.body.size.x, _skin.body.size.y) * _fit
	_actor.position = Vector2(0.0, cell / 2.0 + theme_data.actor_foot)
	_actor.wear(_skin, _fit, centering)
	_middle = _actor.position + centering + _skin.body.get_center() * _fit
	_fx.setup(_skin, look)
	_place(1.0)
	visible = true
	appeared.emit()
	return true


func _leave() -> void:
	_tween = null
	_skin = null
	visible = false
	_actor.wear(null)
	_fx.setup(null, null)
	for block: Sprite2D in _blocks:
		block.visible = false
	for dish: Node in _dishes.get_children():
		dish.queue_free()


## 멈춘 그림의 ratio배 크기로, 몸통 가운데가 그 그림의 가운데에 오게 세운다.
func _place(ratio: float) -> void:
	_ratio = ratio
	var side: float = minf(still.size.x, still.size.y) * STILL_FILL
	_stand.scale = Vector2.ONE * side * ratio / _length
	_stand.position = still.position + still.size / 2.0 - _middle * _stand.scale


## 위 · 오른쪽 · 아래 · 왼쪽 (_blocks 순서).
func _block_centers() -> PackedVector2Array:
	var centers: PackedVector2Array = PackedVector2Array()
	for dir: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		centers.append(_middle + dir * _length * block_reach)
	return centers


func _lay_blocks(texture: Texture2D) -> void:
	var centers: PackedVector2Array = _block_centers()
	var full: Vector2 = Vector2.ONE * _length * block_side / texture.get_width()
	var pop: Tween = create_tween().set_parallel()
	for i: int in _blocks.size():
		_blocks[i].texture = texture
		_blocks[i].position = centers[i]
		_blocks[i].scale = full * 0.2
		_blocks[i].visible = true
		pop.tween_property(_blocks[i], "scale", full, pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _eat_blocks(color: int) -> void:
	for block: Sprite2D in _blocks:
		block.visible = false
	_fx.swallow_from(_block_centers(), _length * block_side, _skin.block_art(color), theme_data.color_for(color), eat_time)


func _perform_encore() -> void:
	match _encore:
		Encore.ABILITY:
			_fx.show_off()
		Encore.RECIPE:
			_serve(rng.randi_range(dish_count.x, dish_count.y))
			if _fx.effect != null and _fx.effect.cue_on_recipe:
				_fx.show_off()


## 요리를 머리 위로 count개 (판에서와 같은 연출, 무대에 맞게 _dishes의 배율로 작게).
func _serve(count: int) -> void:
	var line: DishServe = DishServe.new()
	_dishes.add_child(line)
	var head: float = _actor.position.y - _actor.height()
	line.serve(_skin.dish, count, _middle / _dishes.scale, (head - theme_data.dish_rise) / _dishes.scale.y, 0.0, theme_data)
	line.z_index = 0  # 팝업(z 2) 위로 올라오지 않게


func _encore_time() -> float:
	var match_left: float = _skin.match_anim.duration() - eat_time
	match _encore:
		Encore.ABILITY:
			return _skin.ability.duration() + rest_time
		Encore.RECIPE:
			return theme_data.dish_hold + rest_time
	return maxf(match_left, 0.0)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree() and is_node_ready():
		stop()

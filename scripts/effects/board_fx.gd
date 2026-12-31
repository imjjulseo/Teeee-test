class_name BoardFx
extends Node2D
## 판 위 캐릭터 이펙트 (주방 컨셉, E65). BoardView의 칸들과 같은 좌표(칸 px)에 놓이고, 캐릭터마다 다른 모습은 CharacterEffect가 정한다.
## 이 노드는 재료(조각 FxBits, 칸 움직임 CellMotions, 늦게 부르기)와 등급별 화려함(GradeLook)만 맡는다. 게임 상태는 읽기만 한다.
## 뒤쪽 그림은 이 노드가, 캐릭터보다 앞에 오는 그림은 자식 Front가 그린다.

@export var theme_data: BoardTheme
## 조각 그림을 모은 한 장 (FxBits.Kind 순서).
@export var atlas: Texture2D

## 판과 능력 (읽기 전용). 능력이 없으면 null.
var board: Board
var ability: Ability
var effect: CharacterEffect
var look: GradeLook
## 칸 좌표 → CellView, 지금 플레이어의 CharacterActor (BoardView가 준다).
var view_at: Callable
var actor_at: Callable
## 효과 줄이기: 조각 · 칸 움직임을 만들지 않는다 (남은 시간 테두리, 길처럼 알려 주는 그림은 그대로).
var calm: bool = false
## 이펙트가 쓰는 시간(초)과 화면용 난수 (판 seed와 무관).
var time: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _bits: FxBits = FxBits.new()
var _motions: CellMotions = CellMotions.new()
## [남은 시간, 부를 것]
var _late: Array[Array] = []
## 같은 프레임에 이어 터진 블록의 순서 (폭파범처럼 한 칸씩 알려 주는 능력).
var _blast_frame: int = -1
var _blast_order: int = 0

@onready var _front: Node2D = $Front


func _ready() -> void:
	rng.randomize()
	_bits.atlas = atlas
	_front.draw.connect(_draw_front)


## 캐릭터가 정해졌다. skin이 없으면 이펙트도 없다.
func setup(skin: CharacterSkin, p_look: GradeLook) -> void:
	effect = skin.effect.duplicate() as CharacterEffect if skin != null and skin.effect != null else null
	look = p_look
	clear()


## 새 판 (또는 판을 통째로 바꿈). 떠 있던 조각은 치운다.
func clear() -> void:
	settle()
	_bits.clear()
	_late.clear()
	if effect != null:
		effect.reset()


## 칸들을 제자리로 (움직임이 겹치기 전에).
func settle() -> void:
	_motions.settle()


func _process(delta: float) -> void:
	time += delta
	for i: int in range(_late.size() - 1, -1, -1):
		_late[i][0] -= delta
		if _late[i][0] <= 0.0:
			var what: Callable = _late[i][1]
			_late.remove_at(i)
			if what.is_valid():
				what.call()
	_bits.advance(delta)
	_motions.advance(delta)
	if _follows():
		effect.follow(self, delta)
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	if _follows():
		effect.draw_back(self)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_bits.draw(self, false)


func _draw_front() -> void:
	_bits.draw(_front, true)
	if _follows():
		effect.draw_front(self, _front)
		_front.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _follows() -> bool:
	return effect != null and board != null and ability != null


# --- 사건 (BoardView가 부른다) ----------------------------------------------------

## 캐릭터가 있어서 이펙트를 그리는지. 없으면 BoardView의 기본 연출을 쓴다.
func active() -> bool:
	return effect != null


## 능력 움직임 + 능력 이펙트. from = 바로 앞 이동을 시작한 칸.
func perform(from: Vector2i) -> void:
	if calm or actor() == null:
		return
	actor().play_ability()
	if ability != null:
		effect.on_ability(self, from)


## 판 없이 캐릭터만 서 있을 때의 능력 움직임 (캐릭터 화면, E72). 판을 읽는 연출은 빼고 캐릭터 자리에서 터지는 것만 보인다.
func show_off() -> void:
	if calm or effect == null or actor() == null:
		return
	actor().play_ability()
	effect.play_bursts(self)


## 이 지표가 오르면 능력 움직임을 하는 캐릭터인지 (상시형).
func is_cue(metric: StringName) -> bool:
	return effect != null and effect.cue_metrics.has(metric)


func moved(from: Vector2i, to: Vector2i) -> void:
	if not calm and _follows():
		effect.on_moved(self, from, to)


## 매치한 블록들을 캐릭터가 받아먹는다.
func swallow(cells: Array[Vector2i], texture: Texture2D, color: Color, life: float) -> void:
	var centers: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in cells:
		centers.append(at(cell))
	swallow_from(centers, theme_data.cell_size, texture, color, life)


## 칸이 아닌 자리(centers)에 놓인 한 변 side짜리 블록들을 받아먹는다.
func swallow_from(centers: PackedVector2Array, side: float, texture: Texture2D, color: Color, life: float) -> void:
	if calm:
		return
	var mouth: Vector2 = here() - Vector2(0.0, theme_data.eat_height)
	for center: Vector2 in centers:
		_eat(center, side, texture, mouth, life)
		_crumbs(center, color, side / theme_data.cell_size)
	if actor() != null:
		actor().play_match()


## 능력이 블록을 터뜨렸다.
func blast(cells: Array[Vector2i], texture: Texture2D, color: Color) -> void:
	if calm:
		return
	if _blast_frame != Engine.get_process_frames():
		_blast_frame = Engine.get_process_frames()
		_blast_order = 0
	for cell: Vector2i in cells:
		effect.on_block_blasted(self, cell, texture, color, _blast_order)
		_blast_order += 1


## 능력이 블록을 바꿨다. redraw(칸)는 새 모습으로 바꾸는 때를 이펙트가 정한다.
func change(cells: Array[Vector2i], redraw: Callable) -> void:
	if calm or not _follows():
		for cell: Vector2i in cells:
			redraw.call(cell)
			pop(cell)
		return
	effect.on_cells_changed(self, cells, redraw)


func grow(cells: Array[Vector2i]) -> void:
	if not calm and _follows():
		effect.on_cells_grown(self, cells)


## 캐릭터에서 가까운 칸부터 물결처럼 새 모습으로 바꾼다 (색약 · 레트로). redraw(칸)는 그 칸을 바꾼다.
func wave(cells: Array[Vector2i], redraw: Callable) -> void:
	for cell: Vector2i in cells:
		later(roundf(Vector2(cell - board.player_pos).length()) * theme_data.style_wave_delay, redraw.bind(cell))


## 완성한 족보마다 칸 수만큼 요리가 나온다.
func serve(dish: Texture2D, completed: Array[RecipeSet.Recipe]) -> void:
	if calm or dish == null or actor() == null:
		return
	var tall: float = actor().height()
	var foot: Vector2 = at(board.player_pos) + Vector2(0.0, theme_data.cell_size / 2.0)
	for row: int in completed.size():
		var line: DishServe = DishServe.new()
		add_child(line)
		line.serve(dish, completed[row].colors.size(), foot - Vector2(0.0, tall * 0.6),
			foot.y - tall - theme_data.dish_rise - row * theme_data.dish_row_gap, extent(), theme_data, row * 0.08)


# --- 자리 ---------------------------------------------------------------------

func step() -> float:
	return theme_data.cell_size + theme_data.cell_gap


## 칸 가운데.
func at(cell: Vector2i) -> Vector2:
	return Vector2(cell) * step() + Vector2.ONE * theme_data.cell_size / 2.0


## 플레이어 칸 가운데.
func here() -> Vector2:
	return at(board.player_pos) if board != null else Vector2.ZERO


## 판 가로 · 세로 크기와 가운데.
func extent() -> float:
	return board.size * step() - theme_data.cell_gap if board != null else 0.0


func middle() -> Vector2:
	return Vector2.ONE * extent() / 2.0


func actor() -> CharacterActor:
	return actor_at.call() as CharacterActor if actor_at.is_valid() else null


# --- 재료 (CharacterEffect가 쓴다) ----------------------------------------------

## 조각 하나. 크기는 size_from → size_to, delay초 뒤에 나타난다.
func bit(kind: FxBits.Kind, from: Vector2, life: float, size_from: float, size_to: float, color: Color = Color.WHITE,
		delay: float = 0.0, front: bool = false) -> FxBits.Bit:
	var b: FxBits.Bit = FxBits.Bit.new()
	b.kind = kind
	b.from = from
	b.life = life
	b.size_from = size_from
	b.size_to = size_to
	b.color = color
	b.age = -delay
	b.front = front
	return b if calm else _bits.add(b)


## 사방으로 튀는 조각들. 개수 · 크기 · 속도에 등급별 화려함이 걸린다. up = 위로 쏠리는 정도.
func toss(kind: FxBits.Kind, from: Vector2, count: int, speed: float, size: float, color: Color = Color.WHITE, life: float = 0.6,
		gravity: float = 900.0, up: float = 0.4, front: bool = true, delay: float = 0.0) -> void:
	var amount: int = maxi(1, roundi(count * _amount()))
	for i: int in amount:
		var angle: float = TAU * (i + rng.randf()) / amount
		var side: float = size * lerpf(1.0, _size(), 0.5)
		var b: FxBits.Bit = bit(kind, from, life * rng.randf_range(0.75, 1.15), side * rng.randf_range(0.8, 1.15), side * 0.55, color, delay, front)
		b.velocity = Vector2(cos(angle), sin(angle) - up) * speed * _size() * rng.randf_range(0.6, 1.1)
		b.gravity = gravity
		b.spin = rng.randf_range(-5.0, 5.0)


## from에서 to로 날아가는 조각 하나 (lift만큼 솟는다).
func fly(kind: FxBits.Kind, from: Vector2, to: Vector2, life: float, size: float, lift: float, color: Color = Color.WHITE,
		delay: float = 0.0) -> FxBits.Bit:
	var b: FxBits.Bit = bit(kind, from, life, size, size, color, delay, true)
	b.to = to
	b.lift = lift
	b.fade = 0.95
	return b


## 퍼지는 고리. 크기에 등급별 화려함이 걸린다.
func ring(center: Vector2, size: float, color: Color, life: float = 0.4, delay: float = 0.0) -> void:
	var full: float = size * _size()
	bit(FxBits.Kind.RING, center, life, full * 0.25, full, color, delay).fade = 0.3


## seconds초 뒤에 부른다 (새 판이 깔리면 취소).
func later(seconds: float, what: Callable) -> void:
	_late.append([seconds, what])


## 캐릭터가 받아먹는 블록: 제자리에서 mouth로 빨려 들어간다. hold초 동안은 제자리에 있다.
func eat_block(cell: Vector2i, texture: Texture2D, mouth: Vector2, life: float, hold: float = 0.0) -> void:
	_eat(at(cell), theme_data.cell_size, texture, mouth, life, hold)


## 깨지는 블록: 제자리에서 커지며 사라진다.
func break_block(cell: Vector2i, texture: Texture2D, life: float, hold: float = 0.0) -> void:
	var b: FxBits.Bit = bit(FxBits.Kind.CRUMB, at(cell), life, theme_data.cell_size, theme_data.cell_size * 1.28, Color.WHITE, hold)
	b.texture = texture
	b.waits = hold > 0.0
	b.fade = 0.1


## 블록 색 부스러기.
func crumbs(cell: Vector2i, color: Color) -> void:
	_crumbs(at(cell), color)


## 칸이 튀어나온다 / 위에서 떨어진다.
func pop(cell: Vector2i, delay: float = 0.0) -> void:
	if not calm:
		_motions.pop(view_at.call(cell) as CellView, delay)


func drop(cell: Vector2i, height: float, delay: float) -> void:
	if not calm:
		_motions.drop(view_at.call(cell) as CellView, at(cell) - Vector2.ONE * theme_data.cell_size / 2.0, height, delay)


## 조각 그림 하나를 canvas에 바로 그린다 (draw_back · draw_front 안에서).
func stamp(canvas: CanvasItem, kind: FxBits.Kind, center: Vector2, size: float, color: Color = Color.WHITE, angle: float = 0.0) -> void:
	_bits.stamp(canvas, kind, center, size, color, angle)


## 떠 있는 조각 수 (테스트/디버그용).
func bit_count() -> int:
	return _bits.count()


func _eat(center: Vector2, side: float, texture: Texture2D, mouth: Vector2, life: float, hold: float = 0.0) -> void:
	var b: FxBits.Bit = bit(FxBits.Kind.CRUMB, center, life, side, side * 0.26, Color.WHITE, hold, true)
	b.texture = texture
	b.waits = hold > 0.0
	b.to = mouth
	b.lift = theme_data.eat_lift
	b.spin = 1.6 * signf(mouth.x - center.x + 0.1) / life
	b.fade = 0.98


## scale_by = 칸보다 작은 블록이면 그만큼 작고 가깝게.
func _crumbs(center: Vector2, color: Color, scale_by: float = 1.0) -> void:
	toss(FxBits.Kind.CRUMB, center, 4, 300.0 * scale_by, 22.0 * scale_by, color, 0.5, 1500.0 * scale_by, 0.5)


func _size() -> float:
	return look.effect_size if look != null else 1.0


func _amount() -> float:
	return look.effect_amount if look != null else 1.0

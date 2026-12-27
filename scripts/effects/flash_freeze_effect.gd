class_name FlashFreezeEffect
extends CharacterEffect
## 빙수 정빙기 (사진사): 판이 얼어붙고, 길을 그리는 동안 캐릭터가 길 끝에 가 있다 (있던 자리에는 남기지 않는다, E65).
## 길은 흐린 선과 작은 점으로만 보인다. 길을 다 그리면 처음 자리로 돌아와 길대로 달린다.

@export var path_color: Color = Color(1, 1, 1, 0.34)
@export var path_width: float = 7.0
@export var path_dot: float = 7.0
## 다음에 갈 수 있는 쪽의 작은 화살표.
@export var arrow_color: Color = Color(1, 1, 1, 0.5)
@export var arrow_size: float = 13.0
## 블록 · 빈칸을 덮는 얼음의 진하기, 얼음이 퍼지는 속도(칸마다 초).
@export var ice_alpha: float = 0.62
@export var ice_empty_alpha: float = 0.32
@export var ice_delay: float = 0.035
@export var shard_chance: float = 0.55
## 캐릭터가 길 끝으로 미끄러지는 빠르기 (클수록 바로).
@export var glide_speed: float = 26.0


func timer_left(fx: BoardFx) -> float:
	return super(fx) if (fx.ability as PhotoAbility).planning else -1.0


func on_moved(fx: BoardFx, from: Vector2i, _to: Vector2i) -> void:
	if not (fx.ability as PhotoAbility).replaying:
		return
	for i: int in 2:
		var snow: FxBits.Bit = fx.bit(FxBits.Kind.SNOW, fx.at(from) + Vector2(fx.rng.randf_range(-30, 30), 20), 0.5, 40.0, 14.0, Color.WHITE, 0.0, true)
		snow.velocity = Vector2(fx.rng.randf_range(-60, 60), -120)


func follow(fx: BoardFx, delta: float) -> void:
	super(fx, delta)
	var actor: CharacterActor = fx.actor()
	if actor == null:
		return
	var photo: PhotoAbility = fx.ability as PhotoAbility
	if not photo.planning or photo.plan_path.is_empty():
		actor.shift = Vector2.ZERO
		return
	actor.shift = actor.shift.lerp(fx.at(photo.plan_path[-1]) - fx.here(), minf(1.0, delta * glide_speed))
	if photo.plan_path.size() > 1:
		actor.face(photo.plan_path[-1].x - photo.plan_path[-2].x)


## 얼음이 깨진다.
func on_timer_end(fx: BoardFx) -> void:
	super(fx)
	for cell: Vector2i in fx.board.positions_of_type(Board.CellType.COLOR_BLOCK):
		var delay: float = Vector2(cell - fx.board.player_pos).length() * 0.02
		fx.bit(FxBits.Kind.CRACK, fx.at(cell), 0.2, 90.0, 118.0, Color.WHITE, delay).fade = 0.2
		if fx.rng.randf() < shard_chance:
			var shard: FxBits.Bit = fx.bit(FxBits.Kind.SHARD, fx.at(cell), 0.55, 40.0, 26.0, Color.WHITE, delay, true)
			shard.velocity = Vector2(fx.rng.randf_range(-220, 220), fx.rng.randf_range(-420, -120))
			shard.gravity = 1500.0
			shard.spin = fx.rng.randf_range(-7, 7)


func draw_back(fx: BoardFx) -> void:
	super(fx)
	var photo: PhotoAbility = fx.ability as PhotoAbility
	if photo.planning:
		_draw_ice(fx)
		_draw_path(fx, photo.plan_path)


func _draw_ice(fx: BoardFx) -> void:
	for cell: Vector2i in fx.board.all_positions():
		if cell == fx.board.player_pos:
			continue
		var k: float = clampf((_timer_age - Vector2(cell - fx.board.player_pos).length() * ice_delay) / 0.14, 0.0, 1.0)
		if k > 0.0:
			var alpha: float = ice_alpha if fx.board.get_cell_type(cell) == Board.CellType.COLOR_BLOCK else ice_empty_alpha
			fx.stamp(fx, FxBits.Kind.ICE, fx.at(cell), fx.theme_data.cell_size * lerpf(1.35, 1.0, k), Color(1, 1, 1, k * alpha))
	fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_path(fx: BoardFx, path: Array[Vector2i]) -> void:
	if path.is_empty():
		return
	var points: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in path:
		points.append(fx.at(cell))
	if points.size() > 1:
		fx.draw_polyline(points, path_color, path_width)
		for point: Vector2 in points:
			fx.draw_circle(point, path_dot, path_color)
	for dir: Vector2i in Board.DIRECTIONS:
		if fx.board.is_inside(path[-1] + dir) and not (path.size() > 1 and path[-2] == path[-1] + dir):
			_draw_arrow(fx, points[-1], Vector2(dir))


func _draw_arrow(fx: BoardFx, tip: Vector2, dir: Vector2) -> void:
	var base: Vector2 = tip + dir * (fx.step() * 0.72 + 5.0 * sin(fx.time * 7.0))
	var side: Vector2 = dir.orthogonal() * arrow_size
	fx.draw_colored_polygon([base + dir * arrow_size, base + side, base - side], arrow_color)

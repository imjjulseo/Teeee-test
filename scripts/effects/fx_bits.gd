class_name FxBits
extends RefCounted
## 판 위 이펙트 조각들 (주방 컨셉, E65): 김 · 불꽃 · 거품처럼 한 장(atlas)에 모은 작은 그림이 날고, 커지고, 사라진다.
## 조각은 시간으로만 움직이는 순수 표현이라 게임 상태를 바꾸지 않는다. 그리기는 BoardFx가 부른다.

## 조각 그림 (atlas 안의 자리 순서).
enum Kind { PUFF, POPCORN, BUBBLE, ICE, SHARD, FLAME_A, FLAME_B, FLAME_C, NAAN, RING, GLOW, DROP, SPARK, UMBRELLA, TAKO, PEARL,
	POOF, CRUMB, NOODLE, DONUT, CRACK, CONE, CLOVER, SNOW, BOLT, TEA, PATTY, CHILI }

const FLAMES: Array[Kind] = [Kind.FLAME_A, Kind.FLAME_B, Kind.FLAME_C]
## atlas 한 칸 크기와 한 줄 칸 수.
const TILE: float = 128.0
const TILES_PER_ROW: int = 8
## 한꺼번에 떠 있는 조각 수의 한도 (넘으면 새 조각은 그리지 않는다).
const MAX_BITS: int = 260
## 이보다 큰 고리는 그림 대신 선으로 그린다 (늘어나 흐려지지 않게).
const DRAWN_RING_SIZE: float = 150.0


## 조각 하나. to가 있으면 from에서 to로 날아가고(lift만큼 솟음), 없으면 속도 · 중력으로 움직인다.
class Bit:
	var kind: Kind = Kind.PUFF
	## 있으면 조각 그림 대신 이 이미지 (먹히거나 깨지는 블록).
	var texture: Texture2D
	var from: Vector2
	var to: Vector2 = Vector2.INF
	var lift: float = 0.0
	var velocity: Vector2 = Vector2.ZERO
	var gravity: float = 0.0
	## 나이(초). 음수면 아직 나타나기 전.
	var age: float = 0.0
	var life: float = 0.5
	var size_from: float = 50.0
	var size_to: float = 50.0
	var rotation: float = 0.0
	var spin: float = 0.0
	var color: Color = Color.WHITE
	## 수명의 이 비율부터 흐려진다.
	var fade: float = 0.6
	## 블록 · 캐릭터보다 앞에 그린다.
	var front: bool = false
	## 나타나기 전에도 제자리에 그린다 (차례를 기다리는 블록).
	var waits: bool = false

	func position(u: float) -> Vector2:
		if to == Vector2.INF:
			var t: float = u * life
			return from + velocity * t + Vector2(0.0, 0.5 * gravity * t * t)
		var e: float = u * u * (1.6 - 0.6 * u) if texture != null else 1.0 - (1.0 - u) * (1.0 - u)
		return from.lerp(to, e) + Vector2(0.0, -lift * sin(PI * e))

	func size(u: float) -> float:
		return lerpf(size_from, size_to, u * u if texture != null else 1.0 - (1.0 - u) * (1.0 - u))

	func tint(u: float) -> Color:
		return Color(color, color.a * (1.0 - u) / (1.0 - fade)) if u > fade else color


var atlas: Texture2D

var _bits: Array[Bit] = []


func clear() -> void:
	_bits.clear()


func count() -> int:
	return _bits.size()


func add(bit: Bit) -> Bit:
	if _bits.size() < MAX_BITS:
		_bits.append(bit)
	return bit


func advance(delta: float) -> void:
	for i: int in range(_bits.size() - 1, -1, -1):
		_bits[i].age += delta
		if _bits[i].age >= _bits[i].life:
			_bits[i] = _bits[-1]
			_bits.pop_back()


## 앞(front) 또는 뒤에 그릴 조각을 canvas에 그린다 (그 노드의 _draw 안에서만).
func draw(canvas: CanvasItem, front: bool) -> void:
	for bit: Bit in _bits:
		if bit.front != front or (bit.age < 0.0 and not bit.waits):
			continue
		var u: float = maxf(bit.age, 0.0) / bit.life
		var size: float = bit.size(u)
		var angle: float = bit.rotation + bit.spin * u * bit.life
		if bit.texture != null:
			canvas.draw_set_transform(bit.position(u), angle, Vector2.ONE)
			canvas.draw_texture_rect(bit.texture, Rect2(-size / 2.0, -size / 2.0, size, size), false, bit.tint(u))
		elif bit.kind == Kind.RING and size > DRAWN_RING_SIZE:
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			canvas.draw_arc(bit.position(u), size / 2.0, 0.0, TAU, 56, bit.tint(u), lerpf(22.0, 8.0, u), true)
		else:
			stamp(canvas, bit.kind, bit.position(u), size, bit.tint(u), angle)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 조각 그림 하나를 바로 그린다. 그린 뒤 canvas의 변환은 부른 쪽이 되돌린다.
func stamp(canvas: CanvasItem, kind: Kind, position: Vector2, size: float, color: Color = Color.WHITE, angle: float = 0.0) -> void:
	canvas.draw_set_transform(position, angle, Vector2.ONE * (size / TILE))
	var tile: Rect2 = Rect2(Vector2(kind % TILES_PER_ROW, floorf(float(kind) / TILES_PER_ROW)) * TILE, Vector2.ONE * TILE)
	canvas.draw_texture_rect_region(atlas, Rect2(-TILE / 2.0, -TILE / 2.0, TILE, TILE), tile, color)

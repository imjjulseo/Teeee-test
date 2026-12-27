class_name SpriteAnim
extends Resource
## 캐릭터 움직임 한 벌 (한 장짜리 시트). 좌표는 칸 px, 발(칸 아래 가운데) 기준이다.
## 칸 크기가 모두 같은 격자 시트(frame_size · columns)와, 여백을 잘라 모은 시트(regions) 둘 다 쓴다.

## regions 한 프레임의 값 수: 시트 안 x · y · 너비 · 높이, 잘라 낸 왼쪽 · 위쪽 여백 (시트 px).
const REGION_STRIDE: int = 6

@export var texture: Texture2D
@export var frame_count: int = 1
@export var fps: float = 30.0
## 끝까지 갔다가 거꾸로 돌아온다 (평소 움직임).
@export var ping_pong: bool = false
## 끝나면 처음으로 이어진다 (레일처럼 한쪽으로만 도는 평소 움직임). 마지막 프레임 다음이 첫 프레임이다.
@export var loops: bool = false
## 격자 시트: 한 칸 크기와 한 줄 칸 수.
@export var frame_size: Vector2 = Vector2.ZERO
@export var columns: int = 1
## 잘라 모은 시트: 프레임마다 REGION_STRIDE개. 있으면 격자 대신 쓴다.
@export var regions: PackedInt32Array = PackedInt32Array()
## 그림의 왼쪽 위가 놓이는 자리와 시트 1px의 크기.
@export var offset: Vector2 = Vector2.ZERO
@export var pixel_scale: float = 1.0


## 한 번 도는 시간(초).
func duration() -> float:
	return frame_count / maxf(fps, 0.01)


## time초의 프레임 번호. 왕복이나 이어 돌기면 계속 돌고, 아니면 끝난 뒤 -1.
func frame_at(time: float) -> int:
	var frame: int = int(time * fps)
	if loops:
		return frame % frame_count
	if not ping_pong:
		return frame if frame < frame_count else -1
	var span: int = maxi(frame_count * 2 - 2, 1)
	frame = frame % span
	return frame if frame < frame_count else span - frame


## 프레임이 시트에서 차지하는 자리.
func region(frame: int) -> Rect2:
	if regions.is_empty():
		return Rect2(Vector2(frame % columns, floorf(float(frame) / columns)) * frame_size, frame_size)
	var i: int = frame * REGION_STRIDE
	return Rect2(regions[i], regions[i + 1], regions[i + 2], regions[i + 3])


## 프레임을 그릴 왼쪽 위 자리 (발 기준).
func origin(frame: int) -> Vector2:
	if regions.is_empty():
		return offset
	var i: int = frame * REGION_STRIDE
	return offset + Vector2(regions[i + 4], regions[i + 5]) * pixel_scale

class_name CharacterSkin
extends Resource
## 캐릭터 한 명의 모습 한 벌 (주방 컨셉, E65): 움직임 시트, 그 캐릭터의 재료 블록, 완성 요리, 판 위 이펙트.
## 그림이 커서 CharacterData는 경로(skin_path)만 갖고, 판이나 캐릭터 화면이 쓸 때 load_skin()으로 읽는다.
## 스킨을 추가할 때도 이 리소스 하나를 더 만들면 된다. 좌표는 SpriteAnim과 같다 (칸 px, 발 기준).

@export_group("Body")
@export var idle: SpriteAnim
## 매치한 블록을 받아먹는 움직임.
@export var match_anim: SpriteAnim
@export var ability: SpriteAnim
## 왼쪽을 볼 때 쓰는 시트 (글씨가 뒤집히지 않게 따로 그린 캐릭터만). 비어 있으면 오른쪽 시트를 뒤집는다.
@export var idle_left: SpriteAnim
@export var match_left: SpriteAnim
@export var ability_left: SpriteAnim
## 움직이는 쪽을 바라본다 (탈것처럼 앞뒤가 있는 캐릭터).
@export var faces_move: bool = false
## 평소 움직임이 차지하는 범위. 등급별 크기 제한(GradeLook)에 맞춰 줄일 때 쓴다.
@export var body: Rect2 = Rect2()

@export_group("Blocks")
## 재료 블록 (색 ID 순서). 문양까지 그려진 이미지.
@export var blocks: Array[Texture2D] = []
## 흑백 블록 (색 ID 순서, 레트로).
@export var gray_blocks: Array[Texture2D] = []
## 다른 색으로 보이는 블록: (원래 색, 보이는 색) → 이미지. 문양은 원래 재료 그대로 (색약 · 뱀파이어).
@export var alias_blocks: Dictionary[Vector2i, Texture2D] = {}

@export_group("Effects")
## 족보를 완성하면 나오는 요리.
@export var dish: Texture2D
@export var effect: CharacterEffect


## 판 칸 · 족보 점에 쓸 블록 이미지 (없으면 null). style은 능력의 표시 방식.
func block_art(color_id: int, style: DisplayStyle = null) -> Texture2D:
	if color_id < 0 or color_id >= blocks.size():
		return null
	if style == null:
		return blocks[color_id]
	if style.monochrome:
		return gray_blocks[color_id] if color_id < gray_blocks.size() else null
	var shown: int = style.fill_color_id(color_id)
	return alias_blocks.get(Vector2i(color_id, shown), blocks[shown])


## 칸(cell_size) 밖으로 나가는 크기를 등급 한도에 맞추는 배율 (1보다 커지지 않는다). foot = 발이 칸 아래로 내려온 거리.
func fit_scale(cell_size: float, foot: float, look: GradeLook) -> float:
	if look == null or not body.has_area():
		return 1.0
	var wide: float = (cell_size + look.overflow_side * 2.0) / (2.0 * maxf(-body.position.x, body.end.x))
	var tall: float = (cell_size + foot + look.overflow_top) / -body.position.y
	return minf(1.0, minf(wide, tall))

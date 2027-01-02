class_name CharacterCarousel
extends SwipePager
## 캐릭터 화면의 좌우로 넘기는 판 (기획서 8.1장, E38). 한 번에 보이는 판은 많아야 둘이라 씬에 있는 CharacterInfo 3장을 돌려 쓴다.
## 넘기는 동작은 SwipePager. 이전 · 다음 버튼과 위치 점(StageOverlay)은 움직이지 않고 지금 판의 무대 위에 얹힌다.
## 내용은 render(info, 번호)로 주인이 채운다.

var _render: Callable
var _pages: Array[CharacterInfo] = []
## 각 판이 지금 보여 주는 번호.
var _bound: PackedInt32Array = PackedInt32Array([-1, -1, -1])

@onready var _overlay: Control = %StageOverlay
@onready var _position_bar: Control = %Position
@onready var _left_button: Button = %LeftButton
@onready var _right_button: Button = %RightButton


## 판 수와 그리는 함수 (render(info: CharacterInfo, index: int)).
func setup(count: int, render: Callable, start_index: int = 0) -> void:
	_render = render
	_pages.clear()
	for node: Node in [%Page0, %Page1, %Page2]:
		_pages.append(node as CharacterInfo)
		(node as CharacterInfo).stage().resized.connect(_place_overlay)
	begin(count, start_index)


## 보이는 판을 다시 그린다 (장착 등 상태가 바뀐 뒤).
func refresh() -> void:
	_bound = PackedInt32Array([-1, -1, -1])
	_place_pages()


## 지금 판.
func current_page() -> CharacterInfo:
	return _pages[index % _pages.size()] if not _pages.is_empty() else null


## 캐릭터가 서 있는 무대 자리 (안내의 손이 여기를 민다).
func stage_area() -> Control:
	return _overlay


## 위치 점은 자기가 누름·끌기를 받는다.
func _starts_drag(pos: Vector2) -> bool:
	return super(pos) and not _position_bar.get_global_rect().has_point(pos)


func _place_pages() -> void:
	if _pages.is_empty():
		return
	for page: CharacterInfo in _pages:
		page.visible = false
	for k: int in [floori(_position), ceili(_position)]:
		if k < 0 or k >= _count:
			continue
		var page: CharacterInfo = _pages[k % _pages.size()]
		if _bound[k % _pages.size()] != k:
			_bound[k % _pages.size()] = k
			if _render.is_valid():
				_render.call(page, k)
		page.visible = true
		page.position = Vector2((float(k) - _position) * size.x, 0.0)
		page.size = size
	_left_button.disabled = _position <= 0.5
	_right_button.disabled = _position >= float(_count) - 1.5
	_place_overlay()


## 이전 · 다음 버튼과 위치 점을 무대 자리에 맞춘다 (무대 높이는 화면 비율에 따라 다르다).
func _place_overlay() -> void:
	var stage: Control = current_page().stage()
	_overlay.position = stage.position
	_overlay.size = stage.size

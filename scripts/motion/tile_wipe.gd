class_name TileWipe
extends Control
## 게임을 시작하고 끝낼 때 화면을 덮었다 걷는 블록들 (SceneTransition이 부린다, E75).
## covered(0~1)만큼 한쪽 모서리부터 블록이 튀어나와 화면을 덮고, cleared(0~1)만큼 같은 차례로 작아지며 새 화면이 드러난다.

var theme_data: BoardTheme
var motion: MotionTheme
## 시작하는 쪽: true면 아래(왼쪽 아래 모서리)부터, false면 위부터.
var from_bottom: bool = true
var _covered: float = 0.0
var _cleared: float = 0.0


func show_wipe(covered: float, cleared: float) -> void:
	_covered = covered
	_cleared = cleared
	queue_redraw()


func _draw() -> void:
	var columns: int = maxi(roundi(size.x / motion.tiles_size), 1)
	var side: float = size.x / columns
	var rows: int = ceili(size.y / side)
	for row: int in rows:
		for column: int in columns:
			var climb: int = rows - 1 - row if from_bottom else row
			var order: float = float(column + climb) / maxi(columns + rows - 2, 1)
			_draw_tile(Rect2(Vector2(column, row) * side, Vector2.ONE * side), _tile_color(column, row),
				_part(_covered, order), _part(_cleared, order))


## 한 블록: 튀어나오고(grown) 작아진다(gone). 다 덮은 동안에는 틈이 없게 바탕도 칠한다.
func _draw_tile(cell: Rect2, color: int, grown: float, gone: float) -> void:
	if grown <= 0.0 or gone >= 1.0:
		return
	var zoom: float = KeyframeAnim.bezier(motion.window_curve, grown) if gone <= 0.0 else 1.0 - gone * gone
	var base: float = clampf(grown * 1.6, 0.0, 1.0) if gone <= 0.0 else 0.0
	if base > 0.0:
		draw_rect(Rect2(cell.get_center() - cell.size * base / 2.0, cell.size * base).grow(0.5), get_theme_color(&"play_background", DesignTokens.THEME_TYPE))
	var shown: Vector2 = cell.size * zoom
	var art: Texture2D = theme_data.block_textures[color] if color < theme_data.block_textures.size() else null
	if art != null:
		draw_texture_rect(art, Rect2(cell.get_center() - shown / 2.0, shown), false)
	else:
		draw_rect(Rect2(cell.get_center() - shown / 2.0, shown), theme_data.block_colors[color])


## 차례(order)가 늦은 블록일수록 늦게 시작한다.
func _part(progress: float, order: float) -> float:
	return clampf((progress - order * (1.0 - motion.tiles_overlap)) / motion.tiles_overlap, 0.0, 1.0)


## 이웃과 같은 색이 겹치지 않는 무늬.
func _tile_color(column: int, row: int) -> int:
	return (column + row * 2 + floori(row / 2.0)) % theme_data.block_colors.size()

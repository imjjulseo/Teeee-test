class_name SurveyFactCard
extends PanelContainer
## 질문 위에 놓는 그 사람의 기록 (SurveyCardInfo): 캐릭터 그림 · 아이콘 · 큰 글과 작은 글 · 이름과 값의 줄. 없는 것은 숨긴다.

@export var face_scene: PackedScene
@export var pair_scene: PackedScene
## 캐릭터가 하나일 때와 여럿일 때의 그림 크기.
@export var one_face: float = 170.0
@export var many_faces: float = 92.0


func show_card(info: SurveyCardInfo) -> void:
	visible = info != null
	if info == null:
		return
	var faces: Container = %Faces
	var pairs: Container = %Pairs
	SurveyAnswerView.clear(faces)
	SurveyAnswerView.clear(pairs)
	for data: CharacterData in info.characters:
		var face: PortraitRect = face_scene.instantiate() as PortraitRect
		face.custom_minimum_size = Vector2.ONE * (one_face if info.characters.size() == 1 else many_faces)
		faces.add_child(face)
		face.show_character(data)
	faces.visible = not info.characters.is_empty()
	var several: bool = info.characters.size() > 1  # 여럿이면 한 줄로 늘어놓고 글은 그 아래
	(%Line as BoxContainer).vertical = several
	faces.size_flags_horizontal = Control.SIZE_EXPAND_FILL if several else Control.SIZE_SHRINK_CENTER
	for text: Label in [%Headline, %Caption]:
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if several else HORIZONTAL_ALIGNMENT_LEFT
	(%Puzzle as Control).visible = info.puzzle != null
	(%Puzzle as PuzzleMiniView).show_def(info.puzzle)
	(%Icon as UiImage).show_slot(info.icon)
	(%Headline as Label).text = info.headline
	(%Headline as Label).visible = not info.headline.is_empty()
	(%Caption as Label).text = info.caption
	(%Caption as Label).visible = not info.caption.is_empty()
	(%Texts as Control).visible = not (info.headline + info.caption).is_empty()
	for pair: PackedStringArray in info.pairs:
		var column: Control = pair_scene.instantiate() as Control
		pairs.add_child(column)
		(column.get_node("Name") as Label).text = pair[0]
		(column.get_node("Value") as Label).text = pair[1]
	pairs.visible = not info.pairs.is_empty()

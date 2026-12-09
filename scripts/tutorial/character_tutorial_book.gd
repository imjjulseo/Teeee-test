class_name CharacterTutorialBook
extends Resource
## 캐릭터 튜토리얼 모음 (기획서 8.8장, HTML CT · CTL · runCtLesson): 캐릭터별 CharacterTutorial과 공통 문구·발동 퍼즐 모양.
## steps_for가 한 캐릭터의 튜토리얼 단계 목록을 만든다: 소개 → (발동형) 캐릭터 족보 설명 · 발동해 보기 → 활용 연습 → 준비 끝.
## 문구의 %s는 캐릭터 이름.

## steps_for의 explain 이름: 캐릭터 줄 · 캐릭터 족보(발동형) · 늘 켜진 능력(상시형) 설명 (처음 한 번씩, TutorialStore.take_character_intros).
const INTRO_BAR: StringName = &"bar"
const INTRO_RECIPE: StringName = &"recipe"
const INTRO_PASSIVE: StringName = &"passive"

@export var tutorials: Array[CharacterTutorial] = []
## 캐릭터 튜토리얼 시작 판 seed (캐릭터가 따로 정하지 않으면).
@export var start_seed: int = 1128
## 발동해 보기 퍼즐 (캐릭터 족보 마지막 칸 색으로 ㅗ 만들기).
@export var trigger_puzzle: PuzzleDef

@export_group("Texts")
@export var bar_head: String = "캐릭터 줄"
@export_multiline var bar_text: String = "내 캐릭터의 이름과 능력 상태가 여기에 나와요"
@export var passive_head: String = "상시 능력"
@export_multiline var passive_text: String = "족보 없이 늘 켜져 있는 능력이에요"
@export var recipe_head: String = "캐릭터 족보"
@export_multiline var recipe_text: String = "이 색 순서대로 매치하면 능력이 발동해요"
## 발동해 보기 설명 칸의 이름 줄. 비면 이름 줄을 보이지 않는다 (%s는 캐릭터 이름).
@export var trigger_label: String = ""
@export var trigger_sub: String = ""
@export_multiline var trigger_caption: String = "{target을} 매치해 보세요!"
## 활용 연습 설명 칸의 제목. 비면 글만 보인다 (%s는 캐릭터 이름).
@export var lesson_head: String = ""
@export var practice_label: String = "%s 연습 판"
## "준비 끝" 전에 능력 효과가 남았을 때 (CharacterSettleStep). 캐릭터별로 CharacterTutorial.settle_text.
@export_multiline var settle_text: String = "효과가 끝날 때까지 이어서 매치해 보세요"
@export var ready_head: String = "준비 끝"
@export_multiline var ready_text: String = "이제 새 판에서 실전이에요\n움직이면 시간이 흘러요"
## "준비 끝" 칸의 버튼 문구. 비어 있으면 다른 설명 칸처럼 화면을 눌러 넘긴다.
## 체험 판의 "준비 끝" 글: 새 판에서 한 판 해 본다 (실전이 아님, 끝나면 연 화면으로).
@export_multiline var ready_text_practice: String = "이제 새 판에서 한 판 해 보세요\n일시정지 메뉴에서 나갈 수 있어요"
@export var ready_button: String = ""
## "준비 끝"이 뜬 뒤 눌러도 넘어가지 않는 시간(초). 능력 효과 동안 판을 조작하던 터치가 이어져 바로 넘어가지 않게 (E56).
@export var ready_tap_lock: float = 0.8
@export var cheer: String = "좋아요!"
## 처음 쓰는 캐릭터에게 묻기 (HTML coach).
@export var offer_button: String = "튜토리얼"
@export var offer_skip_button: String = "바로 시작"


## 캐릭터의 튜토리얼 (없으면 null).
func find(id: StringName) -> CharacterTutorial:
	for tutorial: CharacterTutorial in tutorials:
		if tutorial != null and tutorial.character_id == id:
			return tutorial
	return null


## 소개 카드 제목 (능력 이름만, "시간 정지").
func title_for(_tutorial: CharacterTutorial, character: CharacterData) -> String:
	return character.ability_name


## 한 캐릭터의 튜토리얼 단계 (발동형 = 캐릭터 족보가 있는 캐릭터).
## explain = 덧붙일 처음 설명(INTRO_*). 비어 있으면 소개 → 발동해 보기 → 활용 → 준비 끝만.
func steps_for(tutorial: CharacterTutorial, character: CharacterData, practice: bool = false, explain: PackedStringArray = PackedStringArray()) -> Array[TutorialStep]:
	var steps: Array[TutorialStep] = []
	var keyed: bool = character.has_recipe()
	var intro_holes: PackedStringArray = PackedStringArray(["chr"]) if keyed else tutorial.intro_holes + PackedStringArray(["chr"])
	if explain.has(INTRO_BAR):
		steps.append(CharacterTutorialBook._say(bar_head, bar_text, PackedStringArray(["chr"])))
	steps.append(CharacterTutorialBook._say(title_for(tutorial, character), character.player_summary(), intro_holes))
	if not keyed and explain.has(INTRO_PASSIVE):
		steps.append(CharacterTutorialBook._say(passive_head, passive_text, PackedStringArray(["chr"])))
	if keyed:
		if explain.has(INTRO_RECIPE):  # 족보 점만 밝힌다 (캐릭터 줄 전체가 아니라)
			steps.append(CharacterTutorialBook._say(recipe_head, recipe_text, PackedStringArray(["chr_recipe"])))
		if tutorial.before_trigger != null:
			steps.append(tutorial.before_trigger)
		var trigger: CharacterTriggerStep = CharacterTriggerStep.new()
		trigger.puzzle = trigger_puzzle
		trigger.label = trigger_label.replace("%s", character.display_name)
		trigger.sub = trigger_sub
		trigger.caption = tutorial.trigger_caption if not tutorial.trigger_caption.is_empty() else trigger_caption
		steps.append(trigger)
	for lesson: CharacterLessonStep in tutorial.lessons:
		steps.append(lesson)
	var settle: CharacterSettleStep = CharacterSettleStep.new()
	settle.text = tutorial.settle_text if not tutorial.settle_text.is_empty() else settle_text
	steps.append(settle)
	var ready: SayStep = CharacterTutorialBook._say(ready_head.replace("%s", character.display_name), ready_text_practice if practice else ready_text, PackedStringArray(), ready_button)
	ready.tap_lock = ready_tap_lock
	steps.append(ready)
	return steps


func validate(book: PuzzleBook) -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if trigger_puzzle == null or trigger_puzzle.target_cells().size() != 4:
		errors.append("trigger puzzle needs 4 targets")
	var ids: Dictionary[StringName, bool] = {}
	for tutorial: CharacterTutorial in tutorials:
		if tutorial == null:
			errors.append("empty character tutorial")
			continue
		if ids.has(tutorial.character_id):
			errors.append("duplicate character tutorial %s" % tutorial.character_id)
		ids[tutorial.character_id] = true
		errors.append_array(tutorial.validate(book))
	return errors


static func _say(head: String, text: String, holes: PackedStringArray, button: String = "") -> SayStep:
	var step: SayStep = SayStep.new()
	step.head = head
	step.text = text
	step.holes = holes
	step.button = button
	return step

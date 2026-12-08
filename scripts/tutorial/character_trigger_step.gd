class_name CharacterTriggerStep
extends TutorialStep
## 캐릭터 튜토리얼 "발동해 보기" (기획서 8.8장, HTML runCtLesson ③): 캐릭터 족보를 마지막 한 칸만 남기고,
## 그 색으로 블록 모으기 퍼즐 한 판(판은 그대로 두고 내 주변 5×5의 모을 블록 4칸만 바꾼다, 결과 카드 없음). 풀면 본게임 매치로 처리되어 능력이 발동한다.
## CharacterTutorialBook이 공통 문구로 만든다. caption의 {target}·{target을}은 모을 색 이름.

@export var puzzle: PuzzleDef
@export var label: String = ""
@export var sub: String = ""
@export_multiline var caption: String = ""


func start(director: TutorialDirector) -> void:
	var session: GameSession = director.session
	session.prime_ability_condition()
	var target: int = session.ability_recipe.next_color()
	var word: String = TutorialDirector.color_name(target)
	var text: String = caption.replace("{target을}", TutorialDirector.with_object_particle(word)).replace("{target}", word)
	director.start_rule_puzzle(puzzle, target, true, 0, Vector2i.ZERO, PackedStringArray(["chr"]), false, text, 0.0, false, "", PackedStringArray(), true)


func on_puzzle_finished(director: TutorialDirector, _stars: int) -> void:
	director.release_held_seeds()  # 발동 준비 단계에서 묶어 둔 씨앗을 다시 자라게 한다
	director.finish_step()


func validate(_book: PuzzleBook) -> PackedStringArray:
	return PackedStringArray() if puzzle != null and puzzle.target_cells().size() == 4 else PackedStringArray(["trigger puzzle needs 4 targets"])

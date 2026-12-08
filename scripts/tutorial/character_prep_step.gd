class_name CharacterPrepStep
extends TutorialStep
## 캐릭터 튜토리얼에서 발동해 보기 전에 판을 준비하고 볼 곳을 한 장 설명한다 (기획서 8.8장, 능력이 발동했을 때 뭘 봐야 하는지 미리 알린다).
## seeds > 0이면 판에 씨앗을 심고 묶어 둔다 (정원사: 한꺼번에 자라는 걸 보여 주려고). 발동해 보기가 끝나면 풀린다.
## 보통은 TutorialDirector.prepare_lesson_board가 시작 판에 미리 심어 두어 이 단계는 설명만 한다.

@export_multiline var text: String = ""
@export var holes: PackedStringArray = PackedStringArray()
@export var seeds: int = 0


func start(director: TutorialDirector) -> void:
	if seeds > 0 and not director.has_prepared_seeds():
		director.plant_seeds(seeds)
	director.say("", director.fill(text), holes)


func on_tap(director: TutorialDirector) -> void:
	director.finish_step()


func validate(_book: PuzzleBook) -> PackedStringArray:
	return PackedStringArray() if not text.is_empty() else PackedStringArray(["prep step without text"])

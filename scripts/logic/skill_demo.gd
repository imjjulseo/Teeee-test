class_name SkillDemo
extends Resource
## 캐릭터 화면 능력 미리보기의 대본 하나 (기획서 8.1장, E65): 작은 판의 모양과 두는 순서.
## 판과 족보의 색은 글자로 적는다: A = 능력을 일으키는 색(캐릭터 족보의 마지막 색, 상시형은 trigger_color), B · C · D = 나머지 색 차례.

## 어떤 캐릭터의 대본인지 (비면 대본이 없는 캐릭터가 함께 쓰는 기본 대본).
@export var character_id: StringName = &""
## 판 한 줄씩. A~D = 다 자란 블록, a~d = 자라는 중인 씨앗, P = 나.
@export var rows: PackedStringArray = PackedStringArray()
## 두는 순서: U D L R = 한 칸 (양손잡이는 왼손), ^ v < > = 양손잡이의 오른손, u d l r = 그쪽으로 누르고 있기,
## * = 화면 꾹 누르기, . = 잠깐 쉬기.
@export var moves: String = ""
## 첫 족보의 색 (A~D). 비면 무작위 족보 그대로.
@export var recipe: String = "AB"
## 상시형 캐릭터의 A 색.
@export var trigger_color: int = 1
## 판의 난수 (현상금 색 · 탐험 구역처럼 능력이 뽑는 것이 대본과 맞는 값).
@export var rng_seed: int = 1
## 이 미리보기에서만 바꾸는 능력 수치 (기다리는 시간을 줄일 때).
@export var tweaks: Dictionary[StringName, float] = {}
## 대본이 끝나면 매치할 길을 찾아 이어서 둔다 (지속 효과를 보여 준다).
@export var free_play: bool = true


## 대본의 글자가 가리키는 색. A가 trigger고 나머지는 차례대로.
static func color_of(letter: String, trigger: int, color_count: int) -> int:
	var others: Array[int] = []
	for color: int in color_count:
		if color != trigger:
			others.append(color)
	var index: int = "ABCD".find(letter.to_upper())
	return trigger if index <= 0 else others[(index - 1) % others.size()]


## 잘못된 곳 (비어 있으면 정상).
func validate(board_size: int) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if rows.size() != board_size:
		problems.append("%s: %d rows" % [character_id, rows.size()])
	for row: String in rows:
		if row.length() != board_size:
			problems.append("%s: row '%s'" % [character_id, row])
		for letter: String in row:
			if not "ABCDabcdP".contains(letter):
				problems.append("%s: letter '%s'" % [character_id, letter])
	if "".join(rows).count("P") != 1:
		problems.append("%s: needs one P" % character_id)
	for token: String in moves:
		if not "UDLR^v<>udlr*.".contains(token):
			problems.append("%s: move '%s'" % [character_id, token])
	return problems

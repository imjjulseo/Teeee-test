class_name PuzzleStore
extends RefCounted
## 블록 모으기 기록 (기획서 8.8 · 8.9장 연습 별점). 저장 파일 입출력은 SaveData가 한다
## ([puzzle] stars · solved · star_total · perfect · difficulty · paid).
## 옛 저장의 rewarded(첫 클리어 ● 20을 받은 판)는 별 3개만큼 받은 것으로 읽는다 (E63).
## 튜토리얼 판(id 있음)은 판마다 가장 좋은 별, 연습 문제는 푼 수·모은 별·최소 수 성공 수를 센다.

const SECTION: String = "puzzle"
const KEY_STARS: String = "stars"
const KEY_SOLVED: String = "solved"
const KEY_STAR_TOTAL: String = "star_total"
const KEY_PERFECT: String = "perfect"
const KEY_DIFFICULTY: String = "difficulty"
const KEY_REWARDED: String = "rewarded"
const KEY_PAID: String = "paid"
const PERFECT_STARS: int = 3

var path: String
## 판 id → 가장 좋은 별 (1~3).
var stars: Dictionary[String, int] = {}
var solved: int = 0
var star_total: int = 0
var perfect: int = 0
## 마지막으로 고른 연습 난이도.
var difficulty: StringName = &"easy"
## 판 id → 보상을 받은 별 수 (메뉴 > 퍼즐, E63).
var paid_stars: Dictionary[String, int] = {}


## p_path가 비어 있으면 SaveData 기본 경로 (테스트·스모크는 SaveData.path_override).
func _init(p_path: String = "") -> void:
	path = SaveData.resolve_path(p_path)
	var data: SaveData = SaveData.new(path)
	var saved: Variant = data.get_value(SECTION, KEY_STARS, {})
	if saved is Dictionary:
		for id: Variant in saved:
			if typeof(id) == TYPE_STRING and typeof(saved[id]) == TYPE_INT:
				stars[id] = clampi(saved[id], 1, PERFECT_STARS)
	solved = _int(data, KEY_SOLVED)
	star_total = _int(data, KEY_STAR_TOTAL)
	perfect = _int(data, KEY_PERFECT)
	var saved_rewarded: Variant = data.get_value(SECTION, KEY_REWARDED, PackedStringArray())
	if saved_rewarded is PackedStringArray:
		for id: String in saved_rewarded:
			paid_stars[id] = PERFECT_STARS
	var saved_paid: Variant = data.get_value(SECTION, KEY_PAID, {})
	if saved_paid is Dictionary:
		for id: Variant in saved_paid:
			if typeof(id) == TYPE_STRING and typeof(saved_paid[id]) == TYPE_INT:
				paid_stars[id] = maxi(paid_stars_of(id), clampi(saved_paid[id], 0, PERFECT_STARS))
	var saved_difficulty: Variant = data.get_value(SECTION, KEY_DIFFICULTY, "easy")
	if typeof(saved_difficulty) == TYPE_STRING or typeof(saved_difficulty) == TYPE_STRING_NAME:
		difficulty = StringName(saved_difficulty)


func stars_of(id: String) -> int:
	return stars.get(id, 0)


## 튜토리얼 판 결과 (더 좋을 때만 바꾼다).
func record_board(id: String, earned: int) -> void:
	if id.is_empty():
		return
	stars[id] = maxi(stars_of(id), clampi(earned, 1, PERFECT_STARS))
	save()


## 연습 문제 결과.
func record_practice(earned: int) -> void:
	solved += 1
	star_total += earned
	if earned >= PERFECT_STARS:
		perfect += 1
	save()


## 보상을 받은 별 수 (없으면 0).
func paid_stars_of(id: String) -> int:
	return paid_stars.get(id, 0)


## 별 earned개만큼 보상을 받았다고 적는다.
func mark_paid(id: String, earned: int) -> void:
	if id.is_empty() or earned <= paid_stars_of(id):
		return
	paid_stars[id] = mini(earned, PERFECT_STARS)
	save()


func set_difficulty(id: StringName) -> void:
	difficulty = id
	save()


func save() -> void:
	var data: SaveData = SaveData.new(path)
	data.set_value(SECTION, KEY_STARS, stars.duplicate())
	data.set_value(SECTION, KEY_SOLVED, solved)
	data.set_value(SECTION, KEY_STAR_TOTAL, star_total)
	data.set_value(SECTION, KEY_PERFECT, perfect)
	data.set_value(SECTION, KEY_DIFFICULTY, String(difficulty))
	data.set_value(SECTION, KEY_PAID, paid_stars.duplicate())
	data.save()


static func _int(data: SaveData, key: String) -> int:
	var value: Variant = data.get_value(SECTION, key, 0)
	return maxi(value, 0) if typeof(value) == TYPE_INT else 0

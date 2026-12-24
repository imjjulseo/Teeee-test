class_name NumberText
extends RefCounted
## 숫자를 화면에 쓰는 모양 (docs/copy_guide.md: 천 단위 쉼표).


## 12345 → "12,345".
static func with_commas(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if value < 0 else "") + digits + out

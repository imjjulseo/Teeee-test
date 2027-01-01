class_name WordWrap
extends RefCounted
## 한글 문장의 줄바꿈을 띄어쓰기에서만 하게 한다. 엔진은 한글 글자 사이라면 어디서든 줄을 바꿔 "어디인가 / 요?"처럼 끊긴다.
## 낱말 안의 글자 사이에 보이지 않는 이음 문자를 넣는다 (화면에 보일 때만 쓰고 저장하거나 보내지 않는다).

const JOINER: String = "\u2060"


static func keep_words(text: String) -> String:
	var out: String = ""
	for i: int in text.length():
		out += text[i]
		if i + 1 < text.length() and not _is_space(text[i]) and not _is_space(text[i + 1]):
			out += JOINER
	return out


## 이음 문자를 뺀 원래 글.
static func plain(text: String) -> String:
	return text.replace(JOINER, "")


static func _is_space(letter: String) -> bool:
	return letter == " " or letter == "\n"

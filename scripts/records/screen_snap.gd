class_name ScreenSnap
extends RefCounted
## 의견에 함께 보낼 화면 그림 (docs/playtest_plan.md 7장 "언제든 의견 보내기"): 설정을 열거나 판을 멈추기 직전의 화면을 한 장 들고 있는다.
## 기록을 모으는 빌드에서만 찍고, 폰 밖으로 나가는 것은 의견을 보낼 때뿐이다.

## 보낼 때의 너비(px)와 JPEG 품질. 시트에서 알아볼 수 있을 만큼만.
const WIDTH: int = 400
const QUALITY: float = 0.6

static var _image: Image
static var _screen: String = ""


## 지금 보이는 화면을 찍는다 (바로 앞 프레임에 그려진 것).
static func take(viewport: Viewport) -> void:
	_image = null
	if not Records.is_on() or DisplayServer.get_name() == "headless":
		return
	_screen = Records.screen()
	_image = viewport.get_texture().get_image()


static func has_picture() -> bool:
	return _image != null


## 찍은 화면의 이름 (찍은 것이 없으면 지금 화면).
static func screen() -> String:
	return _screen if has_picture() else Records.screen()


## 줄여서 글자로 (시트 스크립트가 다시 그림으로 바꾼다). 찍은 것이 없으면 빈 문자열.
static func encoded() -> String:
	if not has_picture():
		return ""
	var small: Image = _image.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(WIDTH, maxi(roundi(float(WIDTH) * small.get_height() / small.get_width()), 1), Image.INTERPOLATE_LANCZOS)
	return Marshalls.raw_to_base64(small.save_jpg_to_buffer(QUALITY))


static func forget() -> void:
	_image = null

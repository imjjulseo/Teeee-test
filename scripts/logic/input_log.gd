class_name InputLog
extends RefCounted
## 한 판에 들어온 조작 목록 (docs/playtest_plan.md 0장, E73). 판의 시드 · 캐릭터 · 설정이 같고 조작이 같으면 판이 똑같이 나오므로
## (프레임레이트 무관, CLAUDE.md 핵심 설계 원칙) 이 목록만 있으면 그 판을 통째로 다시 볼 수 있다.
## - 시각은 판 경과 시간(SessionStats.play_time)의 백만분의 1초. 더 거칠게 적으면 스스로 달리는 캐릭터에서 판이 달라진다.
## - 글자로 줄이면 조작 하나가 대문자 한 글자(종류 · 방향 · 손) + 앞 조작과의 시간 차이(36진법)다.
## - 규칙이 바뀌면 같은 조작도 다른 판이 되므로, 되살리려면 그때의 빌드가 필요하다.

enum Kind { MOVE, HOLD, RELEASE, LONG_PRESS, REVIVE }

const USEC: float = 1000000.0
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## 글자 하나의 뜻: A~H 이동(왼손 네 방향, 오른손 네 방향), I~P 누르고 있기, 그다음 떼기 · 꾹 누르기 · 부활.
const MOVE_CODES: String = "ABCDEFGH"
const HOLD_CODES: String = "IJKLMNOP"
const PLAIN_CODES: Dictionary[int, String] = {Kind.RELEASE: "R", Kind.LONG_PRESS: "S", Kind.REVIVE: "V"}
const DIGITS: String = "0123456789abcdefghijklmnopqrstuvwxyz"


class Entry:
	extends RefCounted

	var kind: Kind
	## 판 경과 시간(백만분의 1초).
	var at: int
	var dir: Vector2i
	var hand: int

	func _init(p_kind: Kind, p_at: int, p_dir: Vector2i, p_hand: int) -> void:
		kind = p_kind
		at = p_at
		dir = p_dir
		hand = p_hand


var entries: Array[Entry] = []


func add(kind: Kind, seconds: float, dir: Vector2i = Vector2i.ZERO, hand: int = 0) -> void:
	entries.append(Entry.new(kind, roundi(seconds * USEC), dir, hand))


func count_of(kind: Kind) -> int:
	var count: int = 0
	for entry: Entry in entries:
		count += 1 if entry.kind == kind else 0
	return count


func encode() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var last: int = 0
	for entry: Entry in entries:
		parts.append(InputLog._code_of(entry) + String.num_int64(entry.at - last, 36))
		last = entry.at
	return "".join(parts)


static func decode(text: String) -> InputLog:
	var found: InputLog = InputLog.new()
	var at: int = 0
	var i: int = 0
	while i < text.length():
		var code: String = text[i]
		var gap: int = 0
		i += 1
		while i < text.length() and DIGITS.contains(text[i]):
			gap = gap * 36 + DIGITS.find(text[i])
			i += 1
		at += gap
		found.entries.append(InputLog._entry_of(code, at))
	return found


## 조작을 session(같은 시드 · 캐릭터 · 설정의 새 판)에 그대로 넣어 end_seconds까지 되살린다. frame = 한 번에 흘리는 시간.
## on_frame(delta)을 주면 그만큼 흐를 때마다 부른다 (지난 판에서 새 지표를 잴 때).
func replay(session: GameSession, end_seconds: float, frame: float = 1.0 / 60.0, on_frame: Callable = Callable()) -> void:
	for entry: Entry in entries:
		if entry.kind == Kind.REVIVE:  # 0초에 닿은 바로 그 순간
			InputLog._run_until(session, INF, frame, on_frame)
		else:
			InputLog._run_until(session, entry.at / USEC, frame, on_frame)
		InputLog._apply(session, entry)
	InputLog._run_until(session, end_seconds, frame, on_frame)


static func _run_until(session: GameSession, seconds: float, frame: float, on_frame: Callable) -> void:
	while session.is_running() and session.stats.play_time < seconds:
		var before: float = session.stats.play_time
		session.advance(minf(frame, seconds - before))
		if session.stats.play_time <= before:
			return  # 더 나아가지 않는다
		if on_frame.is_valid():
			on_frame.call(session.stats.play_time - before)


static func _apply(session: GameSession, entry: Entry) -> void:
	match entry.kind:
		Kind.MOVE:
			session.request_move(entry.dir, entry.hand)
		Kind.HOLD:
			session.hold_direction(entry.dir, entry.hand)
		Kind.RELEASE:
			session.release_hold()
		Kind.LONG_PRESS:
			session.long_press()
		Kind.REVIVE:
			session.revive(session.get_config().revive_time)


static func _code_of(entry: Entry) -> String:
	if PLAIN_CODES.has(entry.kind):
		return PLAIN_CODES[entry.kind]
	var codes: String = MOVE_CODES if entry.kind == Kind.MOVE else HOLD_CODES
	return codes[DIRECTIONS.find(entry.dir) + entry.hand * DIRECTIONS.size()]


static func _entry_of(code: String, at: int) -> Entry:
	for kind: Kind in PLAIN_CODES:
		if PLAIN_CODES[kind] == code:
			return Entry.new(kind, at, Vector2i.ZERO, 0)
	var is_move: bool = MOVE_CODES.contains(code)
	var index: int = (MOVE_CODES if is_move else HOLD_CODES).find(code)
	return Entry.new(Kind.MOVE if is_move else Kind.HOLD, at, DIRECTIONS[index % DIRECTIONS.size()], index / DIRECTIONS.size())

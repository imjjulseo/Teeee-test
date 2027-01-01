class_name RecordConfig
extends Resource
## 테스트 기록의 수치와 이름 (docs/playtest_plan.md, E73): 얼마나 자주 보내는지, 얼마나 쌓아 두는지, 무엇을 "멈췄다"로 세는지.
## 받는 주소는 여기에 적지 않는다 — 저장소가 공개라서 빌드할 때 프로젝트 설정(records/url)으로 넣는다 (tools/build_android.sh).
## 주소가 없는 빌드는 아무것도 쌓거나 보내지 않는다.

@export_group("Send")
## 쌓인 것이 있으면 이 간격(초)마다 보낸다. 판이 끝나거나 앱이 뒤로 갈 때는 바로 보낸다.
@export var send_interval: float = 60.0
## 한 번에 보내는 줄 수와 글자 수.
@export var batch_rows: int = 200
@export var batch_chars: int = 400000
## 실패하면 이만큼(초) 기다렸다가 다시, 실패할 때마다 두 배로 늘려 retry_max까지.
@export var retry_start: float = 30.0
@export var retry_max: float = 600.0
## 답을 기다리는 시간(초).
@export var request_timeout: float = 40.0
## 받는 쪽이 한 줄을 이만큼 거절하면 그 줄은 버린다 (그 줄 때문에 나머지가 막히지 않게).
@export var refuse_limit: int = 3
## 폰에 쌓아 두는 가장 많은 줄 수. 넘으면 오래된 줄부터 버린다.
@export var queue_max_rows: int = 5000

@export_group("Session")
## 앱이 뒤로 갔다가 이만큼(초) 지나 돌아오면 새 접속으로 센다.
@export var session_gap: float = 300.0
## 씬 파일 이름 → 화면 이름.
@export var screen_names: Dictionary[String, String] = {}

@export_group("Run")
## 남은 시간을 적는 간격(초).
@export var sample_interval: float = 30.0
## "짧은 동안 가장 많이"를 재는 길이(초, 10초 안 매치 수 등).
@export var burst_seconds: float = 10.0
## 처음부터 이만큼(초) 안의 족보 완성 수를 각각 적는다.
@export var early_marks: PackedFloat32Array = PackedFloat32Array([10.0, 30.0, 60.0])
## 이보다 오래(초) 움직이지 않으면 멈춰서 생각한 것으로 센다.
@export var think_gap: float = 0.8
## 이 안에(초) 이어 움직이면 쉬지 않은 것으로 센다.
@export var rush_gap: float = 1.0
## 남은 시간이 이 아래면 위태로운 시간으로 센다(초).
@export var danger_seconds: float = 10.0
## 이보다 긴 프레임은 끊긴 것으로 센다(초).
@export var hitch_seconds: float = 0.05
## 시트 한 칸에 넣는 가장 긴 글자 수 (넘으면 다음 칸으로 나눈다).
@export var cell_chars: int = 45000

@export_group("Browse")
## 캐릭터를 이보다 오래(초) 보고 있으면 멈춘 것으로 센다 (그보다 짧으면 지나친 것).
@export var look_seconds: float = 1.0


## 화면 이름 (표에 없으면 파일 이름 그대로).
func screen_name(scene_path: String) -> String:
	var key: String = scene_path.get_file().get_basename()
	return screen_names.get(key, key)

# 익명 통계(선택). 설정에서 직접 켠 사람만 모으고, 켜지 않으면 아무것도 쌓지도 보내지도 않는다.
# 모으는 것: 판 결과(모드·난이도·등수·라운드 수·걸린 시간), 원정 스테이지 결과, 튜토리얼 끝냄, 게임 버전·플랫폼·언어.
# 모으지 않는 것: 이름·닉네임·이메일·기기 ID·광고 ID·위치·IP 기록·연락처. 익명 번호는 이 기기에서 무작위로 만든 것이고,
# 통계를 끄면 지운다(다시 켜면 새 번호).
# 받을 주소(ENDPOINT)는 출시 전에 정한다. 비어 있으면 켜 두어도 보내지 않는다.
class_name Telemetry
extends RefCounted

const ENDPOINT := ""             # 예: https://stats.example.com/gapday (정해지면)
const POLICY_URL := "https://github.com/Sarsah93/turnsarsah-web/blob/main/game/docs/PRIVACY.md" # 개인정보 처리방침 웹 주소 (공개 저장소의 문서). 게임 안에서는 늘 같은 글을 보여 준다
const MAX_QUEUE := 50

static var _queue: Array = []

static func enabled() -> bool:
	return bool(Settings.get_v("analytics"))

## 설정에서 켜고 끌 때
static func set_enabled(on: bool) -> void:
	Settings.set_v("analytics", on)
	if on:
		if str(Settings.get_v("anon_id")) == "":
			Settings.set_v("anon_id", Crypto.new().generate_random_bytes(8).hex_encode())
	else:
		Settings.set_v("anon_id", "")
		_queue.clear()

## 이벤트 하나 쌓기 (켠 사람만). 값은 숫자·짧은 글자만.
static func track(event: String, data := {}) -> void:
	if not enabled():
		return
	var e := {"e": event, "t": int(Time.get_unix_time_from_system())}
	for k in data:
		var v = data[k]
		if v is String:
			v = v.left(32)
		elif not (v is int or v is float or v is bool):
			continue
		e[k] = v
	_queue.append(e)
	if _queue.size() > MAX_QUEUE:
		_queue.pop_front()

## 쌓인 것을 보낸다(판이 끝났을 때). 주소가 없거나 꺼져 있으면 아무 일도 없다.
static func flush(host: Node) -> void:
	if not enabled() or ENDPOINT == "" or _queue.is_empty() or host == null or not host.is_inside_tree():
		return
	var body := JSON.stringify({"id": Settings.get_v("anon_id"), "v": ProjectSettings.get_setting("application/config/version", "0"),
		"b": BuildInfo.BUILD, "os": OS.get_name(), "lang": TranslationServer.get_locale().left(5), "ev": _queue})
	_queue = []
	var req := HTTPRequest.new()
	req.timeout = 8.0
	host.add_child(req)
	req.request_completed.connect(func(_r, _c, _h, _b): req.queue_free())
	if req.request(ENDPOINT, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body) != OK:
		req.queue_free()

static func queued() -> int:
	return _queue.size()

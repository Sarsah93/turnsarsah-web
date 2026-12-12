# 설정: 저장(user://gapday.cfg 의 [settings] 구역)·적용·오디오 버스·진동·백그라운드 음소거·저사양 모드
# 자동 로드(Settings). 값이 바뀌면 changed 신호 → 화면/오디오가 다시 맞춘다.
extends Node

signal changed
signal picture_changed # 밝기·명암·채도 (슬라이더를 끄는 중에도 바로 반영)

const CFG_PATH := "user://gapday.cfg"
const BUSES := ["BGM", "SFX", "Voice"]

# 기본값 (키 = 저장 이름)
const DEFAULTS := {
	"vol_master": 0.8,
	"vol_bgm": 0.6,
	"vol_sfx": 0.8,
	"vol_voice": 0.7,
	"mute_master": false,     # 소리별 켜기/끄기 (끄면 음량 값은 그대로 두고 소리만 끔)
	"mute_bgm": false,
	"mute_sfx": false,
	"mute_voice": false,
	"vibration": true,
	"fx_reduced": false,     # 연출 줄이기: 화면 흔들림·멈춤·확대 끔
	"fps": 0,                # 0 = 자동(화면 주사율에 맞춘 최대, 수직동기), 60, 30
	"low_end": false,        # 저사양: 그림자·안티에일리어싱 끔, 3D 해상도 낮춤, 30fps
	"colorblind": false,     # 색약 모드: 색 대신 모양·명암으로 구분되는 팔레트
	"brightness": 1.0,       # 3D 화면 밝기 (눈 맵 같은 밝은 섬이 눈부실 때 낮춤)
	"contrast": 1.0,         # 3D 화면 명암
	"saturation": 1.0,       # 3D 화면 채도
	"dmg_meter": true,       # 전투 중 피해량 막대
	"speed": 1.0,            # 기본 전투 속도
	"analytics": false,      # 익명 통계 보내기(직접 켠 사람만, 기본 꺼짐)
	"anon_id": "",           # 익명 통계 번호(켤 때 무작위로 만들고 끄면 지움)
	"difficulty": "normal",  # 봇 난이도: easy / normal / hard / nightmare / mixed(골고루)
	"exp": "",               # 첫 실행 질문 "오토배틀러 해 봤어?" 답: "" 아직 / new 처음 / vet 해 봄 / skip 건너뜀
	"land_icon": "crest_06", # 진영 아이콘 모양 (FactionIcon.SHORTLIST 중 하나, 시안 비교용)
	"lang": "",              # "" = 기기 언어
	"nickname": "",          # 온라인 대전에서 보이는 이름 ("" = 처음 들어갈 때 하나 지어 줌)
	"server_url": "",        # 온라인 서버 주소 ("" = 기본값)
}

var values := {}
var _bg_muted := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	load_cfg()
	apply()

func _ensure_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")

func load_cfg() -> void:
	var c := SaveFile.cfg()
	values = {}
	for k in DEFAULTS:
		values[k] = SaveFile.val(c, "settings", k, DEFAULTS[k])

func save_cfg() -> void:
	var c := SaveFile.cfg()
	for k in values:
		c.set_value("settings", k, values[k])
	SaveFile.save()

func get_v(k: String) -> Variant:
	return values.get(k, DEFAULTS.get(k))

func set_v(k: String, v: Variant) -> void:
	if values.get(k) == v:
		return
	values[k] = v
	save_cfg()
	apply()
	changed.emit()

func apply() -> void:
	_set_vol("Master", float(get_v("vol_master")))
	_set_vol("BGM", float(get_v("vol_bgm")), bool(get_v("mute_bgm")))
	_set_vol("SFX", float(get_v("vol_sfx")), bool(get_v("mute_sfx")))
	_set_vol("Voice", float(get_v("vol_voice")), bool(get_v("mute_voice")))
	var fps: int = int(get_v("fps"))
	if bool(get_v("low_end")) and (fps == 0 or fps > 30):
		fps = 30
	Engine.max_fps = fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var vp := get_viewport()
	if vp:
		var low: bool = get_v("low_end")
		# 웹 터치 화면(휴대폰·태블릿): 화면 배율이 높아 계단이 잘 안 보이고 GPU 메모리가 빠듯하다(iOS 는 넘치면 WebGL 을 잃는다)
		# → 안티에일리어싱 끄고 해 그림자 지도를 4096 → 2048 로
		var touch := touch_web()
		vp.msaa_3d = Viewport.MSAA_DISABLED if low or touch else Viewport.MSAA_2X
		RenderingServer.directional_shadow_atlas_set_size(2048 if touch else 4096, true)
		vp.scaling_3d_scale = 0.75 if low else 1.0
		vp.positional_shadow_atlas_size = 0 if low else 2048
	picture_changed.emit()

## 3D 환경에 밝기·명암·채도 적용 (모두 기본값이면 보정 끔)
func apply_picture(e: Environment) -> void:
	var b := float(get_v("brightness"))
	var c := float(get_v("contrast"))
	var s := float(get_v("saturation"))
	e.adjustment_enabled = not (is_equal_approx(b, 1.0) and is_equal_approx(c, 1.0) and is_equal_approx(s, 1.0))
	e.adjustment_brightness = b
	e.adjustment_contrast = c
	e.adjustment_saturation = s

func _set_vol(bus: String, v: float, muted := false) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	if bus == "Master":
		muted = bool(get_v("mute_master")) or _bg_muted
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001 or muted)

## 짧은 진동 (휴대폰에서만, 설정에서 끌 수 있음)
func vibrate(ms: int) -> void:
	if not bool(get_v("vibration")):
		return
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		Input.vibrate_handheld(ms)

func fx_full() -> bool:
	return not bool(get_v("fx_reduced"))

## 웹에서 손가락으로 쓰는 화면인지 (한 번만 묻는다)
var _touch_web = null
func touch_web() -> bool:
	if _touch_web == null:
		_touch_web = OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(window.matchMedia && matchMedia('(pointer: coarse)').matches)", true))
	return _touch_web

func low_end() -> bool:
	return bool(get_v("low_end"))

func colorblind() -> bool:
	return bool(get_v("colorblind"))

# 앱이 뒤로 가면(다른 앱·홈·화면 꺼짐) 소리를 끄고, 돌아오면 다시 켠다
# 웹: 포커스 신호는 휴대폰 브라우저에서 들어오다 말 때가 있어(주소창 등) 소리가 꺼진 채 남을 수 있다
#     → 웹에서는 '탭이 실제로 가려졌는지(document.hidden)'만 보고 판단한다.
func _notification(what: int) -> void:
	if OS.has_feature("web"):
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_set_bg_muted(true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_set_bg_muted(false)

func _set_bg_muted(m: bool) -> void:
	if _bg_muted == m:
		return
	_bg_muted = m
	_set_vol("Master", float(get_v("vol_master")))

var _web_t := 0.0
func _process(dt: float) -> void:
	if not OS.has_feature("web"):
		set_process(false)
		return
	_web_t += dt
	if _web_t < 0.5:
		return
	_web_t = 0.0
	_set_bg_muted(bool(JavaScriptBridge.eval("document.hidden", true)))

## 모든 저장 기록(설정 제외) 지우기: 튜토리얼·도감·전적
func reset_progress() -> void:
	var c := SaveFile.cfg()
	for s in c.get_sections():
		if s != "settings":
			c.erase_section(s)
	SaveFile.save()
	Records.reload()
	Story.reload()
	Cosmetics.reload()

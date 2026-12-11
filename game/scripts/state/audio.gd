# 소리: 배경음(교차 페이드) · 효과음(플레이어 묶음, 같은 소리 겹침 제한) · 옹알이 목소리
# 음원은 전부 tools/audio/synth.py 로 합성한 오리지널 (assets/audio/*)
extends Node

const SFX_DIR := "res://assets/audio/sfx/%s.ogg"
const BGM_DIR := "res://assets/audio/bgm/%s.ogg"
const VOICE_DIR := "res://assets/audio/voice/%s.ogg"
const SFX_POOL := 14
const VOICE_POOL := 6
const VOWELS := ["a", "e", "i", "o", "u"]
const CONS := ["", "p", "m", "t"]

# 소리별 기본 음량(dB): 합성 음원의 체감 크기 차이를 맞춤
const GAIN := {"error": -8.0, "timer_tick": -6.0, "ui_click": -4.0, "hit": -5.0, "hit2": -5.0, "hit_magic": -6.0,
	"shoot": -8.0, "miss": -6.0, "card_flick": -6.0, "slow": -8.0, "poison": -6.0, "bleed": -6.0}

var _cache := {}
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_i := 0
var _voice: Array[AudioStreamPlayer] = []
var _voice_i := 0
var _last := {}          # 이름 → 마지막 재생 시각(ms): 같은 소리 폭주 방지
var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _bgm_name := ""
var _cur: AudioStreamPlayer
var _tw: Tween
var enabled := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 헤드리스(테스트·시뮬)에서는 소리 없이
	enabled = DisplayServer.get_name() != "headless"
	for i in SFX_POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx.append(p)
	for i in VOICE_POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Voice"
		add_child(p)
		_voice.append(p)
	_bgm_a = AudioStreamPlayer.new()
	_bgm_b = AudioStreamPlayer.new()
	for p in [_bgm_a, _bgm_b]:
		p.bus = "BGM"
		p.volume_db = -80.0
		add_child(p)
	if enabled:
		Game.screen_changed.connect(func(_s): _pick_bgm())
		Game.changed.connect(_pick_bgm)

func _stream(fmt: String, name: String, loop := false) -> AudioStream:
	var path := fmt % name
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = loop
	_cache[path] = s
	return s

## 효과음. pitch = 재생 속도(높낮이), min_gap_ms = 같은 소리 최소 간격
func sfx(name: String, pitch := 1.0, db := 0.0, min_gap_ms := 45) -> void:
	if not enabled or not _web_live:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -10000)) < min_gap_ms:
		return
	_last[name] = now
	var s := _stream(SFX_DIR, name)
	if s == null:
		return
	var p := _sfx[_sfx_i]
	_sfx_i = (_sfx_i + 1) % SFX_POOL
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.volume_db = db + float(GAIN.get(name, 0.0))
	p.play()

# ───────────────────────── 옹알이 ─────────────────────────
## 유닛 목소리 높이: 몸집(체형)과 종류별 고유 흔들림. 작을수록 높다.
static func voice_pitch(def_id: String) -> float:
	if not Defs.unit_map.has(def_id):
		return 1.2
	var d: Dictionary = Defs.unit(def_id)
	var body: String = d.model.get("body", "bean")
	var base: float = {"blob": 1.45, "bird": 1.4, "bot": 1.3, "spider": 1.25, "bean": 1.2, "serpent": 1.05, "quad": 1.0, "golem": 0.78, "legend": 1.35, "lava": 1.15}.get(body, 1.15)
	var h := float(hash(def_id) % 1000) / 1000.0
	return base * (0.92 + h * 0.16) / pow(float(d.model.get("scale", 1.0)), 0.6)

## mood: happy(끝을 올림) / sad(내려감) / excited(빠르고 높게) / hurt(짧게 떨어짐) / talk(보통)
func babble(def_id: String, mood := "talk", n := -1) -> void:
	if not enabled or not _web_live:
		return
	var key := "voice:" + def_id
	var now := Time.get_ticks_msec()
	if now - int(_last.get(key, -10000)) < 600:
		return
	_last[key] = now
	var base := voice_pitch(def_id)
	var count: int = n if n > 0 else {"happy": 3, "sad": 3, "excited": 4, "hurt": 2, "talk": 3}.get(mood, 3)
	var gap := 0.085 if mood != "excited" else 0.07
	var h := hash(def_id)
	for i in count:
		var k := float(i) / maxf(1.0, count - 1.0)
		var bend := 1.0
		match mood:
			"happy": bend = 1.0 + 0.25 * k
			"sad": bend = 1.05 - 0.25 * k
			"excited": bend = 1.15 + 0.1 * sin(i * 2.0)
			"hurt": bend = 1.1 - 0.35 * k
		var syl: String = CONS[(h + i * 7) % CONS.size()] + VOWELS[(h / 3 + i * 3 + randi() % 2) % VOWELS.size()]
		_say_later(syl, base * bend * randf_range(0.96, 1.04), gap * i)

func _say_later(syl: String, pitch: float, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, true, false, true).timeout
	if not _web_live:
		return
	var s := _stream(VOICE_DIR, "syl_" + syl)
	if s == null:
		return
	var p := _voice[_voice_i]
	_voice_i = (_voice_i + 1) % VOICE_POOL
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.4, 3.0)
	p.volume_db = -3.0
	p.play()

# 웹: 브라우저 오디오(AudioContext)가 잠든(suspended) 동안 소리를 틀면, 그 소리는 끝나지 않은 채로
#     Web Audio 노드가 계속 쌓여 탭 메모리가 초당 수 MB씩 불어난다
#     (엔드리스 딜 20스테이지쯤 크롬 'Out of Memory' 의 원인). → 깨어 있을 때만 틀고, 깨어나면 배경음을 다시.
const _JS_AUDIO_LIVE := "(function(){var a=window.__gapdayAudio;if(!a||!a.length)return true;for(var i=0;i<a.length;i++){if(a[i].state==='running')return true}return false})()"
var _web_live := true
var _live_t := 0.0

func _process(dt: float) -> void:
	if not OS.has_feature("web") or not enabled:
		set_process(false)
		return
	_live_t -= dt
	if _live_t > 0.0:
		return
	_live_t = 0.25
	var live := bool(JavaScriptBridge.eval(_JS_AUDIO_LIVE, true))
	if live == _web_live:
		return
	_web_live = live
	if live:
		_restart_bgm()
	else:
		for p in _sfx + _voice:
			p.stop()

# 웹: 브라우저는 화면을 처음 누르기 전에 시작한 소리를 버린다(타이틀 배경음이 안 들리던 원인)
#     → 첫 입력 때 지금 배경음을 다시 튼다.
var _gesture := false
func _input(e: InputEvent) -> void:
	if _gesture or not enabled or not OS.has_feature("web"):
		return
	if (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey) and e.is_pressed():
		_gesture = true
		_restart_bgm()

func _restart_bgm() -> void:
	await get_tree().create_timer(0.2).timeout # 브라우저 오디오가 깨어날 틈
	var n := _bgm_name
	_bgm_name = ""
	if n == "":
		_pick_bgm()
	else:
		play_bgm(n, 0.3)

# ───────────────────────── 배경음 ─────────────────────────
func _pick_bgm() -> void:
	var want := "title"
	match Game.screen:
		"title", "map", "story", "wardrobe", "online": want = "title"
		"result", "story_result": want = "result"
		"game":
			if Game.combat != null:
				if Game.info.get("kind", "") == "boss":
					var bs: String = Defs.unit(Game.boss.unit).sector if not Game.boss.is_empty() else Game.sector()
					want = "boss_" + (bs if bs in ["meadow", "desert", "forest", "cave", "swamp"] else "meadow")
				else:
					want = "combat"
			else:
				want = "planning"
	play_bgm(want)

func play_bgm(name: String, fade := 0.8) -> void:
	if name == _bgm_name or not enabled:
		return
	if not _web_live: # 깨어나면 _restart_bgm 이 이 곡을 튼다
		_bgm_name = name
		return
	var s := _stream(BGM_DIR, name, true)
	if s == null:
		return
	_bgm_name = name
	var old := _cur
	var nw := _bgm_b if _cur == _bgm_a else _bgm_a
	nw.stream = s
	nw.volume_db = -40.0
	nw.play()
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(nw, "volume_db", 0.0, fade)
	if old:
		_tw.tween_property(old, "volume_db", -60.0, fade)
		_tw.chain().tween_callback(old.stop)
	_cur = nw

# 저장 파일 하나(user://gapday.cfg)를 모든 기록이 함께 쓴다: 설정·튜토리얼·도감/통계·원정·꾸미기.
# 안전장치
#  - 무결성: 내용 전체에 서명(HMAC-SHA256)을 붙여 저장. 깨지거나 손으로 고친 파일은 알아챈다.
#  - 백업: 저장할 때마다 직전 정상본을 gapday.cfg.bak 으로 남긴다. 본 파일이 망가지면 백업으로 되살림.
#  - 원자적 쓰기: 임시 파일에 다 쓰고 다시 읽어 확인한 뒤에야 본 파일과 바꾼다(쓰는 중 꺼져도 안전).
#  - 형식 검사: 값의 자료형이 기대와 다르면 기본값을 쓴다(망가진 값 때문에 멈추지 않게).
# 한계: 기기 안의 파일은 결국 그 기기 주인이 바꿀 수 있다. 서명은 '우연한 손상·가벼운 조작'을 막는 장치이고,
#       온라인 대전의 승패·칩·상점 같은 진짜 중요한 값은 전부 서버가 정한다(클라이언트 값은 믿지 않음).
class_name SaveFile
extends RefCounted

static var PATH := "user://gapday.cfg"   # 테스트는 use_path() 로 바꿔 씀
static var BAK := "user://gapday.cfg.bak"
static var TMP := "user://gapday.cfg.tmp"
const SIG_SECTION := "_integrity"
# 앱 안에 들어 있는 열쇠라 완벽한 비밀은 아니다(위 '한계' 참고).
const _K := "gd-7Q2v!suitling|gap^day#2026-hand"

## 마지막으로 읽었을 때의 상태: ok | legacy(서명 없는 옛 파일) | restored(백업으로 복구) | reset(복구 불가 → 진행 기록 초기화) | new
static var load_state := "new"
static var _cfg: ConfigFile

static func cfg() -> ConfigFile:
	if _cfg == null:
		_cfg = _load()
	return _cfg

## 메모리의 내용을 서명해서 안전하게 저장
static func save() -> void:
	var c := cfg()
	if c.has_section(SIG_SECTION):
		c.erase_section(SIG_SECTION)
	var sig := _sign(c.encode_to_text())
	c.set_value(SIG_SECTION, "sig", sig)
	c.set_value(SIG_SECTION, "v", 1)
	var err := c.save(TMP)
	c.erase_section(SIG_SECTION)
	if err != OK:
		push_warning("save failed (%d)" % err)
		return
	# 임시 파일을 다시 읽어 확인한 뒤에 바꿔 끼운다
	var check := ConfigFile.new()
	if check.load(TMP) != OK or _verify(check) != "ok":
		push_warning("save verify failed")
		return
	var d := DirAccess.open("user://")
	if d == null:
		return
	if d.file_exists(PATH.get_file()):
		var cur := ConfigFile.new()
		if cur.load(PATH) == OK and _verify(cur) in ["ok", "legacy"]: # 정상본만 백업으로
			d.copy(PATH, BAK)
	if d.rename(TMP, PATH) != OK:
		d.remove(PATH.get_file())
		d.rename(TMP, PATH)

## 테스트용: 다음 cfg() 때 다시 읽게
static func drop_cache() -> void:
	_cfg = null

## 테스트용: 다른 파일로 (원래 저장을 건드리지 않게)
static func use_path(p: String) -> void:
	PATH = p
	BAK = p + ".bak"
	TMP = p + ".tmp"
	_cfg = null

## 자료형이 기본값과 같을 때만 그 값을, 아니면 기본값 (숫자끼리는 서로 바꿔 줌)
static func val(c: ConfigFile, section: String, key: String, default: Variant) -> Variant:
	var v: Variant = c.get_value(section, key, default)
	var td := typeof(default)
	var tv := typeof(v)
	if td == TYPE_NIL or td == tv:
		return v
	if td == TYPE_FLOAT and tv == TYPE_INT:
		return float(v)
	if td == TYPE_INT and tv == TYPE_FLOAT:
		return int(v)
	push_warning("save: %s/%s has wrong type, using default" % [section, key])
	return default

# ───────────────────────── 내부 ─────────────────────────
static func _sign(text: String) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _K.to_utf8_buffer(), text.to_utf8_buffer()).hex_encode()

## "ok" 서명 맞음 / "legacy" 서명 없음(이 기능 전의 저장) / "bad" 서명 틀림. 확인 후 서명 구역은 지운다.
static func _verify(c: ConfigFile) -> String:
	if not c.has_section(SIG_SECTION):
		return "legacy"
	var sig := str(c.get_value(SIG_SECTION, "sig", ""))
	c.erase_section(SIG_SECTION)
	return "ok" if sig == _sign(c.encode_to_text()) else "bad"

static func _load() -> ConfigFile:
	var c := ConfigFile.new()
	if not FileAccess.file_exists(PATH):
		load_state = "new"
		var b0 := ConfigFile.new()
		if FileAccess.file_exists(BAK) and b0.load(BAK) == OK and _verify(b0) == "ok": # 본 파일만 사라졌으면 백업으로
			load_state = "restored"
			return b0
		return c
	var err := c.load(PATH)
	var st := _verify(c) if err == OK else "bad"
	if st == "ok" or st == "legacy":
		load_state = st
		return c
	# 깨졌거나 고쳐진 파일 → 백업으로
	var b := ConfigFile.new()
	if FileAccess.file_exists(BAK) and b.load(BAK) == OK and _verify(b) in ["ok", "legacy"]:
		push_warning("save file invalid → restored from backup")
		load_state = "restored"
		return b
	# 백업도 없으면: 설정만 살리고 진행 기록은 새로 시작
	push_warning("save file invalid and no backup → progress reset")
	load_state = "reset"
	var fresh := ConfigFile.new()
	if err == OK and c.has_section("settings"):
		for k in c.get_section_keys("settings"):
			fresh.set_value("settings", k, c.get_value("settings", k))
	return fresh

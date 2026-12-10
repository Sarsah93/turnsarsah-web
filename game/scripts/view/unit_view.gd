# 보드 위 유닛 1체: 치비 모델 + 카드 + 애니메이션(대기·공격·피격·스킬·사망)
class_name UnitView
extends Node3D

const STAR_SCALE := [1.0, 1.0, 1.2, 1.37, 1.52]
## 카드 표시 방식(시안 비교용): "floor" = 발 앞 바닥에 눕힌 카드, "tag" = 머리 위 작은 숫자표(오버레이), "side" = 옆에 세운 카드(이전)
static var card_style := "tag"

var uid := ""
var def_id := ""
var skin := ""
var star := 1
var model: Node3D
var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var wings: Array = []
var weapon: Node3D            # 손에 든 무기 (던지기 연출에서 잠깐 숨김)
var mat: ShaderMaterial
var height := 1.0
var card: Sprite3D
var t := 0.0
var phase_off := 0.0
var facing := 0.0             # 목표 회전(y)
var lunge := 0.0              # 공격 돌진 0..1
var lunge_dir := Vector3.BACK
var flash := 0.0
var cast_pulse := 0.0
var cast_motion := ""          # 스킬 몸동작 (SkillFx 의 motion id). "" = 예전 빙글
var cast_t := -1.0             # 몸동작 경과 시간 (-1 = 안 함)
var wing_boost := 0.0          # 날갯짓 빠르게 (날기 몸동작)
var dead := false
var dead_t := 0.0
var lifted := false
var highlight := Color(0, 0, 0, 0)
var ring: MeshInstance3D
var body_y0 := 0.0
var base_scale := 1.0          # 모델 기본 크기 × 별
var extra_scale := 1.0         # 보스 1.55 / 벤치 0.86 등
var target := Vector3.ZERO     # 준비 단계 목표 위치
var show_card := true
var walk := 0.0                # 이동 중 깡총 0..1
var jump_t := -1.0             # 타이틀에서 눌렀을 때 점프 (경과 시간, -1 = 안 함)
var aura := {}                 # 스킨 상시 효과 (SkillFx.SKIN_LOOK): mote 색 · fall · prop · floor
var aura_on := true            # 끄고 싶은 곳(초상화 등)에서 false
var _aura_t := 0.0
var _aura_items: Array = []    # {node, t, life, from, to}

func setup(p_uid: String, p_def: String, p_star: int, p_skin := "") -> UnitView:
	uid = p_uid
	def_id = p_def
	star = p_star
	skin = p_skin
	name = "U_" + uid
	model = Chibi.build_unit(def_id, skin)
	aura = SkillFx.look(skin)
	add_child(model)
	var s: float = STAR_SCALE[clampi(star, 1, 4)]
	base_scale = float(Defs.unit(def_id).model.get("scale", 1.0)) * s
	model.scale = Vector3.ONE * base_scale
	height = float(model.get_meta("height")) * s
	body = model.get_meta("body")
	body_y0 = body.position.y
	head = model.get_meta("head")
	arm_l = model.get_meta("arm_l") if model.has_meta("arm_l") else null
	arm_r = model.get_meta("arm_r") if model.has_meta("arm_r") else null
	wings = model.get_meta("wings")
	weapon = model.get_meta("weapon") if model.has_meta("weapon") else null
	mat = model.get_meta("material")
	phase_off = randf() * TAU
	# 카드 (발 앞쪽, 항상 카메라를 향함)
	var d: Dictionary = Defs.unit(def_id)
	card = Sprite3D.new()
	card.texture = TexCache.card(d.rank, d.suit)
	card.pixel_size = 0.0042
	card.no_depth_test = false
	card.shaded = false
	card.render_priority = 1
	if card_style == "floor":
		card.pixel_size = 0.0046
		card.top_level = true   # 유닛이 돌아도 카드는 늘 카메라 쪽으로 반듯하게 누워 있음
	else:
		card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		card.position = Vector3(0.36, 0.28, 0.22)
	add_child(card)
	# 발밑 링 (족보 참여·선택 표시)
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.36
	tm.outer_radius = 0.46
	tm.rings = 24
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale = Vector3(1, 0.15, 1)
	ring.position.y = 0.03
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color.WHITE
	ring.material_override = rm
	ring.visible = false
	add_child(ring)
	return self

func top_y() -> float:
	return height * extra_scale + 0.1

## 시너지 패널에 마우스를 올렸을 때: 그 시너지 영향을 받는 유닛에 색 기둥 (null = 끔)
var _pillar: MeshInstance3D
var _pillar_t := 0.0

func set_pillar(c: Variant) -> void:
	if c == null:
		if _pillar:
			_pillar.visible = false
		return
	if _pillar == null:
		_pillar = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.5
		cm.height = 2.4
		cm.cap_top = false
		cm.cap_bottom = false
		cm.radial_segments = 24
		_pillar.mesh = cm
		_pillar.position.y = 1.2
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var g := Gradient.new() # 아래(진함) → 위(투명)
		g.set_color(0, Color(1, 1, 1, 0.0))
		g.set_color(1, Color(1, 1, 1, 1.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		gt.width = 4
		gt.height = 64
		m.albedo_texture = gt
		_pillar.material_override = m
		_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var disc := MeshInstance3D.new() # 발밑 색 원판
		var dm := CylinderMesh.new()
		dm.top_radius = 0.52
		dm.bottom_radius = 0.52
		dm.height = 0.02
		dm.radial_segments = 24
		disc.mesh = dm
		disc.position.y = -1.17
		var d_m := StandardMaterial3D.new()
		d_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		d_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		d_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		disc.material_override = d_m
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pillar.add_child(disc)
		add_child(_pillar)
	_pillar.visible = true
	_pillar_t = 0.0
	var col: Color = c
	(_pillar.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.6)
	(_pillar.get_child(0) as MeshInstance3D).material_override.albedo_color = Color(col.r, col.g, col.b, 0.55)

func set_ring(c: Variant) -> void:
	if c == null:
		ring.visible = false
	else:
		ring.visible = true
		(ring.material_override as StandardMaterial3D).albedo_color = c

## 모델 앞(+z)으로 돌진. 원거리는 살짝만.
func attack(ranged := false) -> void:
	lunge = 1.0
	lunge_dir = Vector3(0, 0, 0.18 if ranged else 1.0)

func hit() -> void:
	flash = 1.0

## 제자리 점프 (착지 때 살짝 찌그러짐)
func jump() -> void:
	jump_t = 0.0

func cast(motion := "") -> void:
	if motion == "" or not MOTION_LEN.has(motion):
		cast_pulse = 1.0
		cast_motion = ""
		cast_t = -1.0
		return
	cast_motion = motion
	cast_t = 0.0
	if motion in ["flap", "float"]:
		wing_boost = 1.0

## 스킬 몸동작 길이(초). 모양은 _motion() — 모델 앞이 +z, 팔 rotation.x 음수 = 앞·위로
const MOTION_LEN := {
	"swing": 0.55, "slam": 0.7, "dash": 0.5, "leap": 0.75, "roar": 0.8, "throw": 0.55, "wiggle": 0.7,
	"curl": 0.75, "bounce": 0.9, "flap": 0.9, "float": 1.0, "nod": 0.8, "drum": 0.9, "tail_whip": 0.6,
	"coil": 0.6, "nap": 1.1, "hug": 0.8, "kiss": 0.6, "stomp": 0.7, "roll": 0.7, "vanish": 0.8,
	"glitch": 0.7, "aim": 0.6, "spin2": 0.6, "jab": 0.55, "jab3": 0.75, "headbutt": 0.55,
}

static func _eo(x: float) -> float: # ease out
	x = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)

static func _seg(k: float, a: float, b: float) -> float: # k 를 [a,b] 구간 0..1 로
	return clampf((k - a) / (b - a), 0.0, 1.0)

## 몸동작 한 프레임: p 위치, r 회전, s 크기 배율, al/ar 팔 추가 각
static func _motion(m: String, k: float) -> Dictionary:
	var p := Vector3.ZERO
	var r := Vector3.ZERO
	var s := Vector3.ONE
	var al := 0.0
	var ar := 0.0
	var sk := sin(k * PI)
	match m:
		"swing": # 뒤로 젖혔다가 크게 내려 베기
			var w := _seg(k, 0.0, 0.35)
			var q := _seg(k, 0.35, 1.0)
			var e := minf(1.0, q * 4.0)
			r.x = lerpf(-0.35 * w, 0.32, e) * (1.0 - q * 0.9) if q > 0.0 else -0.35 * w
			ar = (0.9 * w) if q <= 0.0 else lerpf(0.9, -2.3, e) * (1.0 - q)
			p.z = 0.28 * sin(q * PI)
		"slam": # 펄쩍 올라 두 팔로 내려찍기
			var u := _seg(k, 0.0, 0.4)
			var d := _seg(k, 0.4, 0.55)
			var l := _seg(k, 0.55, 1.0)
			p.y = 0.55 * sin(u * PI / 2.0) * (1.0 - d)
			r.x = -0.3 * u * (1.0 - d) + 0.35 * d * (1.0 - l)
			al = -2.6 * u * (1.0 - d) - 0.6 * d * (1.0 - l)
			ar = al
			var sq := sin(l * PI) * 0.28 if d >= 1.0 else 0.0
			s = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
		"dash": # 쌩 달려들었다 복귀
			p.z = 0.75 * sin(_eo(k) * PI)
			r.x = 0.35 * sk
			s = Vector3(1.0 - 0.08 * sk, 1.0 - 0.05 * sk, 1.0 + 0.18 * sk)
			ar = -1.4 * sk
		"leap": # 앞으로 크게 뛰어올랐다 착지
			var j := _seg(k, 0.0, 0.8)
			p.z = 0.9 * sin(j * PI)
			p.y = 1.0 * sin(j * PI)
			r.x = 0.5 * sin(j * PI) - 0.2 * (1.0 - j)
			var l := _seg(k, 0.8, 1.0)
			var sq := sin(l * PI) * 0.25
			s = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
			al = -1.8 * sin(j * PI)
			ar = al
		"roar": # 젖히고 몸을 부풀려 부르르
			var b := _seg(k, 0.0, 0.3)
			var h := _seg(k, 0.3, 0.85)
			var e := _seg(k, 0.85, 1.0)
			r.x = -0.35 * b * (1.0 - e)
			r.z = sin(k * 70.0) * 0.07 * h * (1.0 - e)
			var g := 0.18 * b * (1.0 - e)
			s = Vector3.ONE * (1.0 + g)
			al = -2.7 * b * (1.0 - e)
			ar = al
		"throw": # 몸을 비틀어 감았다 휙
			var w := _seg(k, 0.0, 0.4)
			var q := _seg(k, 0.4, 1.0)
			r.y = -0.6 * w + 0.95 * _eo(q * 2.0) * (1.0 - q)
			ar = 1.7 * w * (1.0 - q) - 2.2 * sin(q * PI)
			r.x = -0.15 * w + 0.25 * sin(q * PI)
		"wiggle": # 좌우로 들썩들썩
			r.z = sin(k * TAU * 4.0) * 0.32 * (1.0 - k)
			p.y = absf(sin(k * TAU * 2.0)) * 0.14
			al = -1.6 * sk + sin(k * TAU * 4.0) * 0.6
			ar = -1.6 * sk - sin(k * TAU * 4.0) * 0.6
		"curl": # 움츠려 웅크렸다 뿅
			var c := _eo(_seg(k, 0.0, 0.55))
			var o := _seg(k, 0.55, 1.0)
			var pop := sin(o * PI)
			s = Vector3(1.0 + 0.16 * c * (1.0 - o) - 0.05 * pop, 1.0 - 0.32 * c * (1.0 - o) + 0.18 * pop, 1.0 + 0.16 * c * (1.0 - o) - 0.05 * pop)
			r.x = 0.2 * c * (1.0 - o)
			al = 0.8 * c * (1.0 - o)
			ar = al
		"bounce": # 말랑 세 번 통통
			var ph := k * 3.0
			var f := ph - floorf(ph)
			p.y = sin(f * PI) * 0.45 * (1.0 - k * 0.45)
			var contact := 1.0 - clampf(sin(f * PI) * 3.0, 0.0, 1.0)
			s = Vector3(1.0 + 0.22 * contact, 1.0 - 0.25 * contact + 0.1 * sin(f * PI), 1.0 + 0.22 * contact)
		"flap": # 날갯짓하며 떠올랐다 내려옴
			p.y = 0.65 * sk
			r.x = -0.2 * sk
			al = -2.0 * sk
			ar = al
		"float": # 둥실 떠서 살랑
			p.y = 0.6 * sk
			r.y = sin(k * TAU * 1.5) * 0.6
			s = Vector3.ONE * (1.0 + 0.1 * sk)
			al = -1.2 * sk
			ar = al
		"nod": # 고개 끄덕 (점잖게)
			r.x = sin(k * TAU * 2.0) * 0.2 * (1.0 - k)
			p.y = 0.12 * sk
			s.y = 1.0 + 0.08 * sk
		"drum": # 양팔 번갈아 둥둥
			al = -1.8 * sk - sin(k * TAU * 5.0) * 0.9
			ar = -1.8 * sk + sin(k * TAU * 5.0) * 0.9
			p.y = absf(sin(k * TAU * 5.0)) * 0.08
		"tail_whip": # 낮게 웅크려 한 바퀴 휩쓸기
			r.y = TAU * _eo(k)
			s = Vector3(1.08, 0.86, 1.08) * 1.0
			s = Vector3.ONE.lerp(s, sk)
		"coil": # 움츠렸다 확 튀어나감
			var w := _eo(_seg(k, 0.0, 0.4))
			var q := _seg(k, 0.4, 1.0)
			p.z = -0.2 * w * (1.0 - q) + 0.6 * sin(q * PI)
			r.x = -0.25 * w * (1.0 - q) + 0.3 * sin(q * PI)
			s = Vector3(1.0 + 0.1 * w * (1.0 - q) - 0.08 * sin(q * PI), 1.0 - 0.15 * w * (1.0 - q), 1.0 - 0.1 * w * (1.0 - q) + 0.25 * sin(q * PI))
		"nap": # 옆으로 기울어 꾸벅 (숨쉬기)
			r.z = 0.42 * sin(minf(1.0, k * 1.3) * PI)
			s = Vector3.ONE * (1.0 + 0.07 * sin(k * TAU * 2.0))
			r.x = 0.12 * sk
		"hug": # 두 팔 벌려 꼬옥
			p.z = 0.32 * sk
			al = -1.7 * sk
			ar = al
			var sq := sin(_seg(k, 0.35, 0.8) * PI) * 0.14
			s = Vector3(1.0 - sq, 1.0 + sq * 0.6, 1.0 - sq)
		"kiss": # 쪽! 앞으로 콩 두 번
			p.z = 0.5 * sk
			r.x = 0.35 * absf(sin(k * TAU))
			s.y = 1.0 + 0.1 * sk
		"stomp": # 쿵쿵 두 번
			var ph := k * 2.0
			var f := ph - floorf(ph)
			var side := -1.0 if ph < 1.0 else 1.0
			p.y = 0.18 * sin(f * PI) if f < 0.7 else 0.0
			r.z = side * 0.16 * sin(f * PI)
			var land := sin(clampf((f - 0.7) / 0.3, 0.0, 1.0) * PI) * 0.2
			s = Vector3(1.0 + land, 1.0 - land, 1.0 + land)
		"roll": # 앞으로 데굴 구르기
			r.x = TAU * _eo(k)
			p.z = 0.65 * sk
			p.y = 0.35 * sk
			s = Vector3.ONE * (1.0 - 0.15 * sk)
		"vanish": # 그림자 속으로 사라졌다 앞에서 튀어나옴
			var a := _seg(k, 0.0, 0.35)
			var b := _seg(k, 0.55, 1.0)
			var f := (1.0 - a) if k < 0.55 else _eo(b)
			s = Vector3.ONE * maxf(0.001, f)
			p.z = 0.55 * (1.0 if k >= 0.55 else 0.0) * (1.0 - b)
		"glitch": # 지직지직 (조커)
			var on := fmod(k * 14.0, 1.0) < 0.5
			p.x = (0.12 if on else -0.12) * (1.0 - k)
			r.y = (0.5 if on else -0.4) * (1.0 - k)
			s = Vector3(1.0 + (0.15 if on else -0.1) * (1.0 - k), 1.0 + (-0.1 if on else 0.12) * (1.0 - k), 1.0)
		"aim": # 겨누고 뒤로 반동
			var w := _seg(k, 0.0, 0.5)
			var q := _seg(k, 0.5, 1.0)
			r.x = -0.22 * w * (1.0 - q)
			p.z = -0.18 * sin(q * PI)
			ar = -1.5 * w * (1.0 - q)
			al = -1.2 * w * (1.0 - q)
		"spin2": # 두 바퀴 회전베기
			r.y = TAU * 2.0 * _eo(k)
			s = Vector3(1.0 + 0.1 * sk, 1.0 - 0.06 * sk, 1.0 + 0.1 * sk)
			al = -1.4 * sk
			ar = al
		"jab": # 창 두 번 콕콕
			var ph := k * 2.0
			var f := ph - floorf(ph)
			p.z = 0.35 * sin(f * PI)
			ar = -2.0 * sin(f * PI)
			r.x = 0.15 * sin(f * PI)
		"jab3": # 세 번 콕콕콕
			var ph := k * 3.0
			var f := ph - floorf(ph)
			p.z = 0.32 * sin(f * PI)
			ar = -2.0 * sin(f * PI)
			r.x = 0.14 * sin(f * PI)
			r.y = (floorf(ph) - 1.0) * 0.18 # 찌를 때마다 살짝 다른 방향
		"headbutt": # 머리 숙여 박치기
			var w := _seg(k, 0.0, 0.35)
			var q := _seg(k, 0.35, 1.0)
			r.x = -0.2 * w * (1.0 - q) + 0.6 * sin(q * PI)
			p.z = -0.1 * w + 0.6 * sin(q * PI)
	return {"p": p, "r": r, "s": s, "al": al, "ar": ar}

## 무기를 잠깐 숨김 (던진 창이 날아가는 동안)
func hide_weapon(secs: float) -> void:
	if weapon == null:
		return
	weapon.visible = false
	get_tree().create_timer(secs, false).timeout.connect(func():
		if is_instance_valid(weapon): weapon.visible = true)

func hand_pos() -> Vector3:
	if weapon and weapon.is_inside_tree():
		return weapon.global_position
	return global_position + Vector3(0, height * extra_scale * 0.6, 0)

func die() -> void:
	dead = true
	dead_t = 0.0

func revive() -> void:
	dead = false
	model.visible = true
	dead_t = 0.0

func _process(dt: float) -> void:
	t += dt
	if _pillar and _pillar.visible:
		_pillar_t += dt
		var k := minf(1.0, _pillar_t / 0.18) # 솟아오르기
		_pillar.scale = Vector3(1.0 + 0.06 * sin(t * 5.0), k, 1.0 + 0.06 * sin(t * 5.0))
		_pillar.position.y = 1.2 * k
	var tt := t * 3.2 + phase_off
	if not aura.is_empty():
		_update_aura(dt)
	# 회전 보간
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 10.0))
	# 대기 모션
	if body:
		var hop := absf(sin(t * 14.0)) * 0.12 * walk
		body.position.y = body_y0 + absf(sin(tt)) * 0.035 + hop
		body.scale = Vector3(1.0 + sin(tt * 2) * 0.012, 1.0 - sin(tt * 2) * 0.012, 1.0)
	if head and head != body:
		head.rotation.z = sin(tt * 0.5) * 0.06
	# 스킬 몸동작
	var mo := {}
	if cast_t >= 0.0:
		cast_t += dt
		var ml: float = MOTION_LEN.get(cast_motion, 0.6)
		if cast_t >= ml:
			cast_t = -1.0
		else:
			mo = _motion(cast_motion, cast_t / ml)
	if arm_l: arm_l.rotation.x = sin(tt) * 0.25 + float(mo.get("al", 0.0))
	if arm_r: arm_r.rotation.x = -sin(tt) * 0.25 - lunge * 1.6 + float(mo.get("ar", 0.0))
	if wing_boost > 0.0:
		wing_boost = maxf(0.0, wing_boost - dt * 1.1)
	for w in wings:
		var side: float = w.get_meta("side")
		w.rotation.z = side * (-0.35 + sin(t * (14.0 + wing_boost * 16.0) + phase_off) * (0.35 + wing_boost * 0.2))
	# 공격 돌진
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - dt * 4.0)
	var k := sin(lunge * PI) * 0.28
	model.position = lunge_dir * k + (mo.get("p", Vector3.ZERO) as Vector3)
	var jsq := 0.0
	if jump_t >= 0.0:
		jump_t += dt
		var jk := jump_t / 0.5
		if jk < 1.0:
			model.position.y += sin(jk * PI) * 0.95
		elif jk < 1.35:
			jsq = sin((jk - 1.0) / 0.35 * PI) * 0.16 # 착지 찌그러짐
		else:
			jump_t = -1.0
	# 피격 하이라이트
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 6.0)
	mat.set_shader_parameter("flash", flash * 0.8)
	# 스킬 펄스
	if cast_pulse > 0.0:
		cast_pulse = maxf(0.0, cast_pulse - dt * 2.5)
	var base_s := base_scale * extra_scale
	if dead:
		dead_t += dt
		var f := clampf(1.0 - dead_t * 2.5, 0.0, 1.0)
		model.scale = Vector3.ONE * base_s * f
		model.position.y = (1.0 - f) * 0.6
		card.visible = show_card and card_style != "tag" and f > 0.05
		if f <= 0.0:
			model.visible = false
	else:
		var sq := flash * 0.1
		var ms: Vector3 = mo.get("s", Vector3.ONE)
		model.scale = Vector3(base_s * (1.0 + sq + jsq), base_s * (1.0 - sq - jsq + sin(cast_pulse * PI) * 0.18), base_s * (1.0 + sq + jsq)) * ms
		model.rotation = (mo.get("r", Vector3.ZERO) as Vector3) + Vector3(0.0, cast_pulse * TAU if cast_pulse > 0.0 else 0.0, 0.0)
		card.visible = show_card and card_style != "tag"
	if card_style == "floor" and card.visible:
		card.global_position = global_position + Vector3(0.0, 0.035, 0.46) * maxf(0.8, extra_scale)
		card.global_rotation = Vector3(-PI / 2 + 0.25, 0.0, 0.0)
		card.scale = Vector3.ONE * extra_scale

## 스킨 상시 효과: 발밑 은은한 빛 + 몸 주변 작은 알갱이 + (시즌) 가끔 작은 소품 하나
static var _aura_mesh: SphereMesh
static var _glow_tex: GradientTexture2D
var _glow: MeshInstance3D
var _prop_t := 3.0

func _make_glow() -> void:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.55))
		g.set_color(1, Color(1, 1, 1, 0.0))
		g.add_point(0.55, Color(1, 1, 1, 0.22))
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 64
		_glow_tex.height = 64
	_glow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	q.orientation = PlaneMesh.FACE_Y
	_glow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _glow_tex
	m.albedo_color = Color.html(str(aura.get("floor", "#ffffff")))
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_glow.material_override = m
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.position.y = 0.025
	add_child(_glow)

func _update_aura(dt: float) -> void:
	var i := _aura_items.size() - 1
	while i >= 0:
		var it: Dictionary = _aura_items[i]
		it.t += dt
		var m: Node3D = it.node
		var k: float = it.t / it.life
		if k >= 1.0 or not is_instance_valid(m):
			if is_instance_valid(m): m.queue_free()
			_aura_items.remove_at(i)
		else:
			m.global_position = global_position + (it.from as Vector3).lerp(it.to, k) + Vector3(sin(it.t * 3.0 + it.ph) * 0.08, 0, 0)
			m.scale = Vector3.ONE * float(it.sz) * (minf(1.0, sin(k * PI) * 2.5) if it.has("prop") else sin(k * PI))
			if it.has("prop"):
				m.rotation.y = it.t * 1.5
		i -= 1
	if _glow == null and aura.has("floor"):
		_make_glow()
	if _glow:
		_glow.visible = aura_on and not dead
		var pulse := 0.5 + 0.5 * sin(t * 1.6)
		(_glow.material_override as StandardMaterial3D).albedo_color.a = 0.55 + 0.25 * pulse
		_glow.scale = Vector3.ONE * extra_scale * (0.95 + 0.06 * pulse)
	_aura_t -= dt
	_prop_t -= dt
	if dead or not aura_on or not is_visible_in_tree() or not Settings.fx_full():
		return
	# 가끔 소품 하나 (시즌 스킨): 몸 옆에서 천천히 떠오르거나(눈송이는 내려옴) 사라짐
	if _prop_t <= 0.0 and aura.has("prop"):
		_prop_t = randf_range(4.0, 7.0)
		var pk: String = aura.prop
		var cols := {"snowflake": "#ffffff", "pumpkin": "#ff9f1c", "bat": "#3a2a4a", "heart": "#ff8fb8", "candy": "#ffb3d1"}
		var pn := Fx.prop(pk, Color.html(cols.get(pk, "#ffffff")))
		pn.top_level = true
		pn.scale = Vector3.ONE * 0.001 # 첫 프레임에 원래 크기(반지름 1)로 번쩍 보이지 않게
		add_child(pn)
		var hh := height * extra_scale
		var aa := randf() * TAU
		var o := Vector3(cos(aa), 0, sin(aa)) * 0.5
		var fall := pk == "snowflake"
		var f0 := o + Vector3(0, hh + 0.5 if fall else 0.35, 0)
		var f1 := o * 1.15 + Vector3(0, 0.15 if fall else hh + 0.6, 0)
		pn.global_position = global_position + f0
		_aura_items.append({"node": pn, "t": 0.0, "life": 2.6, "from": f0, "to": f1, "ph": randf() * TAU, "sz": 0.07, "prop": true})
	if _aura_t > 0.0 or _aura_items.size() >= 5:
		return
	_aura_t = randf_range(0.7, 1.3)
	if _aura_mesh == null:
		_aura_mesh = SphereMesh.new()
		_aura_mesh.radius = 1.0
		_aura_mesh.height = 2.0
		_aura_mesh.radial_segments = 8
		_aura_mesh.rings = 4
	var cols: Array = aura.get("mote", ["#ffffff"])
	var m := MeshInstance3D.new()
	m.mesh = _aura_mesh
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color.html(cols[randi() % cols.size()])
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	m.scale = Vector3.ONE * 0.001
	add_child(m)
	var h := height * extra_scale
	var a := randf() * TAU
	var r := 0.35 + randf() * 0.25
	var off := Vector3(cos(a) * r, 0, sin(a) * r)
	var falls: bool = aura.get("fall", false)
	var from := off + Vector3(0, h + 0.35, 0) if falls else off + Vector3(0, 0.2, 0)
	var to := off * 1.3 + Vector3(0, 0.1, 0) if falls else off * 1.2 + Vector3(0, h + 0.55, 0)
	m.global_position = global_position + from
	_aura_items.append({"node": m, "t": 0.0, "life": randf_range(1.6, 2.4), "from": from, "to": to, "ph": randf() * TAU, "sz": randf_range(0.025, 0.045)})

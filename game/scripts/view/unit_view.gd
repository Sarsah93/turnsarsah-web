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

func setup(p_uid: String, p_def: String, p_star: int, p_skin := "") -> UnitView:
	uid = p_uid
	def_id = p_def
	star = p_star
	skin = p_skin
	name = "U_" + uid
	model = Chibi.build_unit(def_id, skin)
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

func cast() -> void:
	cast_pulse = 1.0

func die() -> void:
	dead = true
	dead_t = 0.0

func revive() -> void:
	dead = false
	model.visible = true
	dead_t = 0.0

func _process(dt: float) -> void:
	t += dt
	var tt := t * 3.2 + phase_off
	# 회전 보간
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 10.0))
	# 대기 모션
	if body:
		var hop := absf(sin(t * 14.0)) * 0.12 * walk
		body.position.y = body_y0 + absf(sin(tt)) * 0.035 + hop
		body.scale = Vector3(1.0 + sin(tt * 2) * 0.012, 1.0 - sin(tt * 2) * 0.012, 1.0)
	if head and head != body:
		head.rotation.z = sin(tt * 0.5) * 0.06
	if arm_l: arm_l.rotation.x = sin(tt) * 0.25
	if arm_r: arm_r.rotation.x = -sin(tt) * 0.25 - lunge * 1.6
	for w in wings:
		var side: float = w.get_meta("side")
		w.rotation.z = side * (-0.35 + sin(t * 14.0 + phase_off) * 0.35)
	# 공격 돌진
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - dt * 4.0)
	var k := sin(lunge * PI) * 0.28
	model.position = lunge_dir * k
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
		model.scale = Vector3(base_s * (1.0 + sq + jsq), base_s * (1.0 - sq - jsq + sin(cast_pulse * PI) * 0.18), base_s * (1.0 + sq + jsq))
		model.rotation.y = cast_pulse * TAU if cast_pulse > 0.0 else 0.0
		card.visible = show_card and card_style != "tag"
	if card_style == "floor" and card.visible:
		card.global_position = global_position + Vector3(0.0, 0.035, 0.46) * maxf(0.8, extra_scale)
		card.global_rotation = Vector3(-PI / 2 + 0.25, 0.0, 0.0)
		card.scale = Vector3.ONE * extra_scale

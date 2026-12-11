# 3D 위에 그리는 2D 오버레이: 별·체력/마나 바·아이템 아이콘·떠오르는 숫자
# 매 프레임 _draw 로 한 번에 그린다(노드 수 최소화 → 모바일 친화).
class_name Overlay
extends Control

var world: Node3D   # World
var _floaters: Array = []   # {text, pos:Vector3, t, life, drift, color, size}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func floater(text: String, pos: Vector3, color: Color, size := 26, life := 0.9) -> void:
	if _floaters.size() > 60:
		_floaters.pop_front()
	_floaters.append({"text": text, "pos": pos, "t": 0.0, "life": life, "drift": randf_range(-15.0, 15.0), "color": color, "size": size})

func clear_floaters() -> void:
	_floaters.clear()

func _process(dt: float) -> void:
	var i := _floaters.size() - 1
	while i >= 0:
		_floaters[i].t += dt
		if _floaters[i].t >= _floaters[i].life:
			_floaters.remove_at(i)
		i -= 1
	queue_redraw()

func _draw() -> void:
	if world == null or not world.visible:
		return
	var cam: Camera3D = world.cam
	if cam == null:
		return
	var font := Style.font()
	var combat: Combat = Game.combat if Game.screen == "game" else null
	# 유닛 머리 위 정보
	for v in world.all_views():
		var uv: UnitView = v
		if not uv.visible or uv.dead or uv.lifted or not uv.is_inside_tree():
			continue
		var top := uv.global_position + Vector3(0, uv.top_y() + 0.1, 0)
		if cam.is_position_behind(top):
			continue
		var sp := cam.unproject_position(top)
		var f: Combat.Fighter = uv.get_meta("fighter") if uv.has_meta("fighter") else null
		var star_col: Color = [Color.WHITE, Color("#c8a27a"), Color("#c8d4e8"), Color("#ffd35c"), Color("#ff7ad9")][clampi(uv.star, 1, 4)]
		var stars := "★".repeat(uv.star)
		var y := sp.y
		if f != null and combat != null:
			# 체력바
			var w := 64.0 if not f.is_boss else 110.0
			var h := 9.0
			var x0 := sp.x - w / 2
			var ally := f.team == Game.my_team
			draw_rect(Rect2(x0 - 2, y - 2, w + 4, h + 4), Style.INK)
			draw_rect(Rect2(x0, y, w, h), Color("#3a2d4f").lightened(0.25))
			var hp := clampf(f.hp / f.max_hp, 0.0, 1.0)
			var cb := Settings.colorblind()
			var hp_col := (Color("#56b4e9") if ally else Color("#e69f00")) if cb else (Color("#6fe08a") if ally else Color("#ff6b7a"))
			draw_rect(Rect2(x0, y, w * hp, h), hp_col)
			if cb and not ally:
				# 색약 모드: 적 체력바엔 빗금 → 색이 안 보여도 아군/적 구분
				var sx := x0 + 3.0
				while sx < x0 + w * hp:
					draw_line(Vector2(sx, y + h), Vector2(minf(sx + h * 0.8, x0 + w * hp), y), Color(Style.INK, 0.55), 1.5)
					sx += 6.0
			if f.shield > 0.0:
				draw_rect(Rect2(x0, y, w * clampf(f.shield / f.max_hp, 0.0, 1.0), h * 0.45), Color(1, 1, 1, 0.85))
			# 체력 눈금(300 단위). 엔드리스 후반처럼 체력이 아주 크면 눈금 간격을 300의 배수로 넓혀 막대 하나에 12개 이하
			var step := 300.0
			while f.max_hp / step > 12.0:
				step *= 2.0
			var ticks := int(f.max_hp / step)
			for k in range(1, ticks + 1):
				var tx := x0 + w * (k * step / f.max_hp)
				if tx < x0 + w:
					draw_line(Vector2(tx, y), Vector2(tx, y + h * 0.6), Style.INK, 1.0)
			# 마나
			if f.max_mana > 0:
				draw_rect(Rect2(x0 - 2, y + h + 2, w + 4, 6), Style.INK)
				draw_rect(Rect2(x0, y + h + 3, w * clampf(f.mana / f.max_mana, 0.0, 1.0), 4), Color("#5ac8ff"))
			_text(font, Vector2(sp.x, y - 3), stars, 16, star_col)
			if f.has_status("stun"):
				_text(font, Vector2(sp.x + w / 2 + 10, y + 10), "💫", 18, Color.WHITE)
			# 상태 아이콘: 체력바 왼쪽에 작게 (출혈·중독·둔화·화상)
			var ix := x0 - 11.0
			for st in STATUS_ICON:
				if f.has_status(st):
					_status_dot(Vector2(ix, y + h * 0.5), st)
					ix -= 15.0
		else:
			if UnitView.card_style == "tag" and uv.show_card:
				_rank_tag(font, Vector2(sp.x, y - 14), uv.def_id)
			if uv.has_meta("cost_tag"):
				var dd: Dictionary = Defs.unit(uv.def_id)
				_cost_pill(font, Vector2(sp.x, y + 6), dd.cost)
				# 셔플 게이트: 코스트 아래에 역할(탱커·전사…)
				var rs := "%s %s" % [Defs.ROLE_ICON.get(dd.role, ""), tr("ROLE_" + dd.role)]
				var rw := font.get_string_size(rs, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
				draw_style_box(Style.box(Color(Style.INK, 0.72), Color(0, 0, 0, 0), 8, 0, 0), Rect2(sp.x - rw / 2, y + 9, rw, 18))
				_text(font, Vector2(sp.x, y + 23), rs, 13, Color.WHITE)
			else:
				_text(font, Vector2(sp.x, y + 6), stars, 18, star_col)
				var pend: int = uv.get_meta("pend", 0)
				if pend > 0: # 합성 보너스: 다음 라운드에 받을 골드
					_text(font, Vector2(sp.x, y + 24), "+%d🪙" % (pend * Defs.MERGE_GOLD), 14, Color("#ffd35c"), 4)
			var items: Array = uv.get_meta("items") if uv.has_meta("items") else []
			if not items.is_empty(): # 숫자표 오른쪽에 작은 배지로 (얼굴을 가리지 않게)
				var isz: float = uv.get_meta("item_px", 19.0)
				var tagged := UnitView.card_style == "tag" and uv.show_card
				var x := sp.x + (_tag_w(font, uv.def_id) / 2.0 + 1.0 if tagged else 12.0)
				var iy := y - 23.0 if tagged else y - 4.0
				x += maxf(0.0, isz - 19.0) * 0.5
				for it in items:
					ItemIcon.paint(self, it, Rect2(x, iy - isz / 2.0, isz, isz))
					x += isz - 3
	# 떠오르는 숫자
	for e in _floaters:
		var k: float = e.t / e.life
		var p: Vector3 = e.pos
		if cam.is_position_behind(p):
			continue
		var sp := cam.unproject_position(p)
		sp.x += float(e.drift) * k
		sp.y -= 46.0 * sqrt(k)
		var sc := 0.6 + k * 4.0 if k < 0.15 else 1.2 - k * 0.3
		var col: Color = e.color
		col.a = (1.0 - k) / 0.3 if k > 0.7 else 1.0
		_text(font, sp, e.text, int(float(e.size) * sc), col)

## 머리 위 작은 숫자표: 흰 알약 + 숫자·문양(문양 색)
func _tag_w(font: Font, def_id: String) -> float:
	var d: Dictionary = Defs.unit(def_id)
	return font.get_string_size(Defs.rank_label(d.rank) + Defs.SUIT_GLYPH[d.suit], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 14

func _rank_tag(font: Font, at: Vector2, def_id: String) -> void:
	var d: Dictionary = Defs.unit(def_id)
	var s: String = Defs.rank_label(d.rank) + Defs.SUIT_GLYPH[d.suit]
	var w := _tag_w(font, def_id)
	var r := Rect2(at.x - w / 2, at.y - 20, w, 22)
	var sb := Style.box(Color.WHITE, Style.INK, 11, 2, 0)
	draw_style_box(sb, r)
	draw_string(font, Vector2(r.position.x + 7, r.position.y + 17), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.html(Defs.SUIT_COLOR[d.suit]))

const STATUS_ICON := ["bleed", "poison", "slow", "burn", "dazzle", "temper"]
const STATUS_COL := {"bleed": Color("#e2475f"), "poison": Color("#7ccf3f"), "slow": Color("#5aa8ff"), "burn": Color("#ff8a3d"), "dazzle": Color("#e0a020"), "temper": Color("#7d8296")}

## 상태 점: 색 + 모양(색약 모드에서도 구분되게): 출혈 = 물방울, 중독 = 해골점 원, 둔화 = 아래 화살, 화상 = 불꽃 삼각
func _status_dot(c: Vector2, st: String) -> void:
	var col: Color = STATUS_COL[st]
	draw_circle(c, 7.5, Style.INK)
	draw_circle(c, 6.0, col)
	match st:
		"bleed":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 1), c + Vector2(0, 3.5), c + Vector2(-3, 1)]), Color.WHITE)
		"poison":
			draw_circle(c + Vector2(-1.8, -0.5), 1.3, Color.WHITE)
			draw_circle(c + Vector2(1.8, -0.5), 1.3, Color.WHITE)
			draw_line(c + Vector2(-2, 2.5), c + Vector2(2, 2.5), Color.WHITE, 1.2)
		"slow":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-3.5, -1.5), c + Vector2(3.5, -1.5), c + Vector2(0, 3.5)]), Color.WHITE)
		"burn":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 3), c + Vector2(-3, 3)]), Color.WHITE)
		"dazzle": # 아지랑이 = 네 갈래 반짝
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(1.2, -1.2), c + Vector2(4.5, 0), c + Vector2(1.2, 1.2), c + Vector2(0, 4.5), c + Vector2(-1.2, 1.2), c + Vector2(-4.5, 0), c + Vector2(-1.2, -1.2)]), Color.WHITE)
		"temper": # 단조 = 모루 (윗판 + 받침)
			draw_rect(Rect2(c + Vector2(-4, -3), Vector2(8, 2.5)), Color("#ffb347"))
			draw_rect(Rect2(c + Vector2(-1.5, -0.5), Vector2(3, 2.5)), Color.WHITE)
			draw_rect(Rect2(c + Vector2(-3.5, 2), Vector2(7, 1.6)), Color.WHITE)

## 코스트 알약: 코스트색 바탕 + 동전 + 숫자 (상점 카드의 🪙숫자와 같은 뜻)
func _cost_pill(font: Font, at: Vector2, cost: int) -> void:
	var s := str(cost)
	var tw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var w := tw + 30.0
	var r := Rect2(at.x - w / 2, at.y - 16, w, 21)
	draw_style_box(Style.box(Color.html(Defs.COST_COLOR[cost]), Style.INK, 10, 2, 0), r)
	var c := Vector2(r.position.x + 11, r.get_center().y)
	draw_circle(c, 7.0, Style.INK)
	draw_circle(c, 5.5, Color("#ffd35c"))
	draw_circle(c, 2.5, Color("#f0a92a"))
	var p := Vector2(r.position.x + 21, r.position.y + 16)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Style.INK)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

func _text(font: Font, at: Vector2, s: String, size: int, col: Color, outline := 6) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(at.x - w / 2, at.y)
	if outline > 0:
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(Style.INK, col.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

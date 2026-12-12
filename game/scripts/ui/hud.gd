# 인게임 HUD: 라운드 트래커 · 시너지 · 족보 · 플레이어 목록 · 상점 · 전리품 · 유닛 정보 · 증강 · 드래프트 · 배너
class_name Hud
extends Control

const SHOP_H := 176.0      # 기본(PC·태블릿) 상점 높이
const SIDE_W := 278.0
const SHOP_H_COMPACT := 132.0
const SIDE_W_COMPACT := 232.0

## 폰처럼 화면 높이가 낮은 캔버스(UI 배율을 키운 경우)에서 쓰는 촘촘한 배치
signal pause_requested

var compact := false
var shop_h := SHOP_H
var side_w := SIDE_W

var world: World
var tracker: PanelContainer
var tracker_box: HBoxContainer
var timer_bar: ProgressBar
var timer_lbl: Label
var fight_btn: Button
var left_col: VBoxContainer
var traits_panel: PanelContainer
var hand_panel: PanelContainer
var dmg_panel: PanelContainer
var _dmg_t := 0.0
var players_panel: PanelContainer
var shop: PanelContainer
var sell_hint: Label
var inventory: VBoxContainer   # 전리품: 점수판(오른쪽 위) 바로 아래
var unit_info: PanelContainer
var joker_bar: PanelContainer   # 조커 대체 고르는 중: 골드 위에 [안내 + 빨간 취소] 막대
var combat_bar: HBoxContainer
var modal: Control
# 튜토리얼이 가리킬 상점 하위 영역(상점을 다시 그릴 때마다 갱신)
var shop_left: Control
var shop_cards: Control
var shop_right: Control
var banner_box: PanelContainer
const BandBannerScript := preload("res://scripts/ui/band_banner.gd")
var band: Control # 셔플 게이트·승패용 가로지르는 띠
var tooltip: PanelContainer
var _banner_t := 0.0
var _banner_life := 0.0
var _pending_item := -1
var _shown_aug := ""   # 은총 줄에서 눌러 설명을 펼친 은총
var _upgraded := {} # 아이템 id → 합쳐진 시각(ms)
var _tip_pinned := false
var _tr_clip: Control          # 세력 시너지 창(잘라 보이기)
var _tr_list: VBoxContainer
var _tr_scroll := 0.0
var _tr_row_h := 30.0
var _tr_drag := 0.0            # 이번 누름에서 끈 거리(짧으면 '탭'으로 본다)
const HAND_FOCUS := "@hand"    # 시너지 고정·색 기둥에서 '족보 참여 유닛'을 뜻하는 id
var _tip_is_pin := false       # 지금 설명창이 '고정' 모양(따라다니지 않음)인가
var _tr_pin := ""              # 탭해서 고정한 시너지(설명창 + 색 기둥 유지). 모바일은 호버가 없어서
var _lb_clip: Control          # 순위표 창(잘라 보이기)
var _lb_list: VBoxContainer
var _lb_scroll := 0.0
var _lb_row_h := 30.0
var _lb_me := 0
var _lb_user_t := -100000        # 마지막으로 직접 넘긴 시각(3초 지나면 내 자리로 돌아옴)
var _rows := {}           # 플레이어 자리 → 목록 줄 (온라인 이모트를 그 줄 옆에 띄움)
var _emote_open := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_static()
	Game.changed.connect(refresh)
	Game.item_upgraded.connect(func(_who, id): _upgraded[id] = Time.get_ticks_msec())
	Game.banner.connect(show_banner)
	Game.combat_started.connect(_hand_reveal)
	Net.emote_received.connect(show_emote)
	if world:
		world.slot_hover_changed.connect(_update_sell_hint)
	refresh()

# ───────────────────────── 골격 ─────────────────────────
func _build_static() -> void:
	# 상단 라운드 트래커
	tracker = Style.panel(Style.PAPER, 20)
	tracker.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tracker.position.y = 12
	tracker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(tracker)
	tracker_box = HBoxContainer.new()
	tracker_box.add_theme_constant_override("separation", 10)
	tracker.add_child(tracker_box)

	combat_bar = HBoxContainer.new()
	combat_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	combat_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	combat_bar.position.y = 84
	combat_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(combat_bar)

	# 좌측: 시너지 + 족보
	left_col = VBoxContainer.new()
	left_col.position = Vector2(14, 12)
	left_col.add_theme_constant_override("separation", 10)
	add_child(left_col)
	hand_panel = Style.panel()
	left_col.add_child(hand_panel)
	_hook_trait_hover(hand_panel, HAND_FOCUS, 0) # 족보 패널: 올리거나 탭하면 족보에 참여한 유닛에 색 기둥
	traits_panel = Style.panel()
	left_col.add_child(traits_panel)
	dmg_panel = Style.panel()
	dmg_panel.visible = false
	left_col.add_child(dmg_panel)

	# 우측: 플레이어
	players_panel = Style.panel()
	players_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	players_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	players_panel.offset_left = -14 - 236
	players_panel.offset_right = -14
	players_panel.offset_top = 12
	players_panel.custom_minimum_size.x = 236
	add_child(players_panel)

	# 하단 상점
	shop = Style.panel(Color("#fff7ec"), 24)
	shop.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shop.offset_bottom = -10
	shop.offset_left = 14
	shop.offset_right = -14
	add_child(shop)
	sell_hint = Style.label("", 28, Color.WHITE, 8)
	sell_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	sell_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sell_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sell_hint.visible = false
	add_child(sell_hint)

	inventory = VBoxContainer.new()
	inventory.add_theme_constant_override("separation", 4)
	add_child(inventory)
	players_panel.resized.connect(_place_inventory)

	unit_info = Style.panel()
	unit_info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	unit_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	unit_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	unit_info.custom_minimum_size.x = 330
	add_child(unit_info)

	joker_bar = Style.panel(Style.PAPER, 16)
	joker_bar.visible = false
	add_child(joker_bar)


	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modal)

	banner_box = Style.panel(Style.PINK, 26)
	banner_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner_box.position.y -= 120
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_box.visible = false
	add_child(banner_box)
	band = BandBannerScript.new()
	add_child(band)

	# 툴팁은 배너·모달보다 위에(배너에 가려 글자가 잘려 보이던 문제)
	tooltip = Style.panel(Color("#fffdf8"), 14)
	tooltip.visible = false
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tooltip)

# ───────────────────────── 공용 위젯 ─────────────────────────
static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

static func mini_card(rank: int, suit: String, small := false, wild := false) -> PanelContainer:
	var col := Color.html(Defs.SUIT_COLOR[suit])
	var p := PanelContainer.new()
	var sb := Style.box(Color.WHITE if not wild else Color("#f6eeff"), col, 8, 2 if small else 3, 0)
	# 트럼프 카드 모서리: 젤리 테마의 큰 둥글기 대신 카드다운 작은 둥글기 → 숫자·무늬가 곡선에 안 걸림
	sb.set_corner_radius_all(6 if small else 8)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(32, 40) if small else Vector2(43, 54)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10 if not small else -7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var r := Style.label("JK" if suit == "W" else Defs.rank_label(rank), 16 if small else 22, col)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var g := Style.label(Defs.SUIT_GLYPH[suit], 14 if small else 20, col)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(r)
	v.add_child(g)
	p.add_child(v)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func thumb(def_id: String, size := 64, skin := "") -> TextureRect:
	var t := TextureRect.new()
	t.texture = TexCache.thumb(def_id, skin)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func bar(frac: float, fg: Color, w := 120.0, h := 14.0, text := "") -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER # 부모가 세로로 늘려도 바 높이 유지(채움이 위로 붙던 문제)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", Style.box(Color("#efe6f5"), Style.INK, int(h / 2), 2, 0))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	var fill := Panel.new()
	# 채움: 테두리(2px) 안쪽에 딱 맞게. 폭이 높이보다 작으면 둥근 모서리가 깨지므로 최소 폭 = 높이(동그란 알약)
	var ih := h - 6.0
	var fw := (w - 6.0) * clampf(frac, 0.0, 1.0)
	if fw > 0.0:
		fw = maxf(fw, ih)
	var fs := Style.box(fg, Color(0, 0, 0, 0), int(ih / 2), 0, 0)
	fill.add_theme_stylebox_override("panel", fs)
	fill.position = Vector2(3, 3)
	fill.size = Vector2(fw, ih)
	fill.visible = fw > 0.0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(fill)
	if text != "":
		# 흰 글자는 연한 바탕에서 안 읽힘 → 진한 글자 + 흰 테두리(채움·바탕 어느 쪽 위에서도 읽힘)
		var l := Style.label(text, int(h * 0.8), Style.INK, 4)
		l.add_theme_color_override("font_outline_color", Color.WHITE)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = -1.0   # 줄 상자 아래 여백(디센더) 때문에 숫자가 살짝 처져 보이는 것 보정
		l.offset_bottom = -1.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(l)
	return c

static func title(text: String, size := 18) -> Label:
	return Style.label(text, size, Style.INK_SOFT)

# ───────────────────────── 갱신 ─────────────────────────
## 화면 높이에 따라 기본/촘촘한 배치를 고르고, 높이에 묶인 위치들을 다시 잡는다
func _layout() -> void:
	compact = size.y < 760.0 or size.x < 1440.0 # 상점 기본 폭(≈1410)이 안 들어가도 촘촘하게
	shop_h = SHOP_H_COMPACT if compact else SHOP_H
	side_w = SIDE_W_COMPACT if compact else SIDE_W
	left_col.custom_minimum_size.x = side_w
	left_col.size.x = side_w
	left_col.add_theme_constant_override("separation", 8 if compact else 12)
	shop.offset_top = -shop_h - 10
	sell_hint.offset_top = -shop_h - 60
	sell_hint.offset_bottom = -shop_h - 60
	var pw := 196.0 if compact else 236.0
	players_panel.offset_left = -14 - pw
	players_panel.custom_minimum_size.x = pw
	unit_info.custom_minimum_size.x = 300 if compact else 330

func refresh() -> void:
	if Game.players.is_empty() or Game.screen != "game":
		return
	_layout()
	_build_tracker()
	_build_combat_bar()
	_build_traits()
	_build_dmg_meter()
	_build_hand()
	_build_players()
	_build_shop()
	_fit_shop_height()
	_build_inventory()
	_build_unit_info()
	_build_joker_bar()
	_build_modal()
	_fit_small_screen()

var _trait_rows_cap := 99

## 상점 내용(레벨 버튼·골드·연승)이 정해 둔 높이보다 크면 화면 밖으로 밀려나지 않게 위로 키운다
func _fit_shop_height() -> void:
	if Game.is_puzzle(): # 퍼즐 막대는 높이가 정해져 있음 (줄바꿈 힌트가 높이를 부풀리지 않게)
		return
	var need := minf(shop.get_combined_minimum_size().y, size.y * 0.42)
	if need <= shop_h + 0.5:
		return
	shop_h = need
	shop.offset_top = -shop_h - 10
	sell_hint.offset_top = -shop_h - 60
	sell_hint.offset_bottom = -shop_h - 60

## 폰처럼 낮은 화면: 왼쪽 열이 전리품 줄을 덮으면 시너지 줄 수를 줄이고,
## 위 진행 막대가 양옆 패널과 겹치면 그 사이 폭에 맞춰 줄인다.
func _fit_small_screen() -> void:
	var limit := size.y - shop_h - 22.0
	if traits_panel.visible:
		_trait_rows_cap = 99
		while _trait_rows_cap > 0 and left_col.position.y + left_col.get_combined_minimum_size().y > limit:
			_trait_rows_cap = mini(_trait_rows_cap, 6) - 1
			_build_traits()
	var lx := left_col.position.x + side_w + 8.0
	var rx := size.x - 14.0 - players_panel.custom_minimum_size.x - 8.0
	var tw := tracker.get_combined_minimum_size().x
	var k := clampf((rx - lx) / maxf(tw, 1.0), 0.6, 1.0)
	tracker.pivot_offset = Vector2(0, 0)
	tracker.scale = Vector2(k, k)
	tracker.position.x = (lx + rx - tw * k) / 2.0 if k < 1.0 else (size.x - tw) / 2.0

func _process(dt: float) -> void:
	if Game.screen != "game" or Game.players.is_empty():
		return
	# 순위표: 직접 넘긴 지 3초가 지나면 내 자리로 부드럽게 돌아옴
	if _lb_list != null and is_instance_valid(_lb_list) and Time.get_ticks_msec() - _lb_user_t > 3000:
		var tgt := _lb_target()
		if absf(tgt - _lb_scroll) > 0.5:
			_lb_scroll = lerpf(_lb_scroll, tgt, minf(1.0, dt * 6.0))
	if _lb_list != null and is_instance_valid(_lb_list):
		_lb_apply()
	# 시너지 패널이 다시 그려지며 mouse_exited 를 못 받은 경우: 패널 밖이면 색 기둥 끄기
	if world and _tr_pin != "":
		if world.trait_focus == "":
			world.focus_trait(_tr_pin)
	elif world and world.trait_focus != "":
		var hov := get_viewport().gui_get_hovered_control()
		if hov == null or not (traits_panel.is_ancestor_of(hov) or hov == hand_panel or hand_panel.is_ancestor_of(hov)):
			world.focus_trait("")
	if timer_bar and is_instance_valid(timer_bar):
		var total := 30.0 if Game.stage == 1 else 40.0
		timer_bar.value = Game.timer / total * 100.0
		timer_lbl.text = str(ceili(maxf(0.0, Game.timer)))
		# 안내 말풍선이 준비 시간을 붙잡는 동안: 숫자를 흐린 하늘색으로(멈춤 표시)
		timer_lbl.add_theme_color_override("font_color", Color("#5aa9d6") if Game.timer_held > 0.0 else Style.INK)
	elif timer_lbl and is_instance_valid(timer_lbl) and Game.is_online():
		timer_lbl.text = str(ceili(maxf(0.0, Game.timer)))
	if banner_box.visible:
		_banner_t += dt
		var k := _banner_t / _banner_life
		var s := 1.0
		if _banner_t < 0.18:
			s = lerpf(0.6, 1.08, _banner_t / 0.18)
		elif _banner_t < 0.3:
			s = lerpf(1.08, 1.0, (_banner_t - 0.18) / 0.12)
		banner_box.pivot_offset = banner_box.size / 2
		banner_box.scale = Vector2(s, s)
		banner_box.modulate.a = clampf((1.0 - k) / 0.15, 0.0, 1.0)
		if k >= 1.0:
			banner_box.visible = false
	if Game.combat != null and dmg_panel.visible:
		_dmg_t += dt
		if _dmg_t > 0.4:
			_dmg_t = 0.0
			_build_dmg_meter()
	if tooltip.visible and not _tip_pinned and not _tip_is_pin:
		tooltip.position = get_local_mouse_position() + Vector2(18, 10)

func _build_tracker() -> void:
	clear(tracker_box)
	var story := Game.is_story()
	var vtag: String = "" if story or Game.variant == "classic" else str(Defs.VARIANTS.get(Game.variant, {}).get("icon", ""))
	var rtxt: String = ("%d-%d" % [Game.story.ch, Story.index_of(Game.story.id)]) if story else ("%d-%d" % [Game.stage, Game.round])
	var chip := Style.icon_chip(vtag, rtxt, Style.PINK, 24) if vtag != "" else Style.chip(rtxt, Style.PINK, 24)
	if vtag != "":
		chip.tooltip_text = tr("VAR_" + Game.variant) + "\n" + tr("VAR_%s_DESC" % Game.variant)
	tracker_box.add_child(chip)
	# 첫 보스의 금지 문양은 판마다 바뀌므로 판 시작부터 미리 알려 준다(보스를 넘기면 사라짐)
	if not story and Game.stage <= 2 and Defs.boss_for_stage(2).get("rule", "") == "BAN_SUIT":
		var bc := Style.icon_chip("crown", tr("LBL_BOSS_BAN") % Defs.SUIT_GLYPH[Game.ban_suit], Style.RED, 15)
		bc.tooltip_text = Game.boss_rule_text(Game.boss_at(2))
		bc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tracker_box.add_child(bc)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 4)
	var n_rounds: int = Game.story.spec.rounds.size() if story else Defs.rounds_in_stage(Game.stage)
	for i in n_rounds:
		var inf: Dictionary
		if story:
			inf = {"kind": "boss" if Game.story.spec.rounds[i].has("boss") else "pvp"}
		else:
			inf = Game.round_at(Game.stage, i + 1)
		var icon: String = {"pvp": "swords", "creep": "paw", "boss": "crown", "draft": "gift", "endless": "card"}[inf.kind]
		var now := i + 1 == Game.round
		var done := i + 1 < Game.round
		var bg := Style.GOLD if now else (Color("#e8e0ee") if done else Color.WHITE)
		if inf.kind == "boss" and not done:
			bg = Color("#ffd0d6") if not now else Style.RED
		var p := Style.icon_chip(icon, "", bg, 18 if now else 15, Style.INK)
		if done:
			p.modulate.a = 0.5
		pips.add_child(p)
	tracker_box.add_child(pips)
	var ph := {"planning": "LBL_PLANNING", "combat": "LBL_COMBAT", "augment": "LBL_PICK_AUGMENT", "draft": "ROUND_DRAFT", "gift": "LBL_PICK_GIFT"}
	var lab := Style.label(tr(ph.get(Game.phase, "LBL_PLANNING")), 20, Style.INK)
	lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tracker_box.add_child(lab)
	timer_bar = null
	if Game.phase == "planning" and story:
		fight_btn = Style.button(tr("BTN_FIGHT"), Style.PINK, 18, Game.start_combat)
		tracker_box.add_child(fight_btn)
	elif Game.phase == "planning":
		var tb := VBoxContainer.new()
		tb.alignment = BoxContainer.ALIGNMENT_CENTER
		timer_bar = ProgressBar.new()
		timer_bar.show_percentage = false
		timer_bar.custom_minimum_size = Vector2(150, 14)
		timer_bar.add_theme_stylebox_override("background", Style.box(Color("#efe6f5"), Style.INK, 7, 2, 0))
		var fs := Style.box(Style.SKY, Color(0, 0, 0, 0), 7, 0, 0)
		timer_bar.add_theme_stylebox_override("fill", fs)
		tb.add_child(timer_bar)
		tracker_box.add_child(tb)
		timer_lbl = Style.label("", 22, Style.INK)
		timer_lbl.custom_minimum_size.x = 30
		tracker_box.add_child(timer_lbl)
		var waiting: bool = Game.is_online() and Game.me().get("ready", false)
		fight_btn = Style.button(("✓ " + tr("LBL_READY_WAIT")) if waiting else tr("BTN_FIGHT"), Style.PAPER if waiting else Style.PINK, 16 if waiting else 18, Game.start_combat)
		if waiting:
			fight_btn.tooltip_text = tr("LBL_READY_WAIT_TIP")
		tracker_box.add_child(fight_btn)
	elif Game.is_online() and Game.phase in ["augment", "draft"]:
		timer_lbl = Style.label("", 22, Style.INK)
		timer_lbl.custom_minimum_size.x = 30
		tracker_box.add_child(timer_lbl)
	if Game.is_online(): # 이모트: 누르면 6개가 펼쳐짐
		var eb := Style.icon_button("chat", "", Style.PAPER, 18, func():
			_emote_open = not _emote_open
			refresh())
		eb.custom_minimum_size = Vector2(40, 36)
		tracker_box.add_child(eb)
		if _emote_open:
			for e in Net.EMOTES:
				var b := Style.icon_button(e, "", Color.WHITE, 18, func():
					_emote_open = false
					Net.emote(e)
					refresh())
				b.custom_minimum_size = Vector2(38, 36)
				tracker_box.add_child(b)
	var pb := Style.icon_button("menu" if Game.is_online() else "pause", "", Style.PAPER, 18, func(): pause_requested.emit())
	pb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb.custom_minimum_size = Vector2(40, 36)
	pb.tooltip_text = "Esc"
	tracker_box.add_child(pb)
	tracker.reset_size()
	tracker.position.x = (size.x - tracker.get_combined_minimum_size().x) / 2

func _build_combat_bar() -> void:
	clear(combat_bar)
	if Game.combat == null:
		combat_bar.visible = false
		return
	combat_bar.visible = true
	var opp := ""
	if Game.opponent is int:
		opp = Game.pname(Game.players[Game.opponent])
	elif Game.opponent == "boss" and not Game.boss.is_empty():
		opp = Defs.unit_name(Game.boss.unit)
	elif Game.opponent is String and Game.opponent == "story":
		opp = tr("STG_" + Game.story.id)
	elif Game.opponent is String and Game.opponent == "endless":
		opp = tr("LBL_DRIFTERS")
	else:
		opp = tr("LBL_WILD_PETS")
	combat_bar.add_child(Style.chip(tr("MSG_VS") % opp, Style.INK, 18))
	if not Game.boss.is_empty():
		combat_bar.add_child(Style.chip(Game.boss_rule_text(Game.boss), Style.RED, 16))
	if Game.is_online(): # 온라인은 모두 x2 고정
		combat_bar.add_child(Style.icon_chip("fast", "x%d · %s" % [int(Game.ONLINE_SPEED), tr("LBL_SPEED_LOCKED")], Style.INK_SOFT, 15))
	else:
		for sp in [1.0, 2.0, 4.0]:
			var b := Style.button("x%d" % int(sp), Style.GOLD if Game.speed == sp else Style.PAPER, 16, Game.set_speed.bind(sp))
			combat_bar.add_child(b)
	combat_bar.reset_size()
	combat_bar.position.x = (size.x - combat_bar.get_combined_minimum_size().x) / 2

## 전투 중 피해량: 내 유닛별 '준 피해'(주황)와 '받은 피해'(하늘) 막대. 시너지 패널 자리를 잠시 빌린다.
func _build_dmg_meter() -> void:
	var on: bool = Game.combat != null and bool(Settings.get_v("dmg_meter"))
	dmg_panel.visible = on
	traits_panel.visible = not on
	if not on:
		return
	clear(dmg_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2 if compact else 3)
	dmg_panel.add_child(v)
	var head := HBoxContainer.new()
	var tl := title(tr("LBL_DMG_METER"), 15 if compact else 18)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tl)
	head.add_child(Style.label("■", 12, Color("#ff9f43")))
	head.add_child(Style.label(tr("LBL_DMG_DEALT"), 11 if compact else 13, Style.INK_SOFT))
	head.add_child(Style.label("■", 12, Color("#5ac8e0")))
	head.add_child(Style.label(tr("LBL_DMG_TAKEN"), 11 if compact else 13, Style.INK_SOFT))
	v.add_child(head)
	var mine: Array = Game.combat.fighters.filter(func(f): return f.team == Game.my_team)
	mine.sort_custom(func(a, b): return a.total_damage > b.total_damage)
	var top := 1.0
	for f in mine:
		top = maxf(top, maxf(f.total_damage, f.total_taken))
	var w := side_w - (86 if compact else 96)
	for f in mine.slice(0, 7 if compact else 9):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var th := thumb(f.def, 22 if compact else 26)
		if not f.alive:
			th.modulate = Color(1, 1, 1, 0.4)
		row.add_child(th)
		var bars := VBoxContainer.new()
		bars.add_theme_constant_override("separation", 1)
		bars.add_child(bar(f.total_damage / top, Color("#ff9f43"), w, 9 if compact else 10))
		bars.add_child(bar(f.total_taken / top, Color("#5ac8e0"), w, 7 if compact else 8))
		row.add_child(bars)
		var n := Style.label(_short_num(f.total_damage), 12 if compact else 14, Style.INK)
		n.custom_minimum_size.x = 36
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(n)
		v.add_child(row)

static func _short_num(x: float) -> String:
	return ("%.1fk" % (x / 1000.0)) if x >= 1000.0 else str(roundi(x))

## 족보 공개: 이 판의 족보가 처음 켜졌거나 바뀌었을 때만, 카드 다섯 장이 족보 배너 아래로 부채꼴로 펼쳐진다 (1초 남짓)
func _hand_reveal() -> void:
	if Game.combat == null:
		return
	var hand: Dictionary = Game.combat.hands[Game.my_team]
	if hand.is_empty() or hand.get("cards", []).is_empty():
		return
	var key: String = hand.type
	if key == Game.hand_shown:
		return
	Game.hand_shown = key
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var cards: Array = hand.cards.slice(0, 5)
	var center := Vector2(size.x / 2, size.y * 0.47)
	Audio.sfx("hand_reveal")
	var n := cards.size()
	for i in n:
		var cd: Dictionary = cards[i]
		var mc := mini_card(cd.rank, cd.suit, false, cd.suit == "W")
		root.add_child(mc)
		mc.reset_size()
		mc.pivot_offset = mc.size / 2
		mc.position = center - mc.size / 2 + Vector2(0, 80)
		mc.scale = Vector2(0.3, 0.3)
		mc.modulate.a = 0.0
		var k := (i - (n - 1) / 2.0)
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(i * 0.05)
		tw.set_parallel(true)
		tw.tween_property(mc, "position", center - mc.size / 2 + Vector2(k * 46, absf(k) * 6), 0.25)
		tw.tween_property(mc, "rotation", deg_to_rad(k * 8), 0.25)
		tw.tween_property(mc, "scale", Vector2(1.15, 1.15), 0.25)
		tw.tween_property(mc, "modulate:a", 1.0, 0.12)
	var out := create_tween()
	out.tween_interval(0.95)
	out.tween_property(root, "modulate:a", 0.0, 0.25)
	out.tween_callback(root.queue_free)

## 시너지 패널: 위 = 문양 4칸 타일(항상 보임), 아래 = 세력 목록. 마우스를 올리면 영향받는 유닛에 색 기둥.
func _build_traits() -> void:
	clear(traits_panel)
	_tr_list = null
	_tr_clip = null
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2 if compact else 4)
	traits_panel.add_child(v)
	var me := Game.me()
	var traits := Synergy.compute_traits(me.board)
	var by_id := {}
	for t in traits:
		by_id[t.id] = t
	# ── 문양 ──
	v.add_child(title(tr("LBL_TRAITS_SUIT"), 14 if compact else 17))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 4 if compact else 5)
	v.add_child(tiles)
	for sid in Defs.SUITS:
		var t: Dictionary = by_id.get(sid, {"id": sid, "count": 0, "level": 0})
		tiles.add_child(_suit_tile(t))
	v.add_child(_gap(4 if compact else 6))
	# ── 세력 ──
	v.add_child(title(tr("LBL_TRAITS_SECTOR"), 14 if compact else 17))
	var secs: Array = traits.filter(func(t): return not (t.id in Defs.SUITS))
	# 켜진 세력 먼저, 그다음은 다음 단계까지 모자란 수가 적은 순(창이 작아 위쪽 줄이 가장 쓸모 있게)
	secs.sort_custom(func(a, b):
		if a.level != b.level:
			return a.level > b.level
		var na := _trait_need(a)
		var nb := _trait_need(b)
		return na < nb or (na == nb and a.count > b.count))
	if _tr_pin != "" and _tr_pin != HAND_FOCUS and not (_tr_pin in Defs.SUITS) and secs.all(func(t): return t.id != _tr_pin):
		_set_trait_pin("") # 고정했던 세력이 보드에서 사라짐
	if secs.is_empty():
		var e := Style.label(tr("LBL_NO_TRAITS"), 14 if compact else 16, Style.INK_SOFT)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size.x = side_w - 30
		v.add_child(e)
		return
	var max_rows := mini(5, _trait_rows_cap)
	if max_rows <= 0: # 아주 낮은 화면: 세력은 아이콘·개수 칩 한 줄로
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		for t in secs.slice(0, 5):
			var td0: Dictionary = Defs.trait_def(t.id)
			var on0: bool = t.level > 0
			var ch := Style.trait_chip(td0, str(t.count), Color.html(td0.color) if on0 else Color("#cfc6da"), 13, Color.WHITE, "")
			ch.mouse_filter = Control.MOUSE_FILTER_STOP
			_hook_trait_hover(ch, t.id, t.level)
			line.add_child(ch)
		v.add_child(line)
		return
	# 세력 목록은 창으로: 보이는 줄(max_rows) + 아래 반 줄은 흐리게 → 끌어서(터치·마우스) 또는 휠로 넘겨 본다
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 2 if compact else 4)
	for t in secs:
		var td: Dictionary = Defs.trait_def(t.id)
		var on: bool = t.level > 0
		var cell := PanelContainer.new()
		var pinned: bool = _tr_pin == t.id
		var csb := Style.box(Color.html(td.color).lerp(Color.WHITE, 0.82) if pinned else Color(0, 0, 0, 0), Color.html(td.color) if pinned else Color(0, 0, 0, 0), 10, 2 if pinned else 0, 0)
		csb.content_margin_left = 2
		csb.content_margin_right = 2
		csb.content_margin_top = 0
		csb.content_margin_bottom = 0
		cell.add_theme_stylebox_override("panel", csb)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := Style.trait_chip(td, "", Color.html(td.color) if on else Color("#cfc6da"), 15 if compact else 18)
		ic.custom_minimum_size = Vector2(30, 27) if compact else Vector2(36, 32)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		var nm := Style.label(tr("TRAIT_" + t.id), 15 if compact else 18, Style.INK if on else Style.INK_SOFT)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var cnt := HBoxContainer.new()
		cnt.add_theme_constant_override("separation", 2)
		for th in Defs.TRAIT_THRESHOLDS:
			var hit: bool = t.count >= th
			cnt.add_child(Style.label(str(th), 13 if compact else 16, Style.INK if hit else Color("#c9bfd6")))
			if th != 6:
				cnt.add_child(Style.label("›", 12 if compact else 14, Color("#c9bfd6")))
		row.add_child(cnt)
		var count_chip := Style.chip(str(t.count), Style.INK if on else Color("#b3a8c2"), 12 if compact else 14)
		count_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(count_chip)
		cell.add_child(row)
		_hook_trait_hover(cell, t.id, t.level)
		lst.add_child(cell)
	var lm := lst.get_combined_minimum_size()
	var sep := float(lst.get_theme_constant("separation"))
	_tr_row_h = (lm.y + sep) / maxf(1.0, secs.size())
	var win_h := lm.y
	if secs.size() > max_rows:
		win_h = _tr_row_h * (max_rows + 0.5) - sep
	_tr_clip = Control.new()
	_tr_clip.clip_contents = true
	_tr_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_tr_clip.custom_minimum_size = Vector2(lm.x, win_h)
	_tr_clip.gui_input.connect(_tr_input)
	_tr_clip.add_child(lst)
	lst.size = Vector2(side_w - 30, lm.y)
	v.add_child(_tr_clip)
	_tr_list = lst
	_tr_scroll = clampf(_tr_scroll, 0.0, maxf(0.0, lm.y - win_h))
	_tr_apply()
	_tr_apply.call_deferred()

## 세력 창: 끌기(터치·마우스)·휠로 넘기기. 끈 거리는 탭/끌기 구분에 쓴다
func _tr_input(e: InputEvent) -> void:
	if _tr_list == null or not is_instance_valid(_tr_list):
		return
	var dy := 0.0
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_tr_drag = 0.0
		return
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		dy = -e.relative.y
		_tr_drag += absf(e.relative.y)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		dy = _tr_row_h * (-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
	if dy == 0.0:
		return
	var mx := maxf(0.0, _tr_list.size.y - _tr_clip.custom_minimum_size.y)
	if mx <= 0.0:
		return
	_tr_scroll = clampf(_tr_scroll + dy, 0.0, mx)
	_tr_apply()
	_tr_clip.accept_event()

func _tr_apply() -> void:
	if _tr_list == null or not is_instance_valid(_tr_list):
		return
	_tr_list.size.y = _tr_list.get_combined_minimum_size().y
	_win_fade(_tr_list, _tr_clip.custom_minimum_size.y, _tr_scroll, _tr_row_h)

## 잘라 보이는 목록 창 공통: 위치 반영 + 가장자리 줄은 흐리게(그 너머에 더 볼 줄이 있을 때만)
static func _win_fade(list: Control, h: float, scroll: float, row_h: float) -> void:
	list.position = Vector2(0, -roundf(scroll))
	var mx := maxf(0.0, list.size.y - h)
	var more_up := scroll > 1.0
	var more_down := scroll < mx - 1.0
	var rh := maxf(1.0, row_h)
	for c in list.get_children():
		var cy: float = c.position.y + c.size.y / 2.0 - scroll
		var k := 1.0
		if more_up:
			k = minf(k, lerpf(0.3, 1.0, clampf((cy / rh - 0.5) / 0.5, 0.0, 1.0)))
		if more_down:
			k = minf(k, lerpf(0.3, 1.0, clampf(((h - cy) / rh - 0.5) / 0.5, 0.0, 1.0)))
		var base := 0.55 if c.has_meta("dead") else 1.0
		c.modulate.a = base * k
		c.set_meta("fade", k)

## 다음 단계까지 더 필요한 유닛 수(다 찼으면 99)
static func _trait_need(t: Dictionary) -> int:
	for th in Defs.TRAIT_THRESHOLDS:
		if t.count < th:
			return th - t.count
	return 99

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## 문양 타일: 기호 · 개수 · 2/4/6 단계 점. 켜지면 문양 색으로 채움
func _suit_tile(t: Dictionary) -> Control:
	var sid: String = t.id
	var on: bool = t.level > 0
	var col: Color = Defs.SUIT_COLOR[sid]
	var tile := PanelContainer.new()
	var sb := Style.box(col if on else Color("#eee8f3"), Style.INK if on else Color("#cbbfdb"), 12, 2, 2 if on else 0)
	if _tr_pin == sid: # 탭해서 고정한 문양: 진한 테두리
		sb.border_color = col.darkened(0.35)
		sb.set_border_width_all(3)
		if not on:
			sb.bg_color = col.lerp(Color.WHITE, 0.75)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	tile.add_theme_stylebox_override("panel", sb)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	var fg := Color.WHITE if on else Color("#a99cbb")
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(tv)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 3)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Style.label(Defs.SUIT_GLYPH[sid], 20 if compact else 24, fg)
	top.add_child(g)
	top.add_child(Style.label(str(t.count), 17 if compact else 21, fg))
	tv.add_child(top)
	var pips := HBoxContainer.new()
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	pips.add_theme_constant_override("separation", 3)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for th in Defs.TRAIT_THRESHOLDS:
		var pip := Panel.new()
		var d := 7.0 if compact else 9.0
		pip.custom_minimum_size = Vector2(d, d)
		var hit: bool = t.count >= th
		pip.add_theme_stylebox_override("panel", Style.box(Color.WHITE if hit else Color(1, 1, 1, 0), fg if not hit else Color.WHITE, 6, 2, 0))
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	tv.add_child(pips)
	_hook_trait_hover(tile, sid, int(t.level))
	return tile

func _hook_trait_hover(c: Control, id: String, level: int) -> void:
	c.mouse_entered.connect(func():
		if id == _tr_pin: # 고정한 그 줄 위(터치 뒤 손가락 자리에 남은 포인터 포함): 고정 모양 그대로
			_restore_trait_pin()
			return
		_show_trait_tip(id, level)
		_tip_is_pin = false
		if world: world.focus_trait(id))
	c.mouse_exited.connect(func():
		_restore_trait_pin())
	# 탭(누른 채 거의 안 움직이고 뗌) = 고정/해제. 모바일은 호버가 없어 이걸로 영향 유닛을 본다
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_tr_drag = 0.0
			elif _tr_drag < 8.0:
				_set_trait_pin("" if _tr_pin == id else id))

## 시너지 고정 켜기/끄기: 설명창·색 기둥을 유지하고 그 줄을 강조
func _set_trait_pin(id: String) -> void:
	if id == _tr_pin:
		return
	_tr_pin = id
	if id != "":
		Audio.sfx("ui_click")
	_restore_trait_pin()
	if traits_panel.visible:
		_build_traits.call_deferred()

## 호버가 끝났을 때: 고정된 시너지가 있으면 그걸 다시 보여주고, 없으면 끈다
func _restore_trait_pin() -> void:
	if _tr_pin == "":
		_tip_is_pin = false
		_hide_tip()
		if world: world.focus_trait("")
		return
	_tip_is_pin = true
	_show_trait_tip(_tr_pin, Synergy.trait_level(Synergy.compute_traits(Game.me().board), _tr_pin), compact)
	# 고정한 설명창은 대기석 쪽(상점 바로 위)에 둬서 색 기둥이 선 보드 유닛을 가리지 않게
	var tsz := tooltip.get_combined_minimum_size()
	tooltip.position = Vector2(left_col.position.x + side_w + 16, maxf(10.0, size.y - shop_h - 16.0 - tsz.y))
	if world: world.focus_trait(_tr_pin)

## brief = 작은 화면에서 탭해 고정했을 때: 이름 + 지금 단계(없으면 첫 단계)·다음 단계 두 줄만 → 색 기둥이 선 유닛을 덜 가린다
func _show_trait_tip(id: String, level: int, brief := false) -> void:
	clear(tooltip)
	var v := VBoxContainer.new()
	if id == HAND_FOCUS:
		var hand: Dictionary = Game.combat.hands[Game.my_team] if Game.combat != null else Game.my_hand()
		var empty: bool = hand.get("cards", []).is_empty()
		v.add_child(Style.label("%s · %s" % [tr("LBL_HAND"), tr("HAND_" + hand.type) if not empty else "—"], 17 if compact else 20, Color.html(Defs.HAND_BONUS[hand.type].color).darkened(0.15)))
		var hl := Style.label(tr("HAND_" + hand.type + "_DESC") if not empty else tr("LBL_HAND_EMPTY"), 14 if compact else 16, Style.INK)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = 260 if compact else 300
		v.add_child(hl)
		if not empty and not brief:
			var tl := Style.label(tr("LBL_HAND_TEAM") % roundi(Defs.HAND_TEAM_SHARE * 100.0), 14 if compact else 16, Style.INK_SOFT)
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tl.custom_minimum_size.x = 260 if compact else 300
			v.add_child(tl)
		tooltip.add_child(v)
		tooltip.reset_size()
		tooltip.visible = true
		return
	var td: Dictionary = Defs.trait_def(id)
	v.add_child(Style.trait_label(td, tr("TRAIT_" + id), 17 if compact else 20, Color.html(td.color)))
	if not brief:
		var d := Style.label(tr("TRAIT_" + id + "_DESC"), 14 if compact else 16, Style.INK)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 260 if compact else 300
		v.add_child(d)
	for i in 3:
		if brief and not (i + 1 == level or i == level):
			continue
		var l := Style.label("(%d) %s" % [Defs.TRAIT_THRESHOLDS[i], tr("TRAIT_%s_L%d" % [id, i + 1])], 14 if compact else 16, Style.INK if level == i + 1 else Style.INK_SOFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 260 if compact else 300
		v.add_child(l)
	tooltip.add_child(v)
	tooltip.reset_size()
	tooltip.visible = true

func _hide_tip() -> void:
	if not _tip_pinned:
		tooltip.visible = false

## 촬영용: 시너지 툴팁 고정 표시
func pin_trait_tip(id: String) -> void:
	var lv := Synergy.trait_level(Synergy.compute_traits(Game.me().board), id)
	_show_trait_tip(id, lv)
	_tip_pinned = true
	await get_tree().process_frame
	tooltip.position = Vector2(left_col.position.x + side_w + 26, traits_panel.global_position.y - global_position.y + 40)

func hand_box(hand: Dictionary, heading: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	var col := Color.html(Defs.HAND_BONUS[hand.type].color)
	var cards: Array = hand.cards
	var name := tr("HAND_" + hand.type) if not cards.is_empty() else "—"
	# 제목과 족보 이름을 한 줄에 (패널 높이 절약)
	v.add_theme_constant_override("separation", 2 if compact else 4)
	var hr := HBoxContainer.new()
	hr.add_child(title(heading, 15 if compact else 17))
	var hn := Style.label(name, 19 if compact else 24, col.darkened(0.15), 0)
	hn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hr.add_child(hn)
	v.add_child(hr)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for c in cards:
		row.add_child(mini_card(c.rank, "W" if c.wild else c.suit, compact, c.wild))
	for i in maxi(0, 5 - cards.size()):
		var g := PanelContainer.new()
		g.add_theme_stylebox_override("panel", Style.box(Color(1, 1, 1, 0.3), Color("#d9cfe3"), 8, 2, 0))
		g.custom_minimum_size = Vector2(30, 40) if compact else Vector2(40, 54)
		row.add_child(g)
	v.add_child(row)
	if hand.has("from"): # 증강 '패턴 교란'으로 한 단계 올라간 족보
		var bc := Style.chip(tr("LBL_HAND_BOOST") % [tr("HAND_" + hand.from), tr("HAND_" + hand.type)], col, 12 if compact else 14)
		bc.tooltip_text = tr("AUG_pattern_jam_DESC")
		bc.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(bc)
	# 패널엔 효과만(“참여 5유닛:” 같은 머리말 빼기) — 어느 유닛이 받는지는 패널을 올리거나 탭하면 보드에 기둥으로
	var d := Style.label(_hand_effect(tr("HAND_" + hand.type + "_DESC")) if not cards.is_empty() else tr("LBL_HAND_EMPTY"), 13 if compact else 15, Style.INK_SOFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = side_w - 30
	v.add_child(d)
	if not cards.is_empty(): # 전체 설명·나머지 유닛 몫은 패널을 올리거나 탭했을 때 설명창으로 (패널은 2줄까지)
		d.max_lines_visible = 2
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return v

## "참여 5유닛: 체력 +50%…" → "체력 +50%…" (첫 ':' / '：' 앞 머리말 제거)
static func _hand_effect(desc: String) -> String:
	for sep in [": ", "：", ":"]:
		var i := desc.find(sep)
		if i >= 0 and i < 24:
			return desc.substr(i + sep.length()).strip_edges()
	return desc

func _build_hand() -> void:
	clear(hand_panel)
	var hand: Dictionary = Game.combat.hands[Game.my_team] if Game.combat != null else Game.my_hand()
	var v := hand_box(hand, tr("LBL_HAND"))
	if Game.combat != null and not Game.combat.hands[Game.their_team()].is_empty() and not Game.combat.hands[Game.their_team()].cards.is_empty():
		var e: Dictionary = Game.combat.hands[Game.their_team()]
		var row := HBoxContainer.new()
		row.add_child(Style.label(tr("LBL_HAND_ENEMY"), 15, Style.INK_SOFT))
		row.add_child(Style.chip(tr("HAND_" + e.type), Color.html(Defs.HAND_BONUS[e.type].color), 15))
		v.add_child(row)
	hand_panel.add_child(v)

func _build_players() -> void:
	clear(players_panel)
	_lb_list = null
	if Game.is_story():
		_build_story_panel()
		return
	if Game.is_endless():
		_build_endless_panel()
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1 if compact else 3)
	# 순위표: 나 ±2위만 또렷하게, 그 바깥은 반 줄만 흐리게 보이는 창. 끌거나(터치·마우스) 휠로 1위~꼴찌까지 넘겨 본다.
	_lb_clip = Control.new()
	_lb_clip.clip_contents = true
	_lb_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_lb_clip.gui_input.connect(_lb_input)
	players_panel.add_child(_lb_clip)
	_lb_clip.add_child(v)
	_lb_list = v
	var ps: Array = Game.players.duplicate()
	ps.sort_custom(func(a, b): return (a.alive and not b.alive) or (a.alive == b.alive and a.hp > b.hp))
	_rows = {}
	for p in ps:
		# 모든 줄을 같은 여백의 칸에 담아, '나' 강조가 있어도 아이콘·바가 한 줄로 정렬되게
		var cell := PanelContainer.new()
		var sb := Style.box(Color("#ffe8f3") if Game.is_me(p) else Color(0, 0, 0, 0), Style.INK if Game.is_me(p) else Color(0, 0, 0, 0), 8, 2 if Game.is_me(p) else 0, 0)
		# 왼쪽은 아바타(둥근 칩)라 좁게, 오른쪽 체력 숫자는 둥근 끝에 닿지 않게 넉넉히
		sb.content_margin_left = 5
		sb.content_margin_right = 14
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		if Game.phase == "planning" and not Game.is_me(p) and int(Game.me().get("next_opp", -1)) == p.idx:
			sb.bg_color = Color("#fff1e0")
			sb.border_color = Style.hex("#ff8a3d")
			sb.set_border_width_all(2)
		cell.add_theme_stylebox_override("panel", sb)
		cell.set_meta("pidx", p.idx)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var av := Style.avatar(p, 16 if compact else 19)
		av.custom_minimum_size = Vector2(32, 27) if compact else Vector2(38, 32)
		row.add_child(av)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# 1줄: 이름(+VS) ……… 체력 숫자 / 2줄: 체력 바 (줄 높이를 아껴 8명이 한 패널에 들어가게)
		var nm := HBoxContainer.new()
		nm.add_theme_constant_override("separation", 4)
		# 한 번 맞붙은 봇: 운영 스타일 배지
		if not p.human and PlayerPeek.style_id(p) != "" and PlayerPeek.style_known(p):
			var si := GameIcon.rect(PlayerPeek.STYLE_ICON.get(PlayerPeek.style_id(p), "star"), 13 if compact else 15)
			si.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			nm.add_child(si)
		var nl := Style.label(Game.pname(p), 14 if compact else 16, Style.INK if p.alive else Style.INK_SOFT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		nm.add_child(nl)
		if Game.variant == "crown" and Game.crowns(p) > 0:
			for _c in Game.crowns(p):
				nm.add_child(GameIcon.rect("crown", 14 if compact else 17))
		var next_opp: bool = Game.phase == "planning" and p.alive and int(Game.me().get("next_opp", -1)) == p.idx
		if Game.opponent is int and Game.opponent == p.idx:
			nm.add_child(Style.chip("VS", Style.RED, 13))
		elif next_opp:
			nm.add_child(Style.chip(tr("LBL_NEXT_OPP"), Style.hex("#ff8a3d"), 12))
		var n := Style.label(str(maxi(0, p.hp)) if p.alive else tr("LBL_PLACE") % p.place, 13 if compact else 15, Style.INK if p.alive else Style.INK_SOFT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		nm.add_child(n)
		info.add_child(nm)
		var b := bar(p.hp / float(Game.start_hp()) if p.alive else 0.0, Style.PINK if Game.is_me(p) else Color("#7ad1a8"), 120 if compact else 140, 8 if compact else 10)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(b)
		row.add_child(info)
		if not p.alive:
			cell.modulate.a = 0.55
			cell.set_meta("dead", true)
		cell.add_child(row)
		v.add_child(cell)
		_rows[p.idx] = cell
		if Game.is_me(p):
			_lb_me = v.get_child_count() - 1
	var vm := v.get_combined_minimum_size()
	var rh := (vm.y + v.get_theme_constant("separation")) / maxf(1.0, ps.size())
	_lb_row_h = rh
	var show_rows := minf(ps.size(), 6.0) # 또렷한 5줄 + 위아래 반 줄씩
	_lb_clip.custom_minimum_size = Vector2(vm.x, rh * show_rows - v.get_theme_constant("separation"))
	v.size = vm
	_lb_scroll = clampf(_lb_scroll, 0.0, maxf(0.0, vm.y - _lb_clip.custom_minimum_size.y))
	if Time.get_ticks_msec() - _lb_user_t > 3000:
		_lb_scroll = _lb_target()
	_lb_apply()
	_lb_apply.call_deferred() # 줄 위치가 정해진 뒤

func _lb_target() -> float:
	if _lb_clip == null or _lb_list == null:
		return 0.0
	var h := _lb_clip.custom_minimum_size.y
	var t := (_lb_me + 0.5) * _lb_row_h - h / 2.0
	return clampf(t, 0.0, maxf(0.0, _lb_list.size.y - h))

var _lb_press := Vector2.INF # 순위표를 누른 자리(끌지 않고 떼면 그 사람의 보드 엿보기)

func _lb_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_lb_press = e.global_position
		elif _lb_press != Vector2.INF and e.global_position.distance_to(_lb_press) < 10.0:
			_lb_press = Vector2.INF
			for idx in _rows:
				var cell: Control = _rows[idx]
				if is_instance_valid(cell) and cell.get_global_rect().has_point(e.global_position) and idx < Game.players.size():
					Audio.sfx("ui_open")
					PlayerPeek.open(self, Game.players[idx], compact)
					break
	if e is InputEventMouseMotion and _lb_press != Vector2.INF and e.global_position.distance_to(_lb_press) >= 10.0:
		_lb_press = Vector2.INF
	var dy := 0.0
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		dy = -e.relative.y
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		dy = _lb_row_h * (-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
	if dy == 0.0:
		return
	var mx := maxf(0.0, _lb_list.size.y - _lb_clip.custom_minimum_size.y)
	_lb_scroll = clampf(_lb_scroll + dy, 0.0, mx)
	_lb_user_t = Time.get_ticks_msec()
	_lb_apply()
	_lb_clip.accept_event()

## 순위표 창 반영(1위·꼴찌가 끝에 닿으면 그쪽은 또렷)
func _lb_apply() -> void:
	if _lb_list == null or not is_instance_valid(_lb_list):
		return
	_win_fade(_lb_list, _lb_clip.custom_minimum_size.y, _lb_scroll, _lb_row_h)

## 이 유닛 중 가장 높은 별(없으면 0) — 2·3성만 있어도 상점에 '보유' 표시
func _owned_star(me: Dictionary, def_id: String) -> int:
	var best := 0
	for u in me.bench:
		if u != null and u.def == def_id:
			best = maxi(best, int(u.star))
	for b in me.board:
		if b.unit.def == def_id:
			best = maxi(best, int(b.unit.star))
	return best

## 합성 재료가 되는 1성 수
func _owned(me: Dictionary, def_id: String) -> int:
	var n := 0
	for u in me.bench:
		if u != null and u.def == def_id and u.star == 1:
			n += 1
	for b in me.board:
		if b.unit.def == def_id and b.unit.star == 1:
			n += 1
	return n

## 이 유닛을 데려오면 보탬이 되는 시너지: 보드에 이미 있는(다른 종류) 유닛과 겹치는 특성 id, 많이 모은 순
## (같은 종류는 시너지 수가 늘지 않으므로 합성 쪽에서 따로 강조)
## completes_only: 데려오면 바로 2·4·6 단계가 켜지는 특성만
func _synergy_hits(me: Dictionary, def_id: String, completes_only := false) -> Array:
	var seen := {}
	var counts := {}
	var mine: Array = []
	for b in me.board: # 시너지 패널과 같은 기준(보드 위 유닛)
		mine.append(b.unit)
	for u in mine:
		if seen.has(u.def):
			continue
		seen[u.def] = true
		var ud: Dictionary = Defs.unit(u.def)
		for t in [ud.suit, ud.sector]:
			counts[t] = counts.get(t, 0) + 1
	if seen.has(def_id):
		return []
	for u in me.bench: # 대기석에 있는 같은 종류도 이미 가진 것(시너지 수가 늘지 않음)
		if u != null and u.def == def_id:
			return []
	var d: Dictionary = Defs.unit(def_id)
	var out: Array = []
	for t in [d.suit, d.sector]:
		if t != "W" and counts.get(t, 0) > 0 and (not completes_only or (counts[t] + 1) in Defs.TRAIT_THRESHOLDS):
			out.append(t)
	out.sort_custom(func(a, b): return counts[a] > counts[b])
	return out

## 보드 위(서로 다른 종류) 유닛 중 특성 t 를 가진 수
func _trait_count(me: Dictionary, t: String) -> int:
	var seen := {}
	for b in me.board:
		var ud: Dictionary = Defs.unit(b.unit.def)
		if not seen.has(b.unit.def) and (ud.suit == t or ud.sector == t):
			seen[b.unit.def] = true
	return seen.size()

## 고르기 강조 테두리 색: 합성 = 금색(1개), 바로 시너지 단계가 켜짐 = 특성색(최대 2개, 바깥→안쪽)
## (조금이라도 겹치는 특성은 카드의 특성 표시만 색칠 — 문양이 4개뿐이라 테두리까지 켜면 거의 다 빛난다)
func _pick_glow(me: Dictionary, def_id: String) -> Array:
	if _owned(me, def_id) >= Defs.MERGE_COPIES - 1:
		return [Style.GOLD]
	return _synergy_hits(me, def_id, true).map(func(t): return Color.html(Defs.trait_def(t).color))

## 카드 위에 겹치는 강조 테두리(눌림을 막지 않음)
static func _glow_ring(parent: Control, cols: Array, radius: int, w: int) -> void:
	for i in mini(cols.size(), 2):
		var gp := Panel.new()
		var gs := Style.box(Color(0, 0, 0, 0), cols[i], radius - i * w, w if i == 0 else maxi(2, w - 2), 0)
		gp.add_theme_stylebox_override("panel", gs)
		gp.set_anchors_preset(Control.PRESET_FULL_RECT)
		var inset := i * w
		gp.offset_left = inset
		gp.offset_top = inset
		gp.offset_right = -inset
		gp.offset_bottom = -inset
		gp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(gp)

## 특성 표시 조각: 시너지가 맞으면 특성색 바탕의 흰 글씨, 아니면 옅은 글씨
static func _tag_piece(text: String, col: Color, hit: bool, size: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Style.box(col if hit else col.lerp(Color.WHITE, 0.84), Color(0, 0, 0, 0), 6, 0, 0)
	if not hit: # 연한 칩: 같은 모양, 세력색 얇은 테두리
		sb.border_blend = false
		sb.set_border_width_all(1)
		sb.border_color = col.lerp(Color.WHITE, 0.35)
	sb.content_margin_left = 9 # 알약 끝 곡선에 첫·끝 글자가 닿지 않게
	sb.content_margin_right = 9
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(Style.label(text, size, Color.WHITE if hit else col.darkened(0.25)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

## 스토리: 오른쪽 위 패널 = 스테이지 이름 · 남은 목숨 · 별 목표(지금 보드로 이뤄지는 목표는 ✔)
## 엔드리스 딜: 순위표 대신 목숨 · 지금 · 최고 기록 · 다음 선물
func _build_endless_panel() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2 if compact else 4)
	players_panel.add_child(v)
	v.add_child(title(tr("VAR_endless"), 15 if compact else 18))
	var lv := HBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	lv.add_child(Style.label(tr("LBL_LIVES"), 13 if compact else 15, Style.INK_SOFT))
	for i in int(Defs.VARIANTS.endless.lives):
		lv.add_child(GameIcon.rect("heart" if i < Game.lives else "heart_empty", 16 if compact else 19))
	v.add_child(lv)
	var best := int(Records.stat("endless_best", 0))
	for row in [["LBL_ENDLESS_NOW", "%d-%d" % [Game.stage, Game.round]], ["LBL_ENDLESS_BEST", Game.endless_label(best)]]:
		var r := HBoxContainer.new()
		var k := Style.label(tr(row[0]), 13 if compact else 15, Style.INK_SOFT)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(k)
		r.add_child(Style.label(row[1], 15 if compact else 18, Style.INK))
		v.add_child(r)
	var next_gift := Game.stage + 1
	while next_gift < 4 or (next_gift - 1) % 3 != 0:
		next_gift += 1
	var gl := Style.label(tr("LBL_NEXT_GIFT") % next_gift, 12 if compact else 14, Style.INK_SOFT)
	v.add_child(gl)
	var me := Game.me()
	if int(me.get("free_rerolls", 0)) > 0:
		v.add_child(Style.label(tr("LBL_FREE_REROLLS") % int(me.free_rerolls), 12 if compact else 14, Style.INK_SOFT))

func _build_story_panel() -> void:
	var st: Dictionary = Game.story
	var spec: Dictionary = st.spec
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2 if compact else 4)
	players_panel.add_child(v)
	var t := title(tr("STG_" + st.id), 15 if compact else 18)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if not Story.is_battle_only(spec):
		var lv := HBoxContainer.new()
		lv.add_theme_constant_override("separation", 2)
		lv.add_child(Style.label(tr("LBL_LIVES"), 13 if compact else 15, Style.INK_SOFT))
		for i in int(spec.get("lives", 1)):
			lv.add_child(GameIcon.rect("heart" if i < st.lives else "heart_empty", 16 if compact else 19))
		v.add_child(lv)
	var me := Game.me()
	var defs: Array = []
	for b in me.board:
		defs.append(b.unit.def)
	var opt := {"ban_suit": String(Game.boss.get("ban", "H")) if Game.boss.get("rule", "") == "BAN_SUIT" else ""}
	var snap := {"hand": Poker.evaluate(_cards_of(me.board), opt).type if me.board.size() > 0 else "HIGH_CARD", "traits": Synergy.compute_traits(me.board), "units": defs}
	var rows := [[tr("GOAL_CLEAR"), null]]
	for g in spec.goals:
		var live = null
		if g.type in ["trait", "hand", "suit", "use"]:
			live = Story.goal_met(g, snap, null, st.losses)
		elif g.type == "lives":
			live = st.losses <= int(g.lost)
		rows.append([Story.goal_text(g), live])
	for i in rows.size():
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 4)
		r.add_child(Style.label("★", 14 if compact else 17, Style.GOLD.darkened(0.1)))
		var gl := Style.label(rows[i][0], 12 if compact else 14, Style.INK)
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(gl)
		if rows[i][1] != null:
			r.add_child(Style.label("✔" if rows[i][1] else "·", 14 if compact else 16, Style.GREEN if rows[i][1] else Style.INK_SOFT))
		v.add_child(r)

static func _cards_of(placed: Array) -> Array:
	var cards: Array = []
	for p in placed:
		var d: Dictionary = Defs.unit(p.unit.def)
		cards.append({"uid": p.unit.uid, "rank": d.rank, "suit": d.suit, "gap": d.get("gap", false)})
	return cards

## 퍼즐: 상점 자리에 출전 수 + 힌트
func _build_puzzle_bar() -> void:
	var me := Game.me()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	shop.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 150 if compact else 190
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(Style.label(tr("LBL_PUZZLE_SLOTS") % [me.board.size(), me.level], 19 if compact else 24, Style.INK))
	h.add_child(left)
	shop_left = left
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", Style.box(Color("#fffaf0"), Color("#e6d6c0"), 16, 2, 0))
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hint := Style.label(tr("STG_" + Game.story.id + "_HINT"), 15 if compact else 19, Style.INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# 줄바꿈 글은 폭이 정해지기 전 최소 높이가 한 글자 폭 기준으로 잡혀 상점이 화면만큼 커짐
	# → 높이가 정해진 스크롤 칸 안에 넣어 막대가 절대 커지지 않게 (긴 힌트는 칸 안에서 스크롤)
	var box := ScrollContainer.new()
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.custom_minimum_size.y = 76 if compact else 100
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := VBoxContainer.new() # 짧은 힌트는 칸 가운데에
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.alignment = BoxContainer.ALIGNMENT_CENTER
	fill.add_child(hint)
	box.add_child(fill)
	mid.add_child(box)
	h.add_child(mid)
	shop_cards = mid
	shop_right = mid

func _build_shop() -> void:
	clear(shop)
	if Game.is_puzzle():
		_build_puzzle_bar()
		return
	var me := Game.me()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	shop.add_child(h)
	# 왼쪽: 레벨/경험치 + 버튼
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 150 if compact else 190
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 4 if compact else 8)
	var lv := HBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	var lvl := Style.label(tr("LBL_LEVEL") % me.level, 21 if compact else 26, Style.INK)
	lv.add_child(lvl)
	var maxed: bool = me.level >= Game.max_level(me)
	var need: int = Defs.xp_need(me.level)
	# 경험치 바: 아래 버튼 열 끝까지 길게(레벨 글자 옆 남은 폭 전부), 숫자는 바 안에
	var xw := maxf(70.0, left.custom_minimum_size.x - lvl.get_combined_minimum_size().x - 6.0)
	lv.add_child(bar(1.0 if maxed else me.xp / float(maxi(1, need)), Style.SKY, xw, 20 if compact else 24, "MAX" if maxed else "%d/%d" % [me.xp, need]))
	left.add_child(lv)
	var xb := Style.icon_button("coin", "%s  %d" % [tr("BTN_XP"), Defs.XP_COST], Color("#d9f2ff"), 16 if compact else 18, Game.buy_xp, true)
	xb.disabled = me.gold < Defs.XP_COST or maxed
	xb.tooltip_text = "F"
	xb.custom_minimum_size.y = 38 if compact else 44
	left.add_child(xb)
	var free_rr := int(me.get("free_rerolls", 0))
	var rb := Style.icon_button("gift" if free_rr > 0 else "coin", "%s  %d" % [tr("BTN_REROLL"), free_rr if free_rr > 0 else Defs.REROLL_COST], Color("#ffe6f1"), 16 if compact else 18, Game.reroll, true)
	rb.disabled = me.gold < Defs.REROLL_COST and free_rr <= 0
	rb.tooltip_text = "D"
	rb.custom_minimum_size.y = 38 if compact else 44
	left.add_child(rb)
	h.add_child(left)
	shop_left = left
	# 가운데: 카드 5장
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8 if compact else 10)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in me.shop.size():
		cards.add_child(_shop_card(me, i))
	h.add_child(cards)
	shop_cards = cards
	if Game.shop_closed():
		# 셔플·증강을 고르는 중: 지금 상점은 곧 새로 뽑히므로 흐리게 하고 못 누르게
		rb.disabled = true
		cards.modulate = Color(1, 1, 1, 0.3)
		for c in cards.get_children():
			if c is Button:
				c.disabled = true
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var note := Style.chip(tr("LBL_SHOP_CLOSED"), Style.INK, 15 if compact else 18)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		note.grow_horizontal = Control.GROW_DIRECTION_BOTH
		note.grow_vertical = Control.GROW_DIRECTION_BOTH
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(note)
		shop.add_child(holder)
	# 오른쪽: 골드·잠금·연승
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 112 if compact else 150
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	var g := HBoxContainer.new()
	var gi := GameIcon.rect("coin", 26 if compact else 32)
	gi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_child(gi)
	g.add_child(Style.label(str(me.gold), 32 if compact else 40, Style.INK, 0))
	right.add_child(g)
	right.add_child(Style.label(tr("LBL_INTEREST") % mini(5, int(me.gold / 10)), 13 if compact else 15, Style.INK_SOFT))
	var lk := Style.icon_button("lock" if me.locked else "unlock", tr("BTN_UNLOCK") if me.locked else tr("BTN_LOCK"), Style.GOLD if me.locked else Style.PAPER, 14 if compact else 16, Game.toggle_lock)
	lk.tooltip_text = tr("LBL_LOCK_TIP").replace(". ", ".\n").replace("。", "。\n").strip_edges() # 기본 툴팁은 줄바꿈을 안 해서 문장마다 끊음
	right.add_child(lk)
	var st: int = me.streak
	if st > 1:
		right.add_child(GameIcon.row("fire", tr("LBL_STREAK_WIN") % st, 15, Style.RED))
	elif st < -1:
		right.add_child(GameIcon.row("drop", tr("LBL_STREAK_LOSS") % -st, 15, Style.SKY))
	h.add_child(right)
	shop_right = right

func _shop_card(me: Dictionary, i: int) -> Control:
	var id = me.shop[i]
	if id == null:
		var e := PanelContainer.new()
		e.add_theme_stylebox_override("panel", Style.box(Color(1, 1, 1, 0.35), Color("#e0d6e8"), 16, 2, 0))
		e.custom_minimum_size = Vector2(148, 110) if compact else Vector2(196, 150)
		return e
	var d: Dictionary = Defs.unit(id)
	var cc := Color.html(Defs.COST_COLOR[d.cost])
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	# 촘촘 배치에서는 카드 전체를 비율대로 줄인다(기준 196x150)
	var k := 0.755 if compact else 1.0
	b.custom_minimum_size = Vector2(196, 150) * k
	var sb := Style.box(Color.WHITE, cc, 16, 4, 4)
	sb.set_content_margin_all(0)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color("#fffbe8")
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("disabled", sb)
	b.pressed.connect(Game.buy.bind(i))
	var afford: bool = me.gold >= d.cost
	# 초상화 배경 (섹터 하늘색 → 섹터색)
	var port := Panel.new()
	var sec: Dictionary = Defs.SECTOR_INFO.get(d.sector, {"sky": "#efe6ff", "color": "#c8b8ff"})
	var ps := Style.box(Color.html(sec.sky), Color(0, 0, 0, 0), 12, 0, 0)
	ps.corner_radius_bottom_left = 0
	ps.corner_radius_bottom_right = 0
	port.add_theme_stylebox_override("panel", ps)
	# 아래 글자 칸(이름 + 진영·보유 한 줄)은 카드 바닥에 붙이고, 초상화가 남는 높이를 다 쓴다
	# (상점이 카드를 위아래로 늘려도 이름·진영 사이나 아래에 빈 띠가 생기지 않게)
	var bot := (61.0 if compact else 53.0) * k # 작은 화면은 글자가 비율보다 커서 아래 칸을 넉넉히
	port.set_anchors_preset(Control.PRESET_FULL_RECT)
	port.offset_left = 4
	port.offset_top = 4
	port.offset_right = -4
	port.offset_bottom = -bot
	port.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(port)
	var th := thumb(id, int(112 * k), Game.me().get("skins", {}).get(id, "")) # 사면 입을 스킨으로 보여 줌
	port.add_child(th)
	th.anchor_top = 1.0
	th.anchor_bottom = 1.0
	th.offset_left = 40 * k
	th.offset_right = th.offset_left + 112 * k
	th.offset_bottom = 4 * k
	th.offset_top = th.offset_bottom - 112 * k
	var mc := mini_card(d.rank, d.suit, true)
	mc.position = Vector2(5, 5)
	if compact:
		mc.scale = Vector2(0.8, 0.8)
	port.add_child(mc)
	var ones := _owned(me, id)
	var owned := _owned_star(me, id)
	var oc: Control = null
	var osz_w := 0.0
	if owned > 0:
		var will_merge := ones >= Defs.MERGE_COPIES - 1 # 하나 더 사면 바로 별이 오른다
		# 보유 딱지: 카드 오른쪽 아래(코스트 밑) → 오른쪽 위 시너지 딱지와 겹치지 않음
		oc = Style.chip(tr("LBL_MERGE") if will_merge else tr("LBL_OWNED_STAR") % owned, Style.GOLD if will_merge else Style.INK, 10 if compact else 12)
		var osb := (oc.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		osb.content_margin_top = 0 # 진영 줄 높이에 맞춰 납작하게(위 이름 줄을 침범하지 않게)
		osb.content_margin_bottom = 0
		osb.content_margin_left = 9
		osb.content_margin_right = 9
		oc.add_theme_stylebox_override("panel", osb)
		oc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(oc)
		oc.reset_size()
		var osz := oc.size
		osz_w = osz.x
		oc.anchor_left = 1.0
		oc.anchor_right = 1.0
		oc.anchor_top = 1.0
		oc.anchor_bottom = 1.0
		oc.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		oc.grow_vertical = Control.GROW_DIRECTION_BEGIN
		oc.offset_right = -10
		oc.offset_bottom = -7 * k
		oc.offset_left = oc.offset_right - osz.x
		oc.offset_top = oc.offset_bottom - osz.y
	# 역할(탱커·전사…): 초상화 왼쪽 아래
	var rc := Style.icon_chip(Defs.ROLE_ICON.get(d.role, "sword"), tr("ROLE_" + d.role), Color(1, 1, 1, 0.88), 10 if compact else 12, Style.INK)
	rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port.add_child(rc)
	rc.reset_size()
	var rsz := rc.size
	# 진영색 칸 안쪽 아래에 고정(글꼴이 늦게 잡혀 키가 커져도 위로 자라서 흰 띠를 넘지 않게)
	rc.anchor_top = 1.0
	rc.anchor_bottom = 1.0
	rc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rc.offset_left = 4 * k
	rc.offset_right = rc.offset_left + rsz.x
	rc.offset_bottom = -5 * k
	rc.offset_top = rc.offset_bottom - rsz.y
	# 코스트: 초상화 오른쪽 아래 모서리에 걸쳐 붙임 → 아래 이름·특성 줄은 카드 폭을 온전히 쓴다
	var cost := Style.icon_chip("coin", str(d.cost), cc, 13 if compact else 16)
	b.add_child(cost)
	cost.reset_size()
	var csz := cost.size # 앵커를 바꾸면 size 가 다시 계산되므로 먼저 잡아 둔다
	# 오른쪽 끝에 고정하고 왼쪽으로 자라게 (글꼴이 늦게 잡혀 폭이 바뀌어도 카드 밖으로 안 나감)
	cost.anchor_left = 1.0
	cost.anchor_right = 1.0
	cost.anchor_top = 1.0
	cost.anchor_bottom = 1.0
	cost.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cost.offset_right = -8
	cost.offset_left = -8 - csz.x
	cost.offset_top = -bot - csz.y * 0.62
	cost.offset_bottom = cost.offset_top + csz.y
	var nm := Style.label(Defs.unit_name(id), 15 if compact else 19, Style.INK)
	nm.clip_text = true
	nm.anchor_top = 1.0
	nm.anchor_bottom = 1.0
	nm.offset_left = 14 # 카드 아래 둥근 모서리에서 띄움
	nm.offset_right = 14 + 196 * k - cost.size.x - 29
	nm.offset_top = -bot
	nm.offset_bottom = -bot + (30.0 if compact else 24.0) * k
	# 긴 이름(예: ウルフライダー)은 말줄임 대신 글자를 조금 줄여 다 보이게
	var fs0 := 15 if compact else 19
	var fnt := Style.font()
	var room := 196 * k - cost.size.x - 29
	while fs0 > 11 and fnt.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0).x > room:
		fs0 -= 1
	nm.add_theme_font_size_override("font_size", fs0)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(nm)
	var hits := _synergy_hits(me, id)
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 5)
	# 진영 줄: 이름과 살짝 띄워(CJK 글꼴은 줄 상자가 커서 붙어 보임) 카드 바닥 쪽, 보유 딱지와 같은 줄
	tags.anchor_top = 1.0
	tags.anchor_bottom = 1.0
	tags.offset_left = 13
	tags.offset_right = 13 + 176 * k - (osz_w + 10 if oc else 0.0)
	tags.offset_top = -bot + (34.0 if compact else 28.0) * k
	tags.offset_bottom = tags.offset_top + 18 * k
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := 11 if compact else 13
	# 무늬(♠ 등)는 왼쪽 위 카드에 이미 있으므로 여기엔 진영만
	# 모든 카드에서 같은 칩 모양: 사면 그 세력 수가 오르면 진한 칩, 아니면(이미 보유 등) 같은 색의 연한 칩
	# 칸이 모자라면(보유 딱지 옆·긴 이름) 글자를 조금 줄여 다 보이게
	var tag_room := 176 * k - (osz_w + 10 if oc else 0.0) - 10.0
	while ts > 9 and fnt.get_string_size(tr("SECTOR_" + d.sector), HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > tag_room:
		ts -= 1
	tags.add_child(_tag_piece(tr("SECTOR_" + d.sector), Color.html(str(Defs.trait_def(d.sector).get("color", "#7a6d8f"))), d.sector in hits, ts))
	tags.clip_contents = true
	b.add_child(tags)
	# 바로 켜지는 시너지: 오른쪽 위에 '특성 이름 + 단계 수' (예: 아이언 4)
	var up := _synergy_hits(me, id, true)
	if not up.is_empty():
		var t: String = up[0]
		var n_next := _trait_count(me, t) + 1
		var tcol := Color.html(Defs.trait_def(t).color)
		var sc := _sticker(Style.trait_chip(Defs.trait_def(t), "%s %d" % [tr("TRAIT_" + t), n_next], tcol, 11 if compact else 13))
		port.add_child(sc)
		# 카드 칸 오른쪽 위에 붙임. 왼쪽 무늬 카드와 겹칠 만큼 길면 이름을 빼고 '아이콘 + 수'만
		if not _pin_top_right(sc, 188 * k, 6 * k, 44 * k):
			sc.queue_free()
			sc = _sticker(Style.trait_chip(Defs.trait_def(t), str(n_next), tcol, 11 if compact else 13))
			port.add_child(sc)
			_pin_top_right(sc, 188 * k, 6 * k)
	if not afford:
		b.modulate = Color(1, 1, 1, 0.55)
	var glow := _pick_glow(me, id)
	_glow_ring(b, glow, 16, 5)
	if not glow.is_empty():
		for st in ["normal", "hover", "pressed", "disabled"]: # 카드 뒤로 번지는 빛
			var gsb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
			gsb.shadow_color = Color(glow[0], 0.75)
			gsb.shadow_size = 9
			gsb.shadow_offset = Vector2.ZERO
			b.add_theme_stylebox_override(st, gsb)
	return b

## 딱지를 부모 칸의 오른쪽 위 안쪽에 맞춰 붙인다. 왼쪽 여백(min_left)보다 넓으면 false.
## 상점 카드의 시너지 딱지: 흰 테두리 + 작은 그림자로 '붙인 스티커'처럼 (초상화 배경에 묻히지 않게)
static func _sticker(c: PanelContainer) -> PanelContainer:
	var sb := (c.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.border_blend = false
	sb.set_border_width_all(2)
	sb.border_color = Color.WHITE
	sb.shadow_color = Color(0.2, 0.1, 0.3, 0.35)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 1)
	c.add_theme_stylebox_override("panel", sb)
	return c

func _pin_top_right(chip: Control, parent_w: float, top: float, min_left := 0.0) -> bool:
	chip.reset_size()
	var csz := chip.size
	var x := parent_w - csz.x - 5.0
	# 오른쪽 끝에 고정(부모 폭이 늦게 정해져도 따라감)
	chip.anchor_left = 1.0
	chip.anchor_right = 1.0
	chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chip.offset_right = -5.0
	chip.offset_left = -5.0 - minf(csz.x, parent_w - 7.0)
	chip.offset_top = top
	chip.offset_bottom = top + csz.y
	return x >= min_left

func _build_inventory() -> void:
	clear(inventory)
	var me := Game.me()
	var px0 := 40.0 if compact else 50.0
	var pw := (2.0 if compact else 3.0) * (px0 + 8.0) + (1.0 if compact else 2.0) * 4.0 # 한 줄에 2(폰)·3칸
	inventory.custom_minimum_size.x = pw
	var augs: Array = me.get("augments", [])
	if not augs.is_empty():
		_build_aug_row(augs, pw)
	if me.items.is_empty():
		_pending_item = -1
		_place_inventory()
		return
	var head := Style.chip(tr("LBL_LOOT"), Style.INK, 14 if compact else 16)
	head.size_flags_horizontal = Control.SIZE_SHRINK_END
	inventory.add_child(head)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_END
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.custom_minimum_size.x = pw
	inventory.add_child(flow)
	var now := Time.get_ticks_msec()
	for i in me.items.size():
		var id: String = me.items[i]
		var b := Style.button("", Style.GOLD if _pending_item == i else Style.PAPER, 18 if compact else 22, _toggle_item.bind(i))
		var px := 40.0 if compact else 50.0
		b.custom_minimum_size = Vector2(px + 8, px + 8)
		var ic := ItemIcon.make(id, px)
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in [SIDE_LEFT, SIDE_TOP]: ic.set_offset(side, 4)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]: ic.set_offset(side, -4)
		b.add_child(ic)
		if _upgraded.get(id, -100000) > now - 6000: # 방금 합쳐진 아이템: 금빛 테두리 + "UP" 딱지
			var glow := Panel.new()
			glow.add_theme_stylebox_override("panel", Style.box(Color(0, 0, 0, 0), Style.GOLD, 14, 4, 0))
			glow.set_anchors_preset(Control.PRESET_FULL_RECT)
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(glow)
			var tag := Style.chip("UP", Style.PINK, 11)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.position = Vector2(px - 14, -10)
			b.add_child(tag)
		flow.add_child(b)
	if _pending_item >= 0 and _pending_item < me.items.size():
		var id: String = me.items[_pending_item]
		var tip := Style.chip("%s · %s\n%s\n%s" % [Defs.item_name(id), Defs.item_desc(id), tr("LBL_EQUIP_HINT"), tr("LBL_ITEM_UP_HINT")], Style.PINK, 13 if compact else 15)
		var tl := tip.get_child(0) as Label
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size.x = maxf(pw, 200.0) - 20
		tip.size_flags_horizontal = Control.SIZE_SHRINK_END
		inventory.add_child(tip)
	_place_inventory()
	_place_inventory.call_deferred() # 줄바꿈 글 높이가 정해진 뒤 한 번 더

## 은총 줄: 고른 은총을 등급 틀(실버·골드·프리즘)에 담아 작게. 누르면 이름·효과를 펼친다
func _build_aug_row(augs: Array, pw: float) -> void:
	var head := Style.chip(tr("LBL_BOONS"), Style.INK, 14 if compact else 16)
	head.size_flags_horizontal = Control.SIZE_SHRINK_END
	inventory.add_child(head)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_END
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.custom_minimum_size.x = pw
	inventory.add_child(flow)
	var px := 34.0 if compact else 42.0
	for id in augs:
		var aid: String = id
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(px, px)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		var frame := AugTier.make(int(Defs.augment_def(aid).get("tier", 1)), 10.0, 3.0)
		frame.hot = aid == _shown_aug
		b.add_child(frame)
		var ic := AugIcon.make(aid, px - 8)
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in [SIDE_LEFT, SIDE_TOP]: ic.set_offset(side, 4)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]: ic.set_offset(side, -4)
		b.add_child(ic)
		b.pressed.connect(func():
			Audio.sfx("ui_click")
			_shown_aug = "" if _shown_aug == aid else aid
			_build_inventory())
		flow.add_child(b)
	if _shown_aug in augs:
		var t := int(Defs.augment_def(_shown_aug).tier)
		var tip := Style.chip("%s · %s\n%s" % [tr("AUG_" + _shown_aug), tr("LBL_TIER_%d" % t), tr("AUG_%s_DESC" % _shown_aug)], AugTier.NAME_COL[t].darkened(0.15), 13 if compact else 15)
		var tl := tip.get_child(0) as Label
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size.x = maxf(pw, 200.0) - 20
		tip.size_flags_horizontal = Control.SIZE_SHRINK_END
		tip.mouse_filter = Control.MOUSE_FILTER_STOP
		tip.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				_shown_aug = ""
				_build_inventory.call_deferred())
		inventory.add_child(tip)
	elif _shown_aug != "":
		_shown_aug = ""

## 점수판 바로 아래 오른쪽 정렬 (점수판 높이가 바뀌면 다시)
## 일시정지 버튼(위 진행 막대 끝)과 점수판이 만나는 오른쪽 위 구석: 점수판 왼쪽, 진행 막대 아래에 오른쪽 맞춤
func _place_inventory() -> void:
	inventory.reset_size()
	var isz := inventory.get_combined_minimum_size()
	var right := size.x - 14.0 - players_panel.custom_minimum_size.x - 10.0
	var top := tracker.position.y + tracker.get_combined_minimum_size().y * tracker.scale.y + 8.0
	inventory.position = Vector2(right - isz.x, top)

## 아이템 칩: 아이콘 + 이름(+단계) + 효과
func _item_chip(id: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", Style.box(Color("#fff3d6"), Style.GOLD, 12, 2, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.add_child(ItemIcon.make(id, 26))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.add_child(Style.label(Defs.item_name(id), 13, Style.INK))
	v.add_child(Style.label(Defs.item_desc(id), 11, Style.INK_SOFT))
	h.add_child(v)
	c.add_child(h)
	return c

func _toggle_item(i: int) -> void:
	_pending_item = -1 if _pending_item == i else i
	if _pending_item >= 0 and Game.selected != "":
		# 이미 선택된 유닛이 있으면 바로 장착
		var uid := Game.selected
		var it := _pending_item
		_pending_item = -1
		Game.equip(it, uid)
		return
	_build_inventory()

func pending_item() -> int:
	return _pending_item

func clear_pending_item() -> void:
	_pending_item = -1

func _build_unit_info() -> void:
	clear(unit_info)
	unit_info.visible = false
	# 셔플 게이트에서 눌러 본 유닛: 같은 창 + [데려오기] 확정 버튼
	var draft_pick: bool = Game.phase == "draft" and Game.draft_sel >= 0 and Game.draft_sel < Game.draft.size()
	if Game.selected == "" and not draft_pick:
		return
	if Game.joker_pick != "" and not draft_pick: # 대체할 유닛을 고르는 동안은 정보창을 접어 보드를 가리지 않게
		return
	var me := Game.me()
	var f := {}
	var u: Dictionary
	if draft_pick:
		var dd: Dictionary = Game.draft[Game.draft_sel]
		u = {"uid": "", "def": dd.def, "star": 1, "items": [dd.item]}
	else:
		f = Game.find_unit(me, Game.selected)
		if f.is_empty():
			return
		u = f.unit
	unit_info.visible = true
	var d: Dictionary = Defs.unit(u.def)
	var sm: float = Defs.STAR_MULT[u.star]
	var v := VBoxContainer.new()
	unit_info.add_child(v)
	var head := HBoxContainer.new()
	var portrait := PanelContainer.new()
	portrait.add_theme_stylebox_override("panel", Style.box(Color.html(Defs.SECTOR_INFO.get(d.sector, {"sky": "#efe6ff"}).sky), Color.html(Defs.COST_COLOR[d.cost]), 14, 3, 0))
	portrait.add_child(thumb(u.def, 60 if compact else 76, u.get("skin", "")))
	head.add_child(portrait)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := HBoxContainer.new()
	nm.add_child(Style.label(Defs.unit_name(u.def), 24, Style.INK))
	if not draft_pick:
		nm.add_child(Style.label("★".repeat(u.star), 20, Style.GOLD, 4))
	hv.add_child(nm)
	var tags := HBoxContainer.new()
	tags.add_child(mini_card(d.rank, d.suit, true))
	if d.suit != "W":
		tags.add_child(Style.chip(tr("TRAIT_" + d.suit), Color.html(Defs.trait_def(d.suit).color), 14))
		tags.add_child(Style.chip(tr("TRAIT_" + d.sector), Color.html(Defs.trait_def(d.sector).color), 14))
	else:
		tags.add_child(Style.chip(tr("LBL_WILD"), Color("#a35cff"), 14))
	tags.add_child(Style.icon_chip(Defs.ROLE_ICON.get(d.role, "sword"), tr("ROLE_" + d.role), Color("#ece4f3"), 14, Style.INK))
	hv.add_child(tags)
	var cr := GameIcon.row("coin", tr("LBL_COST") % d.cost, 15, Style.INK_SOFT)
	cr.alignment = BoxContainer.ALIGNMENT_BEGIN
	hv.add_child(cr)
	head.add_child(hv)
	var close := Style.button("✕", Style.PAPER, 16, Game.select_draft.bind(-1) if draft_pick else Game.select.bind(""))
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(close)
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	var stats := [["LBL_HP", str(roundi(d.hp * sm))], ["LBL_AD", str(roundi(d.ad * sm))], ["LBL_AS", "%.2f" % d["as"]],
		["LBL_RANGE", str(d.range)], ["LBL_ARMOR", str(d.armor)], ["LBL_MR", str(d.mr)]]
	for s in stats:
		var cell := PanelContainer.new()
		var cs := Style.box(Color("#f6f0fa"), Color(0, 0, 0, 0), 10, 0, 0)
		cs.content_margin_top = 2
		cs.content_margin_bottom = 2
		cell.add_theme_stylebox_override("panel", cs)
		cell.custom_minimum_size.x = 96
		var cv := HBoxContainer.new()
		var k := Style.label(tr(s[0]), 13, Style.INK_SOFT)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_child(k)
		cv.add_child(Style.label(s[1], 15 if compact else 17, Style.INK))
		cell.add_child(cv)
		grid.add_child(cell)
	v.add_child(grid)
	var ab := PanelContainer.new()
	ab.add_theme_stylebox_override("panel", Style.box(Color("#f3ecff"), Color("#c4a8ff"), 12, 2, 0))
	var av := VBoxContainer.new()
	var an := HBoxContainer.new()
	an.add_child(Style.label(tr("UNIT_" + u.def + "_SKILL"), 18, Color("#7a4fd0")))
	an.add_child(Style.label(tr("LBL_MANA") % d.mana, 14, Style.INK_SOFT))
	av.add_child(an)
	var desc := Style.label(tr("UNIT_" + u.def + "_SKILL_DESC"), 14 if compact else 15, Style.INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 300
	av.add_child(desc)
	ab.add_child(av)
	v.add_child(ab)
	if not u.items.is_empty():
		var ir := HBoxContainer.new()
		for it in u.items:
			ir.add_child(_item_chip(it))
		v.add_child(ir)
	if draft_pick:
		var take := Style.button(tr("LBL_DRAFT_TAKE"), Style.GOLD, 20, Game.pick_draft.bind(Game.draft_sel))
		take.custom_minimum_size.y = 48
		v.add_child(take)
	elif not (Game.phase == "combat" and f.where == "board"):
		v.add_child(Style.icon_button("coin", tr("LBL_SELL_FOR") % Game.sell_value(u), Color("#ffe1e5"), 17, Game.sell.bind(u.uid), true))
		if u.star >= 2:
			var note := tr("LBL_SELL_BONUS_NEXT") if u.get("fresh", false) else tr("LBL_SELL_BONUS") % Game.merge_bonus(u)
			var nl := Style.label(note, 13, Style.INK_SOFT)
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(nl)
		if int(u.get("pend", 0)) > 0:
			var pl := Style.label(tr("LBL_MERGE_GOLD_NEXT") % (int(u.pend) * Defs.MERGE_GOLD), 13, Color("#b07a00"))
			pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pl.custom_minimum_size.x = 300
			v.add_child(pl)
		if u.def == Defs.WILD_ID and Game.phase != "combat":
			# 조커 합성 대체: 코스트 3 이하 유닛과 같은 유닛(별 그대로)으로 바뀐다
			var picking: bool = Game.joker_pick == u.uid
			var n_t := Game.joker_targets(Game.me(), u.uid).size()
			var jb := Style.button(("✕ " + tr("BTN_CANCEL")) if picking else tr("BTN_JOKER_SUB"), Style.PAPER if picking else Color("#e9dcff"), 17, Game.start_joker_pick.bind(u.uid))
			jb.disabled = n_t == 0 and not picking
			v.add_child(jb)
			var hint := tr("LBL_JOKER_PICK") if picking else (tr("LBL_JOKER_SUB_DESC") % Defs.JOKER_SUB_MAX_COST if n_t > 0 else tr("LBL_JOKER_NO_TARGET") % Defs.JOKER_SUB_MAX_COST)
			var hl := Style.label(hint, 13, Color("#7a4fd0") if picking else Style.INK_SOFT)
			hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hl.custom_minimum_size.x = 300
			hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(hl)
	unit_info.reset_size()
	var ux := size.x - unit_info.size.x - 14
	var uy := size.y - shop_h - 24 - unit_info.size.y
	var pb := players_panel.position.y + players_panel.size.y + 8
	if draft_pick:
		# 셔플 게이트: 가운데 유닛들을 가리지 않게 오른쪽 끝에 (플레이어 목록 위를 덮어도 됨)
		uy = clampf(uy, 14, maxf(14, size.y - unit_info.size.y - 14))
	elif uy < pb: # 플레이어 목록과 겹치면 목록 왼쪽으로 비켜 선다(작은 화면·긴 설명)
		ux = players_panel.position.x - unit_info.size.x - 10
		# 화면 위로 잘리지 않게: 모자라면 상점 윗부분을 살짝 덮는다(유닛을 보는 동안만)
		uy = clampf(uy, 14, maxf(14, size.y - unit_info.size.y - 14))
	unit_info.position = Vector2(ux, uy)

## 조커 대체 고르기 중: 골드 바로 위에 [바꿀 유닛을 누르세요 · ✕ 취소하기]
func _build_joker_bar() -> void:
	clear(joker_bar)
	joker_bar.visible = Game.joker_pick != "" and Game.phase != "combat" and Game.combat == null
	if not joker_bar.visible:
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_END
	var hint := Style.label(tr("LBL_JOKER_PICK_COST") % Defs.JOKER_SUB_MAX_COST, 14 if compact else 16, Color("#7a4fd0"))
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(hint)
	var cb := Style.button("✕ " + tr("BTN_JOKER_CANCEL"), Style.RED, 16 if compact else 18, Game.cancel_joker_pick)
	cb.add_theme_color_override("font_color", Color.WHITE)
	cb.add_theme_color_override("font_hover_color", Color.WHITE)
	cb.add_theme_color_override("font_pressed_color", Color.WHITE)
	cb.custom_minimum_size = Vector2(118 if compact else 140, 40 if compact else 46)
	h.add_child(cb)
	joker_bar.add_child(h)
	joker_bar.reset_size()
	var sz := joker_bar.get_combined_minimum_size()
	joker_bar.size = sz
	joker_bar.position = Vector2(size.x - 14.0 - sz.x, size.y - shop_h - 10.0 - sz.y - 8.0)

func _build_modal() -> void:
	clear(modal)
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Game.phase == "gift" and not Game.gift_choices.is_empty():
		_build_gift_modal()
		return
	if Game.phase != "augment" or Game.augment_choices.is_empty():
		return
	if Game.augment_wait: # 온라인: 골랐고 다른 사람을 기다림
		var wl := Style.label(tr("LBL_WAITING_OTHERS"), 20 if compact else 26, Color.WHITE, 8)
		wl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		wl.grow_horizontal = Control.GROW_DIRECTION_BOTH
		wl.grow_vertical = Control.GROW_DIRECTION_BOTH
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		modal.add_child(wl)
		return
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	banner_box.visible = false # 증강 제목과 같은 자리 → 겹치지 않게 배너는 바로 닫음
	band.stop()
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.1, 0.24, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)
	var t := Style.label(tr("LBL_PICK_AUGMENT"), 30 if compact else 40, Color.WHITE, 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := Style.label(tr("LBL_AUG_SUB") % Game.stage, 16 if compact else 20, Color.WHITE, 6)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in Game.augment_choices:
		var a: Dictionary = Defs.augment_def(id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 282) if compact else Vector2(280, 330)
		for k in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		var bg := AugTier.make(a.tier) # 등급별 카드 바탕 (실버·골드·프리즘)
		b.add_child(bg)
		b.mouse_entered.connect(bg.set_hot.bind(true))
		b.mouse_exited.connect(bg.set_hot.bind(false))
		b.pressed.connect(Game.choose_augment.bind(id))
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_right = -18
		cv.offset_top = 16
		cv.offset_bottom = -16
		cv.add_theme_constant_override("separation", 6 if compact else 10)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER # 설명이 짧아도 아래가 텅 비지 않게
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tc := AugTier.chip(a.tier, 15)
		tc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(tc)
		var art := AugIcon.make(id, 70 if compact else 124)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(art)
		var nm := Style.label(tr("AUG_" + id), 22 if compact else 26, Style.INK)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(nm)
		var dtx := tr("AUG_" + id + "_DESC")
		var ds := Style.label(dtx, (13 if dtx.length() > 34 else 15) if compact else 17, Style.INK_SOFT) # 긴 설명(일본어 등)이 카드 밖으로 넘치지 않게
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(ds)
		b.add_child(cv)
		row.add_child(b)
	v.add_child(row)
	if Game.aug_rerolls > 0: # 고를 때마다 무료 다시 뽑기 1번
		var rb := Style.icon_button("reroll", tr("LBL_AUG_REROLL"), Color.WHITE, 16 if compact else 20, Game.reroll_augment)
		rb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(rb)

## 엔드리스 딜 선물 셋 중 하나
func _build_gift_modal() -> void:
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	banner_box.visible = false
	band.stop()
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.1, 0.24, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)
	var t := Style.label(tr("LBL_PICK_GIFT"), 30 if compact else 40, Color.WHITE, 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := Style.label(tr("LBL_GIFT_SUB") % Game.stage, 16 if compact else 20, Color.WHITE, 6)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in Game.gift_choices:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(230, 220) if compact else Vector2(270, 290)
		var sb := Style.box(Color.WHITE, Color("#7a5cff"), 24, 5, 6)
		b.add_theme_stylebox_override("normal", sb)
		var hv := sb.duplicate() as StyleBoxFlat
		hv.bg_color = Color("#f4efff")
		b.add_theme_stylebox_override("hover", hv)
		b.add_theme_stylebox_override("pressed", hv)
		b.pressed.connect(Game.choose_gift.bind(id))
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_right = -18
		cv.offset_top = 16
		cv.offset_bottom = -16
		cv.add_theme_constant_override("separation", 10)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := GameIcon.rect(Game.GIFTS[id].icon, 56 if compact else 84) # 그린 아이콘 (글자보다 조금 크게)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(icon)
		var nm := Style.label(tr("GIFT_" + id), 22 if compact else 26, Style.INK)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(nm)
		var desc := tr("GIFT_%s_DESC" % id)
		if id == "rerolls":
			desc = desc % Game.ENDLESS_FREE_REROLLS
		elif id == "cap":
			desc = desc % (Game.max_level(Game.me()) + 1)
		var ds := Style.label(desc, 15 if compact else 17, Style.INK_SOFT)
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(ds)
		b.add_child(cv)
		row.add_child(b)
	v.add_child(row)

# ───────────────────────── 배너 ─────────────────────────
func show_banner(b: Dictionary) -> void:
	if b.kind in ["gate", "win", "lose", "draw"]:
		banner_box.visible = false
		var col := Color.html(b.color) if b.color != "" else Style.GOLD
		band.play(b.title, b.sub, col, {"win": "shine", "lose": "crack"}.get(b.kind, ""), float(b.secs))
		return
	band.stop()
	clear(banner_box)
	var col := Color.html(b.color) if b.color != "" else Style.PINK
	banner_box.add_theme_stylebox_override("panel", Style.box(col, Style.INK, 26, 4, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var t := Style.label(b.title, 46 if b.kind != "round" else 38, Color.WHITE, 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if b.sub != "":
		var s := Style.label(b.sub, 20, Color.WHITE, 6)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size.x = 420
		v.add_child(s)
	banner_box.add_child(v)
	banner_box.reset_size()
	banner_box.position = Vector2((size.x - banner_box.size.x) / 2, size.y * 0.3 - banner_box.size.y / 2)
	_banner_t = 0.0
	_banner_life = float(b.secs)
	banner_box.visible = true
	banner_box.modulate.a = 1.0

func hide_banner() -> void:
	banner_box.visible = false
	band.stop()

# ───────────────────────── 드래그 판매 ─────────────────────────
func is_over_shop(sp: Vector2) -> bool:
	return shop.get_global_rect().has_point(sp)

func _update_sell_hint() -> void:
	var u: Dictionary = world.dragging_unit() if world else {}
	if u.is_empty() or Game.is_puzzle():
		sell_hint.visible = false
		shop.modulate = Color.WHITE
		return
	sell_hint.visible = true
	sell_hint.text = tr("LBL_SELL_HINT") % Game.sell_value(u)
	shop.modulate = Color(1, 0.85, 0.88) if world.over_shop else Color(1, 1, 1)

# ───────────────────────── 단축키 ─────────────────────────
## 시너지 고정 중 패널 밖을 누르면 고정을 푼다
func _input(e: InputEvent) -> void:
	if _tr_pin == "" or not (e is InputEventMouseButton) or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT:
		return
	var mp := get_global_mouse_position()
	var inside := (traits_panel != null and traits_panel.visible and traits_panel.get_global_rect().has_point(mp)) \
		or (hand_panel != null and hand_panel.visible and hand_panel.get_global_rect().has_point(mp))
	if not inside:
		_set_trait_pin("")

func _unhandled_key_input(e: InputEvent) -> void:
	if Game.screen != "game" or Game.talking or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match (e as InputEventKey).keycode:
		KEY_D: Game.reroll()
		KEY_F: Game.buy_xp()
		KEY_E:
			if Game.selected != "": Game.sell(Game.selected)
		KEY_SPACE: Game.start_combat()


## 온라인 이모트: 보낸 사람 줄 왼쪽에 이모지가 톡 튀어나왔다가 사라짐
func show_emote(pidx: int, e: String) -> void:
	if not GameIcon.has(e): # 모르는 이모트(예전 버전이 보낸 것)는 그리지 않음
		return
	var cell: Control = _rows.get(pidx)
	var l := GameIcon.rect(e, 34 if compact else 42)
	add_child(l)
	l.size = l.custom_minimum_size
	var at := Vector2(size.x - 120, 80)
	if cell != null and is_instance_valid(cell):
		at = cell.global_position - global_position + Vector2(-l.size.x - 6, (cell.size.y - l.size.y) / 2)
		if _lb_clip != null and is_instance_valid(_lb_clip): # 순위표 창 밖으로 넘어간 줄이면 창 끝에 붙여서
			var top := _lb_clip.global_position.y - global_position.y
			at.y = clampf(at.y, top - l.size.y / 2, top + _lb_clip.size.y - l.size.y / 2)
	l.position = at
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	Audio.sfx("ui_click", 1.4)

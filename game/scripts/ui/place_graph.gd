# 등수(또는 체력) 변화 꺾은선 그래프. Game.history = [{label, place[8], hp[8]}] 를 그대로 그린다.
# focus 인 플레이어(기본 나)는 굵게·점 표시, 나머지는 옅게. mini = 결과 화면용 작은 그래프(내 선만 진하게, 축 글자 줄임).
class_name PlaceGraph
extends Control

var history: Array = []
var players: Array = []
var mode := "place"      # place | hp
var focus := 0
var mini := false
var show_others := true

func _init(h: Array = [], ps: Array = [], is_mini := false) -> void:
	history = h
	players = ps
	mini = is_mini
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _val(e: Dictionary, i: int) -> float:
	if mode == "place":
		return (float(e.place[i]) - 1.0) / 7.0
	return 1.0 - clampf(float(e.hp[i]) / float(Game.start_hp()), 0.0, 1.0)

func _draw() -> void:
	var f := Style.font()
	var fs := 11 if mini else 14
	var ml := 26.0 if mini else 40.0
	var mb := 16.0 if mini else 24.0
	var mt := 8.0
	var mr := 10.0 if mini else 30.0
	var plot := Rect2(ml, mt, size.x - ml - mr, size.y - mt - mb)
	# 가로 눈금
	var ticks := [1, 4, 8] if mini else [1, 2, 3, 4, 5, 6, 7, 8]
	if mode == "hp":
		var hm := Game.start_hp()
		ticks = [hm, hm / 2, 0] if mini else [hm, hm * 3 / 4, hm / 2, hm / 4, 0]
	for t in ticks:
		var k: float = (float(t) - 1.0) / 7.0 if mode == "place" else 1.0 - float(t) / float(Game.start_hp())
		var y := plot.position.y + plot.size.y * k
		var col := Color(Style.INK, 0.10)
		if mode == "place" and t == 4:
			col = Color(Style.GOLD, 0.55) # 4등 안 경계
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), col, 1.0 if t != 4 else 2.0)
		var lbl := (tr("LBL_PLACE") % t) if mode == "place" else str(t)
		draw_string(f, Vector2(2, y + fs * 0.35), lbl, HORIZONTAL_ALIGNMENT_LEFT, ml - 4, fs, Style.INK_SOFT)
	var n := history.size()
	if n == 0:
		return
	var dx := plot.size.x / maxf(1.0, n - 1.0)
	# 아래 라운드 글자: 너무 빽빽하면 건너뜀
	var step := maxi(1, ceili(float(n) / (5.0 if mini else 12.0)))
	for j in n:
		if j % step != 0 and j != n - 1:
			continue
		var x := plot.position.x + dx * j if n > 1 else plot.position.x + plot.size.x / 2
		draw_string(f, Vector2(x - 16, size.y - 3), history[j].label, HORIZONTAL_ALIGNMENT_CENTER, 32, fs - 1, Style.INK_SOFT)
	# 선: 다른 사람 먼저(옅게), 마지막에 강조 대상
	var order: Array = []
	for i in players.size():
		if i != focus:
			order.append(i)
	order.append(focus)
	for i in order:
		if i != focus and not show_others:
			continue
		var on: bool = i == focus
		var col: Color = Color.html(players[i].color)
		if not on:
			col = Color(col, 0.35 if mini else 0.5)
		var pts := PackedVector2Array()
		for j in n:
			var e: Dictionary = history[j]
			var x := plot.position.x + dx * j if n > 1 else plot.position.x + plot.size.x / 2
			pts.append(Vector2(x, plot.position.y + plot.size.y * _val(e, i)))
			if int(e.hp[i]) <= 0:
				break # 탈락 이후는 그리지 않음
		if pts.size() >= 2:
			if on:
				draw_polyline(pts, Color(Style.INK, 0.9), 7.0 if not mini else 5.0, true)
			draw_polyline(pts, col, (4.0 if not mini else 3.0) if on else 2.0, true)
		if on or not mini:
			for p in pts:
				draw_circle(p, (5.0 if not mini else 3.5) if on else 3.0, col)
		# 끝에 얼굴
		if pts.size() > 0 and (on or not mini):
			var last := pts[pts.size() - 1]
			var ic: String = players[i].icon
			var isz := (22 if on else 16) if not mini else 16
			draw_circle(last, isz * 0.62, Color.WHITE)
			draw_arc(last, isz * 0.62, 0, TAU, 24, col if on else Color(col, 0.9), 2.0, true)
			draw_string(f, last + Vector2(-isz * 0.5, isz * 0.36), ic, HORIZONTAL_ALIGNMENT_CENTER, isz, int(isz * 0.8), Color.WHITE)

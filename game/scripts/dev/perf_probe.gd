# 개발용: 순간 부하 측정 (포커 판정 · 깊은 엔드리스 전투 사건 수 · 트리플 크라운 남은 봇 처리)
#   godot --headless --path game res://scenes/perf_probe.tscn
extends Node

func _ready() -> void:
	# 1) 포커 판정: 카드 n장 + 조커 w장, 캐시 없이
	var suits := ["S", "H", "D", "C"]
	for n in [9, 12, 13, 15, 18]:
		for w in [0, 1, 2, 3]:
			var cards: Array = []
			for i in n:
				if i < w:
					cards.append({"uid": "w%d" % i, "rank": 0, "suit": "W"})
				else:
					cards.append({"uid": "c%d" % i, "rank": 2 + (i * 5) % 13, "suit": suits[i % 4]})
			Poker._cache.clear()
			var m0 := OS.get_static_memory_peak_usage()
			var t := Time.get_ticks_usec()
			var r := Poker.evaluate(cards)
			print("[poker] n=%d jokers=%d  %.0f ms  peak+%.1fMB  -> %s" % [n, w, (Time.get_ticks_usec() - t) / 1000.0, (OS.get_static_memory_peak_usage() - m0) / 1048576.0, r.type])
	# 2) 깊은 엔드리스 전투: 사건 수·메모리 (화면 있는 전투처럼 기록 켬)
	Game.new_game(777, "endless")
	for st in [10, 20, 30]:
		var foe: Array = Game.endless_board(st, 2)
		var mine: Array = Game.endless_board(st + 1, 3)
		var a := {"placed": mine, "augments": []}
		var b := {"placed": foe, "augments": [], "power": Game.endless_power(st)}
		var m0 := OS.get_static_memory_usage()
		var t := Time.get_ticks_usec()
		var c := Combat.create(a, b, 4242 + st).run_to_end()
		var used := OS.get_static_memory_usage() - m0
		var dot := c.events.filter(func(e): return e.type == "dmg" and e.get("dot", false)).size()
		print("[combat] stage %d: %d units vs %d, time=%.1fs events=%d (dot %d) mem+%.1fMB  sim %.0f ms" % [st, mine.size(), foe.size(), c.time, c.events.size(), dot, used / 1048576.0, (Time.get_ticks_usec() - t) / 1000.0])
		var t2 := Time.get_ticks_usec()
		var q := Combat.create(a, b, 4242 + st).quiet().run_to_end()
		print("         quiet: events=%d winner same=%s  sim %.0f ms" % [q.events.size(), q.winner == c.winner, (Time.get_ticks_usec() - t2) / 1000.0])
	# 3) 트리플 크라운: 사람이 떨어진 뒤 남은 봇들 끝까지
	for k in 3:
		Game.mode = "arena"
		Game.new_game(900 + k, "crown")
		var t3 := Time.get_ticks_usec()
		Game._sim_bots_to_end()
		print("[crown] bots to end: %.0f ms (stage %d-%d)" % [(Time.get_ticks_usec() - t3) / 1000.0, Game.stage, Game.round])
	get_tree().quit()

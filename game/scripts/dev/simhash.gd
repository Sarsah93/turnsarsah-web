extends RefCounted
## 결정성 검사: 같은 시드로 서버 판 하나를 돌려 나온 전투들을 다시 재생하고
## 결과(승자·시간·남은 체력·이벤트 수)를 해시로 뭉칩니다.
## 리눅스(서버)와 웹(wasm)에서 같은 값이 나와야 온라인 재생이 어긋나지 않습니다.
##   godot --headless --path game res://scenes/main.tscn -- --simhash=1
##   웹: index.html?simhash=1  → 콘솔에 "SIMHASH ..." 출력

static func run() -> String:
	var out := []
	for sd in [4242, 777, 31337]:
		out.append(run_one(sd))
	return "  ".join(out)

static func run_one(match_seed: int, max_fights := 120) -> String:
	var SG = load("res://scripts/net/server_game.gd")
	var sg = SG.new()
	sg.setup([{"name": "A"}, {"name": "B"}], match_seed)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var fights := 0
	var guard := 0
	while not sg.over and guard < 20000 and fights < max_fights:
		guard += 1
		match sg.phase:
			"planning":
				for q in sg.humans():
					for i in q.shop.size():
						if q.shop[i] != null and q.gold >= Defs.unit(q.shop[i]).cost:
							sg.act(q.idx, "buy", [i])
					sg.set_ready(q.idx)
			"combat":
				for q in sg.humans():
					var m: Dictionary = sg.fight_msg(q.idx)
					if not m.is_empty():
						var c: Combat = Combat.create(m.a, m.b, m.seed).run_to_end()
						var line := "%d|%d|%.4f|%d|%d" % [fights, c.winner, c.time, c.events.size(), int(c.winner == m.winner)]
						for f in c.fighters:
							line += "|%s:%.3f" % [f.def, f.hp]
						ctx.update(line.to_utf8_buffer())
						fights += 1
					sg.set_done(q.idx)
				sg.tick(1.5)
			"augment":
				for q in sg.humans():
					sg.act(q.idx, "augment", [sg.aug_choices[q.idx][0]])
			"draft":
				for q in sg.humans():
					for i in sg.draft.size():
						if sg.draft[i].taken_by == null:
							sg.act(q.idx, "draft", [i])
							break
				sg.tick(1.0)
		sg.tick(0.5)
	var h := ctx.finish().hex_encode().substr(0, 16)
	sg.free()
	return "fights=%d hash=%s" % [fights, h]

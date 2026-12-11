# 개발용: --autoplay=1 → 봇처럼 알아서 판을 진행(실제 시간 흐름 그대로). 멈춤·오류 재현용.
# 1초마다 [auto] 단계·남은 시간·전투 시간을 출력한다.
# --autoplay=story → 원정을 처음부터: 대화는 화면을 누르듯 넘기고, 스테이지를 깨면 다음 스테이지로.
extends Node

var _t := 0.0
var _last_ct := -1.0
var _same := 0
var _round_key := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.speed = 4.0
	var ts := OS.get_environment("AUTO_TS")
	if ts != "":
		Engine.time_scale = float(ts)

func _process(dt: float) -> void:
	_t += dt
	if _t < 1.0:
		return
	_t = 0.0
	var story_mode := "--autoplay=story" in OS.get_cmdline_user_args()
	if story_mode:
		var talk: Node = get_parent().get("talk")
		if talk and talk.visible:
			print("[auto] talk ", talk._i + 1, "/", talk._lines.size())
			talk._advance()
			talk._advance()
			return
		if Game.screen == "title" or Game.screen == "story":
			print("[auto] story start ", Story.frontier())
			Game.start_story(Story.frontier())
			Game.speed = 4.0
			return
		if Game.screen == "story_result":
			var r: Dictionary = Game.story.result
			print("[auto] story result ", Game.story.id, " cleared=", r.cleared, " stars=", r.stars, " new=", r.new_units)
			if r.cleared and Story.next_stage(Game.story.id) != "":
				Game.story_next()
			else:
				Game.story_retry()
			Game.speed = 4.0
			return
	elif Game.screen == "title" or Game.screen == "result" or Game.screen == "map":
		print("[auto] new game (", Game.screen, ")")
		var v := OS.get_environment("AUTO_VARIANT")
		Game.new_game(-1, v if v != "" else "classic")
		Game.speed = 4.0
		return
	elif Game.screen == "crown":
		print("[auto] crown set ", Game.set_no, " winner ", Game.set_winner)
		Game.next_set()
		Game.speed = 4.0
		return
	var rk := "%d-%d" % [Game.stage, Game.round]
	if rk != _round_key:
		_round_key = rk
		print("[mem] %s static=%.1fMB objs=%d nodes=%d orphans=%d res=%d vram=%.1fMB" % [rk, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	var ct: float = Game.combat.time if Game.combat != null else -1.0
	print("[auto] %d-%d %s timer=%.1f combat_t=%.2f paused=%s hitstop=%.2f ts=%.2f fps=%d" % [Game.stage, Game.round, Game.phase, Game.timer, ct, Game.paused, Game.hitstop, Engine.time_scale, Engine.get_frames_per_second()])
	if Game.combat != null and ct == _last_ct and not Game.combat.over:
		_same += 1
		if _same >= 3:
			print("[auto] STUCK combat at t=", ct)
	else:
		_same = 0
	_last_ct = ct
	match Game.phase:
		"draft":
			if Game.draft_wait < 0.0:
				for i in Game.draft.size():
					if Game.draft[i].taken_by == null:
						Game.pick_draft(i)
						break
		"augment":
			Game.choose_augment(Game.augment_choices[0])
		"gift":
			Game.choose_gift(Game.gift_choices[0])
		"planning":
			var p: Dictionary = Game.me()
			if Game.is_story():
				print("[auto] story %s round %d lives %d board %d" % [Game.story.id, Game.story.round + 1, Game.story.lives, p.board.size()])
			for i in p.shop.size():
				if p.shop[i] != null and p.gold >= 3:
					Game.buy(i)
			if p.gold >= 8:
				Game.buy_xp()
			Game.start_combat()

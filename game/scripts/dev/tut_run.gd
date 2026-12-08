# 개발용: 튜토리얼을 자동으로 따라가며 단계마다 스크린샷 (TUT_SHOTS=폴더)
extends Node

var main: Node
var n := 0

func _ready() -> void:
	main = get_parent()
	await _wait(1.0)
	Game.new_game(7)
	await _wait(1.5); await _shot("welcome")
	main.tutorial._on_next(); await _wait(0.4); await _shot("draft")
	Game.select_draft(0); await _wait(0.5); await _shot("draft_sel")
	Game.pick_draft(0); await _wait(3.5); await _shot("shop")
	var me := Game.me()
	for i in me.shop.size():
		if me.shop[i] != null and Defs.unit(me.shop[i]).cost <= me.gold:
			Game.buy(i); break
	await _wait(0.5); await _shot("place")
	for i in me.bench.size():
		if me.bench[i] != null and me.board.size() < me.level:
			Game.move(me.bench[i].uid, {"kind": "board", "hex": Vector2i(2 + me.board.size(), 0)})
	await _wait(0.6); await _shot("hand")
	main.tutorial._on_next(); await _wait(0.4); await _shot("traits")
	main.tutorial._on_next(); await _wait(0.4); await _shot("fight")
	Game.start_combat(); await _wait(1.5); await _shot("combat")
	Game.speed = 8.0
	while Game.phase == "combat":
		await _wait(0.5)
	await _wait(2.0); await _shot("gold")
	main.tutorial._on_next(); await _wait(0.4); await _shot("level")
	main.tutorial._on_next(); await _wait(0.4); await _shot("stars")
	main.tutorial._on_next(); await _wait(0.4); await _shot("players")
	main.tutorial._on_next(); await _wait(0.4); await _shot("done")
	main.tutorial._on_next(); await _wait(0.4); await _shot("after")
	print("TUT_RUN OK active=", main.tutorial.active, " timer=", Game.timer)
	get_tree().quit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%02d_%s.png" % [OS.get_environment("TUT_SHOTS"), n, name])

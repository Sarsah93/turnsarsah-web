# 개발용: 서버 부하 시험. 서버를 띄운 뒤(server.tscn -- --stats):
#   godot --headless --path game res://scenes/load_test.tscn -- --bots=200 --ramp=40 --secs=300 --url=ws://127.0.0.1:8910
# 봇 N 개가 각자 따로 접속(봇마다 SceneMultiplayer)해서 빠른 대전을 끝없이 돈다. 5초마다 집계를 찍는다.
extends Node

const Bot := preload("res://scripts/dev/load_bot.gd")
var stats := {"connected": 0, "welcomed": 0, "fail": 0, "dropped": 0, "started": 0, "finished": 0, "states": 0, "mes": 0,
	"combats": 0, "lobby_msgs": 0, "errors": {}, "bytes_sampled": 0, "msgs_sampled": 0, "max_msg": 0}
var _n := 0
var _spawned := 0
var _ramp := 40.0
var _secs := 300.0
var _url := "ws://127.0.0.1:8910"
var _variant := "classic"
var _t := 0.0
var _rep := 0.0
var _acc := 0.0

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d

func _ready() -> void:
	_n = int(_arg("bots", "100"))
	_ramp = float(_arg("ramp", "40"))
	_secs = float(_arg("secs", "300"))
	_url = _arg("url", _url)
	_variant = _arg("variant", "classic")
	print("[load] bots=%d ramp=%.0f/s secs=%.0f url=%s variant=%s" % [_n, _ramp, _secs, _url, _variant])

func _process(dt: float) -> void:
	_t += dt
	_acc += dt * _ramp
	while _acc >= 1.0 and _spawned < _n:
		_acc -= 1.0
		var holder := Node.new()
		holder.name = "B%d" % _spawned
		add_child(holder)
		var b: Node = Bot.new()
		b.name = "Net"
		b.url = _url
		b.variant = _variant
		b.stats = stats
		b.idx = _spawned
		holder.add_child(b)
		b.begin()
		_spawned += 1
	_rep += dt
	if _rep >= 5.0:
		_rep = 0.0
		var avg: float = stats.bytes_sampled / maxi(1, stats.msgs_sampled)
		print("[load] t=%.0f spawned=%d conn=%d welcomed=%d fail=%d dropped=%d started=%d finished=%d states=%d combats=%d avg_msg=%.1fKB max_msg=%.1fKB err=%s fps=%d" % [
			_t, _spawned, stats.connected, stats.welcomed, stats.fail, stats.dropped, stats.started, stats.finished, stats.states, stats.combats,
			avg / 1024.0, stats.max_msg / 1024.0, stats.errors, Engine.get_frames_per_second()])
	if _t >= _secs:
		print("[load] done")
		get_tree().quit()

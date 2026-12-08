# 스크린샷 도우미: SNAP_OUT 환경변수 경로로 저장 후 종료
extends Node

func _ready() -> void:
	var wait := float(OS.get_environment("SNAP_WAIT")) if OS.get_environment("SNAP_WAIT") != "" else 0.6
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("SNAP_OUT"))
	print("saved ", OS.get_environment("SNAP_OUT"))
	get_tree().quit()

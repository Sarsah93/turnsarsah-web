# 오프스크린 렌더 텍스처 캐시: 유닛 썸네일(상점·목록) / 카드 그림(보드 위 카드)
# 요청 즉시 빈 ImageTexture 를 돌려주고, 렌더가 끝나면 같은 텍스처를 채운다(사용처 자동 갱신).
class_name TexCache
extends Node

static var inst: TexCache
var _thumbs := {}
var _cards := {}
var _queue: Array = []
var _busy := false

func _enter_tree() -> void:
	inst = self

static func _blank() -> ImageTexture:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)

static func thumb(def_id: String, skin := "") -> ImageTexture:
	if not Defs.unit_map.has(def_id) and def_id != Cosmetics.PET:
		return _blank() # 잘못된 id 하나 때문에 그리기 줄 전체가 멈추지 않게
	var key := def_id if skin == "" else def_id + "@" + skin
	if inst._thumbs.has(key):
		return inst._thumbs[key]
	var t := _blank()
	inst._thumbs[key] = t
	inst._queue.append({"kind": "thumb", "id": def_id, "skin": skin, "tex": t})
	inst._pump()
	return t

static func card(rank: int, suit: String) -> ImageTexture:
	if inst == null: # 개발용 장면처럼 TexCache 없이 유닛만 띄울 때
		return null
	var key := "%d%s" % [rank, suit]
	if inst._cards.has(key):
		return inst._cards[key]
	var t := _blank()
	inst._cards[key] = t
	inst._queue.append({"kind": "card", "rank": rank, "suit": suit, "tex": t})
	inst._pump()
	return t

## 색 팔레트가 바뀌면(색약 모드) 이미 만든 카드 그림을 같은 텍스처에 다시 그린다 → 쓰던 곳이 저절로 바뀜
static func refresh_cards() -> void:
	if inst == null:
		return
	for key in inst._cards:
		var k: String = key
		var suit := k.right(1)
		inst._queue.append({"kind": "card", "rank": int(k.left(k.length() - 1)), "suit": suit, "tex": inst._cards[key]})
	inst._pump()

func _pump() -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	_run()

func _run() -> void:
	# 대기 중인 작업을 한 번에 최대 16개씩 병렬 렌더 (프레임 2번 기다림)
	while not _queue.is_empty():
		var batch: Array = _queue.slice(0, 16)
		_queue = _queue.slice(16)
		var vps: Array = []
		for job in batch:
			vps.append(_make_thumb_vp(job.id, job.get("skin", "")) if job.kind == "thumb" else _make_card_vp(job.rank, job.suit))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		for i in batch.size():
			var vp: SubViewport = vps[i]
			var img := vp.get_texture().get_image()
			if img:
				(batch[i].tex as ImageTexture).set_image(img)
			vp.queue_free()
	_busy = false

func _make_thumb_vp(def_id: String, skin := "") -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(192, 192)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.42
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 0.8
	vp.add_child(sun)
	var model := Chibi.build_unit(def_id, skin)
	model.rotation.y = 0.35
	vp.add_child(model)
	var h: float = model.get_meta("height")
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, h * 0.62, h * 2.6 + 0.6)
	vp.add_child(cam)
	cam.look_at(Vector3(0, h * 0.5, 0))
	return vp

func _make_card_vp(rank: int, suit: String) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(72, 96)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var bg := Panel.new()
	var sb := Style.box(Color.WHITE, Style.INK, 12, 4, 0)
	bg.add_theme_stylebox_override("panel", sb)
	bg.size = Vector2(72, 96)
	vp.add_child(bg)
	var col := Color.html(Defs.SUIT_COLOR[suit])
	var r := Style.label(Defs.rank_label(rank), 30, col)
	r.add_theme_font_override("font", Style.font())
	r.position = Vector2(8, 2)
	bg.add_child(r)
	var g := Style.label(Defs.SUIT_GLYPH[suit], 36, col)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.size = Vector2(72, 50)
	g.position = Vector2(4, 40)
	bg.add_child(g)
	return vp

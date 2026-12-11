# 끌어서 넘기기: 게임 안의 모든 세로 스크롤 칸(ScrollContainer)을 손가락·마우스로 끌어 넘긴다.
# 버튼·카드 위에서 시작해도 된다. 조금(DEAD) 넘게 움직여야 '끌기'로 보고, 그 뒤로는 버튼이 눌리지 않는다.
# 놓으면 관성으로 조금 더 미끄러진다. 순위표·시너지 창처럼 스크롤 칸이 아닌 곳은 건드리지 않는다.
extends Node

signal drag_started

const DEAD := 10.0          # 이만큼 움직이기 전에는 탭으로 본다
const FRICTION := 6.0       # 관성이 줄어드는 빠르기(초당)

var _press := false
var _start := Vector2.ZERO
var _sc: ScrollContainer
var _dragging := false
var _was_drag := false      # 방금 끝난 누름이 끌기였나 (뗄 때 눌림 처리를 막는 데 쓴다)
var _vel := 0.0
var _fling: ScrollContainer
var _fake := false

func was_drag() -> bool:
	return _was_drag

func _input(e: InputEvent) -> void:
	if _fake:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = true
			_dragging = false
			_was_drag = false
			_start = e.global_position
			_sc = _find(e.global_position)
			_vel = 0.0
			_fling = null
		else:
			_press = false
			if _dragging:
				_was_drag = true
				_dragging = false
				if is_instance_valid(_sc) and absf(_vel) > 60.0:
					_fling = _sc
			_sc = null
		return
	if e is InputEventMouseMotion and _press and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if not is_instance_valid(_sc):
			return
		if not _dragging:
			var d: Vector2 = e.global_position - _start
			if absf(d.y) < DEAD or absf(d.y) < absf(d.x):
				return
			_dragging = true
			_cancel_press()
			drag_started.emit()
		var dy: float = e.relative.y
		_sc.scroll_vertical = int(roundf(_sc.scroll_vertical - dy))
		var dt := maxf(get_process_delta_time(), 1.0 / 120.0)
		_vel = lerpf(_vel, -dy / dt, 0.5)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _fling == null:
		return
	if not is_instance_valid(_fling) or not _fling.is_visible_in_tree() or absf(_vel) < 20.0:
		_fling = null
		return
	_fling.scroll_vertical = int(roundf(_fling.scroll_vertical + _vel * delta))
	_vel *= exp(-FRICTION * delta)

## 끌기가 시작되면 손가락 밑 버튼의 눌림을 풀어 둔다: 화면 밖 위치로 움직임 하나를 흘려보내면
## 버튼은 '손가락이 밖으로 나갔다'고 보고, 뗄 때 누름으로 치지 않는다
func _cancel_press() -> void:
	var m := InputEventMouseMotion.new()
	m.position = Vector2(-99999, -99999)
	m.global_position = m.position
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	_fake = true
	get_viewport().push_input(m)
	_fake = false

## 그 자리에 있는 세로로 넘길 수 있는 스크롤 칸 중 가장 위에 그려진 것
func _find(p: Vector2) -> ScrollContainer:
	var best: ScrollContainer = null
	var best_key := -1
	var order := [0]
	var found: Array = []
	_walk(get_tree().root, p, found, order)
	for f in found:
		var sc: ScrollContainer = f[0]
		var key: int = f[1]
		if key > best_key:
			best_key = key
			best = sc
	return best

func _walk(n: Node, p: Vector2, found: Array, order: Array) -> void:
	order[0] += 1
	if n is Node3D or (n is Viewport and n != get_tree().root):
		return # 3D 장면·화면 밖 렌더(썸네일) 쪽은 볼 필요 없다
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is ScrollContainer:
		var sc := n as ScrollContainer
		if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and sc.get_global_rect().has_point(p):
			var bar := sc.get_v_scroll_bar()
			if bar and bar.max_value - bar.page > 1.0:
				var layer := 0
				var cl := sc.get_canvas_layer_node()
				if cl:
					layer = cl.layer
				found.append([sc, layer * 1000000 + order[0]])
	for c in n.get_children():
		_walk(c, p, found, order)

# 시드 고정 난수 (mulberry32). 전투 재현·리플레이·서버 검증용.
class_name Rng
extends RefCounted

const MASK := 0xffffffff
var _a: int

func _init(seed: int = 1) -> void:
	_a = seed & MASK

static func _imul(x: int, y: int) -> int:
	# 32비트 곱셈 하위 32비트 (64비트 오버플로 회피)
	x &= MASK
	y &= MASK
	var lo := (x & 0xffff) * y
	var hi := ((x >> 16) * y) & 0xffff
	return (lo + (hi << 16)) & MASK

func next() -> float:
	_a = (_a + 0x6d2b79f5) & MASK
	var t := _a
	t = _imul(t ^ (t >> 15), t | 1)
	t ^= (t + _imul(t ^ (t >> 7), t | 61)) & MASK
	t &= MASK
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0

func randi_below(n: int) -> int:
	return int(floor(next() * n))

func pick(arr: Array) -> Variant:
	return arr[randi_below(arr.size())]

func shuffle(arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := randi_below(i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a

static var _uid_counter := 0
static func new_uid(prefix: String = "u") -> String:
	_uid_counter += 1
	return "%s%d" % [prefix, _uid_counter]

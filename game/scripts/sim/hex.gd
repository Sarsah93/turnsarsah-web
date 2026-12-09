# 헥스 그리드 (odd-r 오프셋). 전투 그리드는 7열 × 8행.
# 플레이어 진영: 배치 좌표 r(0=최전열) → 전투 행 R = 4 + r
# 상대 진영: 배치 좌표를 180° 회전 → C = 6 - c, R = 3 - r
class_name Hex
extends RefCounted

const COLS := 7
const ROWS := 8
const SIZE := 0.62
const W := 1.0738715 # sqrt(3) * SIZE
const H := 0.93      # 1.5 * SIZE

static func to_cube(c: Vector2i) -> Vector3i:
	var x := c.x - (c.y - (c.y & 1)) / 2
	var z := c.y
	return Vector3i(x, -x - z, z)

static func dist(a: Vector2i, b: Vector2i) -> int:
	var A := to_cube(a)
	var B := to_cube(b)
	return maxi(absi(A.x - B.x), maxi(absi(A.y - B.y), absi(A.z - B.z)))

const _ODD := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(1, 1)]
const _EVEN := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(0, 1)]

static func neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in (_ODD if (c.y & 1) == 1 else _EVEN):
		var n: Vector2i = c + d
		if n.x >= 0 and n.x < COLS and n.y >= 0 and n.y < ROWS:
			out.append(n)
	return out

## 온라인 전투에서 내가 1팀(위쪽)일 때 true → 판 전체를 180° 돌려 내 편이 카메라 쪽에 오게 한다.
## 7×8 오프셋 격자는 원점 대칭이라 (x, z) → (-x, -z) 가 칸 → 칸으로 딱 맞는다. 화면 표시용(시뮬 결과와 무관).
static var flip := false

## 전투 그리드 좌표 → 월드 (x, z). 플레이어 진영이 +z(카메라 쪽)
static func cell_to_world(c: Vector2i) -> Vector2:
	var p := _raw_world(c)
	return -p if flip else p

static func _raw_world(c: Vector2i) -> Vector2:
	var x := (c.x + 0.5 * (c.y & 1) - (COLS - 0.5) / 2.0) * W
	var z := (c.y - (ROWS - 1) / 2.0) * H
	return Vector2(x, z)

static func player_cell(c: int, r: int) -> Vector2i:
	return Vector2i(c, 4 + r)

static func enemy_cell(c: int, r: int) -> Vector2i:
	return Vector2i(COLS - 1 - c, 3 - r)

static func bench_to_world(i: int) -> Vector2:
	var z_front := _raw_world(Vector2i(0, ROWS - 1)).y
	return Vector2((i - 4) * 0.98, z_front + 1.55)

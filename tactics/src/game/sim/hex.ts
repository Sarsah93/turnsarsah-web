// 헥스 그리드 (odd-r 오프셋). 전투 그리드는 7열 × 8행.
// 플레이어 진영: 배치 좌표 r(0=최전열) → 전투 행 R = 4 + r
// 상대 진영: 배치 좌표를 180° 회전 → C = 6 - c, R = 3 - r

export const COLS = 7;
export const ROWS = 8;
export const HEX_SIZE = 0.62;
export const HEX_W = Math.sqrt(3) * HEX_SIZE;
export const HEX_H = 1.5 * HEX_SIZE;

export interface Cell {
  C: number;
  R: number;
}

export function toCube(C: number, R: number) {
  const x = C - (R - (R & 1)) / 2;
  const z = R;
  return { x, y: -x - z, z };
}

export function hexDist(a: Cell, b: Cell) {
  const A = toCube(a.C, a.R);
  const B = toCube(b.C, b.R);
  return Math.max(Math.abs(A.x - B.x), Math.abs(A.y - B.y), Math.abs(A.z - B.z));
}

export function neighbors(c: Cell): Cell[] {
  const odd = c.R & 1;
  const d = odd
    ? [[1, 0], [-1, 0], [0, -1], [1, -1], [0, 1], [1, 1]]
    : [[1, 0], [-1, 0], [-1, -1], [0, -1], [-1, 1], [0, 1]];
  return d
    .map(([dc, dr]) => ({ C: c.C + dc, R: c.R + dr }))
    .filter((n) => n.C >= 0 && n.C < COLS && n.R >= 0 && n.R < ROWS);
}

/** 전투 그리드 좌표 → 월드 좌표 (x, z). 플레이어 진영이 +z(카메라 쪽) */
export function cellToWorld(C: number, R: number): [number, number] {
  const x = (C + 0.5 * (R & 1) - (COLS - 0.5) / 2) * HEX_W;
  const z = (R - (ROWS - 1) / 2) * HEX_H;
  return [x, z];
}

export const playerCell = (c: number, r: number): Cell => ({ C: c, R: 4 + r });
export const enemyCell = (c: number, r: number): Cell => ({ C: COLS - 1 - c, R: 3 - r });

/** 벤치 슬롯 월드 좌표 */
export function benchToWorld(i: number): [number, number] {
  const [, zFront] = cellToWorld(0, ROWS - 1);
  return [(i - 4) * 0.98, zFront + 1.55];
}

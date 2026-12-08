// 헥스 보드 + 벤치 + 드래그 처리
import { useMemo } from 'react';
import type { ThreeEvent } from '@react-three/fiber';
import { BENCH_SIZE } from '../game/data/meta';
import { HEX_SIZE, ROWS, COLS, benchToWorld, cellToWorld, playerCell } from '../game/sim/hex';
import { useGame } from '../game/state/store';
import { toon } from './chibi';
import { useUI, type Slot } from './uiState';

export function slotWorld(s: Slot): [number, number] {
  if (s.kind === 'bench') return benchToWorld(s.i);
  const c = playerCell(s.c, s.r);
  return cellToWorld(c.C, c.R);
}

/** 월드 좌표 → 가장 가까운 플레이어 슬롯 */
export function nearestSlot(x: number, z: number): Slot | null {
  let best: Slot | null = null;
  let bd = 0.75;
  for (let r = 0; r < 4; r++)
    for (let c = 0; c < COLS; c++) {
      const [wx, wz] = slotWorld({ kind: 'board', c, r });
      const d = Math.hypot(wx - x, wz - z);
      if (d < bd) {
        bd = d;
        best = { kind: 'board', c, r };
      }
    }
  for (let i = 0; i < BENCH_SIZE; i++) {
    const [wx, wz] = benchToWorld(i);
    const d = Math.hypot(wx - x, wz - z);
    if (d < bd) {
      bd = d;
      best = { kind: 'bench', i };
    }
  }
  return best;
}

const sameSlot = (a: Slot | null, b: Slot) =>
  !!a && a.kind === b.kind && (a.kind === 'bench' ? a.i === (b as { i: number }).i : a.c === (b as { c: number }).c && a.r === (b as { r: number }).r);

function HexTile({ C, R, highlight, enemy }: { C: number; R: number; highlight: boolean; enemy: boolean }) {
  const [x, z] = cellToWorld(C, R);
  const alt = (C + R) % 2 === 0;
  const top = highlight ? '#ffe28a' : enemy ? (alt ? '#efe6ff' : '#e6dcfb') : alt ? '#fffaf0' : '#fbefdc';
  return (
    <group position={[x, 0, z]}>
      <mesh position={[0, 0.06, 0]} material={toon(enemy ? '#cbbbe8' : '#e2c9a2')} receiveShadow>
        <cylinderGeometry args={[HEX_SIZE * 0.97, HEX_SIZE * 0.99, 0.12, 6]} />
      </mesh>
      <mesh position={[0, 0.125, 0]} material={toon(top)} receiveShadow>
        <cylinderGeometry args={[HEX_SIZE * 0.88, HEX_SIZE * 0.9, 0.03, 6]} />
      </mesh>
    </group>
  );
}

export function Board() {
  const move = useGame((s) => s.move);
  const select = useGame((s) => s.select);
  const dragUid = useUI((s) => s.dragUid);
  const hoverSlot = useUI((s) => s.hoverSlot);
  const setDragPos = useUI((s) => s.setDragPos);
  const setDrag = useUI((s) => s.setDrag);

  const tiles = useMemo(() => {
    const t: { C: number; R: number }[] = [];
    for (let R = 0; R < ROWS; R++) for (let C = 0; C < COLS; C++) t.push({ C, R });
    return t;
  }, []);

  const onMove = (e: ThreeEvent<PointerEvent>) => {
    if (!useUI.getState().dragUid) return;
    const slot = nearestSlot(e.point.x, e.point.z);
    setDragPos([e.point.x, e.point.z], slot);
  };
  const onUp = () => {
    const ui = useUI.getState();
    if (!ui.dragUid) return;
    if (ui.overShop) useGame.getState().sell(ui.dragUid);
    else if (ui.hoverSlot) move(ui.dragUid, ui.hoverSlot);
    else select(ui.dragUid);
    setDrag(null);
  };

  return (
    <group>
      {tiles.map(({ C, R }) => {
        const playerSide = R >= 4;
        const hl = !!dragUid && playerSide && sameSlot(hoverSlot, { kind: 'board', c: C, r: R - 4 });
        return <HexTile key={`${C}-${R}`} C={C} R={R} enemy={!playerSide} highlight={hl} />;
      })}
      {/* 벤치 */}
      <mesh position={[0, 0.04, benchToWorld(0)[1]]} material={toon('#d9b48a')} receiveShadow>
        <boxGeometry args={[9.3, 0.08, 1.05]} />
      </mesh>
      {Array.from({ length: BENCH_SIZE }, (_, i) => {
        const [x, z] = benchToWorld(i);
        const hl = !!dragUid && sameSlot(hoverSlot, { kind: 'bench', i });
        return (
          <mesh key={i} position={[x, 0.1, z]} material={toon(hl ? '#ffe28a' : '#fff1dc')} receiveShadow>
            <cylinderGeometry args={[0.4, 0.42, 0.06, 18]} />
          </mesh>
        );
      })}
      {/* 드래그 판정용 투명 평면 */}
      <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.3, 0]} onPointerMove={onMove} onPointerUp={onUp}>
        <planeGeometry args={[40, 40]} />
        <meshBasicMaterial transparent opacity={0} depthWrite={false} />
      </mesh>
    </group>
  );
}

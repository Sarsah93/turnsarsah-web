// 인게임 3D 씬
import { useMemo, useRef } from 'react';
import { Canvas, useFrame, useThree } from '@react-three/fiber';
import * as THREE from 'three';
import type { Sector } from '../game/types';
import { SECTOR_INFO, ITEM_MAP } from '../game/data/meta';
import { HAND_BONUS } from '../game/data/hands';
import { useGame, computeMyHand } from '../game/state/store';
import { Island } from './Island';
import { Board } from './Board';
import { PlannedUnit, CombatUnit, CombatDriver, EnemyPreview, StaticUnit } from './Units';
import { FxLayer } from './Fx';
import { OverlaySync } from './overlay';
import { buildGuideBot } from './chibi';
import { toon } from './chibi';
import { useUI } from './uiState';

export const sectorForStage = (stage: number): Sector => (stage <= 2 ? 'meadow' : stage === 3 ? 'desert' : stage === 4 ? 'forest' : stage === 5 ? 'cave' : 'swamp');

function CameraRig() {
  const { camera, size } = useThree();
  const tz = useRef(2.15);
  useFrame((_, dt) => {
    const aspect = size.width / size.height;
    const dist = aspect < 1 ? 1.6 : aspect < 1.5 ? 1.2 : 1;
    // 준비 단계: 벤치까지 보이게 / 전투: 보드 중앙
    const phase = useGame.getState().phase;
    const goal = phase === 'combat' ? 1.25 : phase === 'draft' ? 1.0 : 2.15;
    tz.current += (goal - tz.current) * Math.min(1, dt * 3);
    camera.position.set(0, 14.2 * dist, 12.6 * dist + tz.current - 0.95);
    camera.lookAt(0, 0, tz.current);
  });
  return null;
}

function GuideBot({ pos, color, face = 0.6 }: { pos: [number, number, number]; color: string; face?: number }) {
  const rig = useMemo(() => buildGuideBot(color), [color]);
  const ref = useRef<THREE.Group>(null);
  useFrame(({ clock }) => {
    if (!ref.current) return;
    ref.current.position.y = pos[1] + Math.sin(clock.elapsedTime * 2) * 0.08;
    ref.current.rotation.y = face + Math.sin(clock.elapsedTime * 0.8) * 0.25;
  });
  return (
    <group ref={ref} position={pos}>
      <primitive object={rig.root} scale={1.05} />
    </group>
  );
}

function PlanningUnits() {
  const me = useGame((s) => s.players[0]);
  const hand = useMemo(() => (me ? computeMyHand(me) : null), [me]);
  if (!me) return null;
  const color = hand && hand.scoring.length >= 2 ? HAND_BONUS[hand.type].color : null;
  const scoring = new Set(hand?.scoring ?? []);
  return (
    <group>
      {me.board.map((p) => (
        <PlannedUnit key={p.unit.uid} unit={p.unit} slot={{ kind: 'board', c: p.hex.c, r: p.hex.r }} scoringColor={scoring.has(p.unit.uid) ? color : null} />
      ))}
      {me.bench.map((u, i) => (u ? <PlannedUnit key={u.uid} unit={u} slot={{ kind: 'bench', i }} /> : null))}
    </group>
  );
}

function CombatUnits() {
  const combat = useGame((s) => s.combat);
  const me = useGame((s) => s.players[0]);
  if (!combat) return null;
  return (
    <group>
      {combat.fighters.map((f) => (
        <CombatUnit key={f.id} f={f} combat={combat} />
      ))}
      {me.bench.map((u, i) => (u ? <PlannedUnit key={u.uid} unit={u} slot={{ kind: 'bench', i }} /> : null))}
    </group>
  );
}

function DraftCarousel() {
  const draft = useGame((s) => s.draft);
  const pick = useGame((s) => s.pickDraft);
  const ref = useRef<THREE.Group>(null);
  // 회전목마처럼 살짝 흔들리기만 한다 (유닛 얼굴이 항상 카메라를 향하도록)
  useFrame(({ clock }) => {
    if (ref.current) ref.current.position.y = Math.sin(clock.elapsedTime * 1.5) * 0.04;
  });
  return (
    <group position={[0, 0, 0.2]}>
      <mesh position={[0, 0.06, 0]} material={toon('#fff1dc')}>
        <cylinderGeometry args={[3.6, 3.7, 0.1, 40]} />
      </mesh>
      <mesh position={[0, 0.12, 0]} material={toon('#ffd35c')}>
        <cylinderGeometry args={[0.9, 1, 0.14, 24]} />
      </mesh>
      <group ref={ref}>
        {draft.map((d, i) => {
          const a = (i / draft.length) * Math.PI * 2;
          const x = Math.cos(a) * 3.0;
          const z = Math.sin(a) * 2.5;
          return (
            <group key={i} onPointerDown={(e) => (e.stopPropagation(), pick(i))} visible={d.takenBy === null}>
              <StaticUnit defId={d.defId} star={1} pos={[x, 0.12, z]} facing={-x * 0.08} />
              <ItemOrb pos={[x, 1.55, z]} icon={ITEM_MAP[d.item]?.icon ?? '?'} />
            </group>
          );
        })}
      </group>
    </group>
  );
}

function ItemOrb({ pos }: { pos: [number, number, number]; icon: string }) {
  const ref = useRef<THREE.Mesh>(null);
  useFrame(({ clock }) => {
    if (ref.current) ref.current.position.y = pos[1] + Math.sin(clock.elapsedTime * 3 + pos[0]) * 0.08;
  });
  return (
    <mesh ref={ref} position={pos} material={toon('#fff6a8', { emissive: '#ffb21e' })}>
      <icosahedronGeometry args={[0.16, 1]} />
    </mesh>
  );
}

function Lights({ sector }: { sector: Sector }) {
  const info = SECTOR_INFO[sector];
  return (
    <>
      <hemisphereLight args={['#fff8fd', info.ground, 1.25]} />
      <directionalLight
        position={[5, 12, 7]}
        intensity={1.7}
        castShadow
        shadow-mapSize={[2048, 2048]}
        shadow-camera-left={-9}
        shadow-camera-right={9}
        shadow-camera-top={9}
        shadow-camera-bottom={-9}
        shadow-bias={-0.0005}
      />
      <directionalLight position={[-6, 5, -4]} intensity={0.45} color="#c8d8ff" />
    </>
  );
}

export function GameScene() {
  const stage = useGame((s) => s.stage);
  const phase = useGame((s) => s.phase);
  const combat = useGame((s) => s.combat);
  const enemyBoard = useGame((s) => s.enemyBoard);
  const opponent = useGame((s) => s.opponent);
  const players = useGame((s) => s.players);
  const sector = sectorForStage(stage);
  const info = SECTOR_INFO[sector];
  const oppColor = typeof opponent === 'number' ? players[opponent]?.color : '#8a7ae0';
  return (
    <Canvas
      shadows
      dpr={[1, 2]}
      camera={{ fov: 36, near: 0.1, far: 120, position: [0, 11.4, 9.8] }}
      gl={{ antialias: true }}
      onPointerMissed={() => useUI.getState().dragUid && useUI.getState().setDrag(null)}
      style={{ background: `linear-gradient(180deg, ${info.sky} 0%, #fff6fb 70%)` }}
    >
      <fog attach="fog" args={[info.sky, 22, 48]} />
      <CameraRig />
      <Lights sector={sector} />
      <Island sector={sector} />
      {phase !== 'draft' && <Board />}
      {phase === 'draft' ? <DraftCarousel /> : phase === 'combat' && combat ? <CombatUnits /> : <PlanningUnits />}
      {phase === 'combat' && !combat && <EnemyPreview placed={enemyBoard} />}
      <GuideBot pos={[-5.6, 0.15, 3.2]} color="#ff5fa2" face={0.5} />
      {phase === 'combat' && <GuideBot pos={[5.3, 0.15, -4.1]} color={oppColor} face={-2.6} />}
      <CombatDriver />
      <FxLayer />
      <OverlaySync />
    </Canvas>
  );
}

// 타이틀 / 섹터 원정 맵 / 결과 화면
import { useMemo, useRef } from 'react';
import { Canvas, useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { useGame } from '../game/state/store';
import { BOSSES, SECTOR_INFO } from '../game/data/meta';
import { UNIT_MAP } from '../game/data/units';
import { Island } from '../three/Island';
import { StaticUnit } from '../three/Units';
import { buildGuideBot, toon } from '../three/chibi';
import { Thumb } from './Hud';
import type { Sector } from '../game/types';

function Bot({ pos, scale = 1.4 }: { pos: [number, number, number]; scale?: number }) {
  const rig = useMemo(() => buildGuideBot('#ff5fa2'), []);
  const ref = useRef<THREE.Group>(null);
  useFrame(({ clock }) => {
    if (!ref.current) return;
    ref.current.position.y = pos[1] + Math.sin(clock.elapsedTime * 2) * 0.12;
    ref.current.rotation.y = Math.sin(clock.elapsedTime * 0.7) * 0.4;
  });
  return (
    <group ref={ref} position={pos}>
      <primitive object={rig.root} scale={scale} />
    </group>
  );
}

function Orbit({ speed = 0.06, radius = 14.5, height = 8.5, target = [0, 0.2, 0] as [number, number, number] }) {
  useFrame(({ camera, clock }) => {
    const a = Math.sin(clock.elapsedTime * speed) * 0.5;
    camera.position.set(Math.sin(a) * radius, height, Math.cos(a) * radius);
    camera.lookAt(...target);
  });
  return null;
}

// ───────────── 타이틀 ─────────────
export function TitleScreen() {
  const setScreen = useGame((s) => s.setScreen);
  const lineup = ['goblin', 'slime', 'mummy', 'orc_kid', 'bat', 'skink', 'golden_goblin', 'turtle', 'wraith', 'vulture', 'hobgoblin', 'sand_snake'];
  return (
    <div className="screen title-screen">
      <Canvas shadows dpr={[1, 2]} camera={{ fov: 35, position: [0, 6, 13] }} style={{ background: 'linear-gradient(180deg,#bfe8ff 0%,#ffe6f2 80%)' }}>
        <hemisphereLight args={['#fff8fd', '#a8e07a', 1.3]} />
        <directionalLight position={[5, 10, 6]} intensity={1.6} castShadow shadow-mapSize={[2048, 2048]} shadow-camera-left={-10} shadow-camera-right={10} shadow-camera-top={10} shadow-camera-bottom={-10} />
        <fog attach="fog" args={['#ffe6f2', 25, 50]} />
        <Orbit />
        <Island sector="meadow" />
        {lineup.map((id, i) => {
          const a = (i / lineup.length) * Math.PI * 2;
          return <StaticUnit key={id} defId={id} star={1} pos={[Math.cos(a) * 3.4, 0.1, Math.sin(a) * 3.4]} facing={Math.atan2(Math.cos(a), Math.sin(a))} />;
        })}
        <Bot pos={[0, 0.4, 0]} scale={1.8} />
        <mesh position={[0, 0.05, 0]} material={toon('#fff1dc')}>
          <cylinderGeometry args={[1.2, 1.3, 0.1, 24]} />
        </mesh>
      </Canvas>
      <div className="title-ui">
        <div className="logo">
          <div className="logo-sub">TURNSARSAH</div>
          <h1>
            턴살사 <span>택틱스</span>
          </h1>
          <div className="logo-tag">카드로 만드는 귀여운 오토배틀러</div>
        </div>
        <div className="title-menu">
          <button className="btn big primary" onClick={() => setScreen('map')}>
            ▶ 시작하기
          </button>
          <button className="btn big" onClick={() => setScreen('map')}>
            📖 노드 펫 도감
          </button>
          <button className="btn big">⚙️ 설정</button>
        </div>
        <div className="title-foot">v0.1 프로토타입 · 가이드 봇과 함께하는 노드 공간 모험</div>
      </div>
    </div>
  );
}

// ───────────── 섹터 원정 맵 ─────────────
const MAP_POS: Record<Sector, [number, number, number]> = {
  meadow: [-7.5, 0, 3.2],
  desert: [-3.2, 0.8, -2.6],
  forest: [1.6, 0.2, 2.6],
  cave: [5.6, 1, -2.8],
  swamp: [9.2, 0.4, 2.8],
};

function MiniIsland({ sector, locked }: { sector: Sector; locked: boolean }) {
  const info = SECTOR_INFO[sector];
  const ref = useRef<THREE.Group>(null);
  const base = MAP_POS[sector];
  useFrame(({ clock }) => {
    if (ref.current) ref.current.position.y = base[1] + Math.sin(clock.elapsedTime * 0.8 + base[0]) * 0.15;
  });
  const boss = BOSSES.find((b) => b.sector === sector)!;
  return (
    <group ref={ref} position={base}>
      <mesh material={toon(locked ? '#d8d0e0' : info.ground)} castShadow receiveShadow>
        <cylinderGeometry args={[1.9, 1.7, 0.4, 20]} />
      </mesh>
      <mesh position={[0, -1.1, 0]} rotation={[Math.PI, 0, 0]} material={toon(locked ? '#a89ab8' : '#8a6a4a')}>
        <coneGeometry args={[1.7, 1.9, 9]} />
      </mesh>
      <StaticUnit defId={boss.unitId} star={3} pos={[0, 0.2, 0.1]} facing={0} />

      {locked && (
        <mesh position={[0, 1.8, 0]} material={toon('#ffffff', { transparent: true, opacity: 0.6 })}>
          <sphereGeometry args={[1.1, 12, 10]} />
        </mesh>
      )}
    </group>
  );
}

/** 섬 위치를 화면 좌표로 투영해 DOM 라벨을 따라붙인다 (drei Html 대체) */
const labelEls: Partial<Record<Sector, HTMLDivElement | null>> = {};
function LabelSync() {
  const v = useMemo(() => new THREE.Vector3(), []);
  useFrame(({ camera, size, clock }) => {
    (Object.keys(MAP_POS) as Sector[]).forEach((k) => {
      const el = labelEls[k];
      if (!el) return;
      const [x, y, z] = MAP_POS[k];
      v.set(x, y - 0.6 + Math.sin(clock.elapsedTime * 0.8 + x) * 0.15, z + 1.6).project(camera);
      el.style.transform = `translate(${((v.x * 0.5 + 0.5) * size.width).toFixed(1)}px, ${((-v.y * 0.5 + 0.5) * size.height).toFixed(1)}px) translate(-50%, -50%)`;
    });
  });
  return null;
}

function PathDots() {
  const pts = (Object.keys(MAP_POS) as Sector[]).map((k) => new THREE.Vector3(...MAP_POS[k]));
  const curve = new THREE.CatmullRomCurve3(pts);
  const dots = curve.getSpacedPoints(44);
  return (
    <group>
      {dots.map((p, i) => (
        <mesh key={i} position={[p.x, p.y + 0.25, p.z]} material={toon(i < 12 ? '#ff5fa2' : '#ffffff')}>
          <sphereGeometry args={[0.09, 8, 6]} />
        </mesh>
      ))}
    </group>
  );
}

export function SectorMap() {
  const newGame = useGame((s) => s.newGame);
  const setScreen = useGame((s) => s.setScreen);
  const sectors = Object.keys(MAP_POS) as Sector[];
  return (
    <div className="screen map-screen">
      <Canvas shadows dpr={[1, 2]} camera={{ fov: 30, position: [1, 16, 19.5] }} style={{ background: 'linear-gradient(180deg,#d8ecff 0%,#ffeef6 100%)' }}>
        <hemisphereLight args={['#fff8fd', '#c8e8b0', 1.3]} />
        <directionalLight position={[4, 10, 6]} intensity={1.5} castShadow />
        <CamLook target={[1, 0, 1.6]} />
        {sectors.map((s, i) => (
          <MiniIsland key={s} sector={s} locked={i >= 2} />
        ))}
        <PathDots />
        <LabelSync />
        <Bot pos={[-7.5, 1.2, 4.9]} scale={0.8} />
      </Canvas>
      <div className="sector-labels">
        {sectors.map((s, i) => {
          const boss = BOSSES.find((b) => b.sector === s)!;
          return (
            <div key={s} ref={(el) => void (labelEls[s] = el)} className={`sector-label ${i >= 2 ? 'locked' : ''}`}>
              <b style={{ background: SECTOR_INFO[s].color }}>{SECTOR_INFO[s].name}</b>
              <span>
                {i >= 2 ? '🔒 ' : '👑 '}
                {UNIT_MAP[boss.unitId].name}
              </span>
            </div>
          );
        })}
      </div>
      <div className="map-ui">
        <div className="map-header">
          <button className="btn" onClick={() => setScreen('title')}>
            ← 타이틀
          </button>
          <h2>🗺️ 노드 공간 · 섹터 지도</h2>
          <div className="map-progress">정화 진행도 1 / 5 섹터</div>
        </div>
        <div className="mode-cards">
          <button className="mode-card primary" onClick={() => newGame()}>
            <span className="mc-icon">⚔️</span>
            <b>노드 아레나</b>
            <p>AI 동기화체 7명과 최후의 1인을 가리는 8인 생존전</p>
            <em>바로 시작</em>
          </button>
          <button className="mode-card">
            <span className="mc-icon">🗺️</span>
            <b>섹터 원정</b>
            <p>섹터 보스를 차례로 정화하는 스토리 모드 (보스 러시)</p>
            <em className="soon">준비 중</em>
          </button>
          <button className="mode-card">
            <span className="mc-icon">👥</span>
            <b>친구 대전</b>
            <p>온라인 8인 대전 — 서버 방식 결정 후 개발</p>
            <em className="soon">준비 중</em>
          </button>
        </div>
      </div>
    </div>
  );
}

function CamLook({ target }: { target: [number, number, number] }) {
  useFrame(({ camera }) => camera.lookAt(...target));
  return null;
}

// ───────────── 결과 ─────────────
function Podium({ board }: { board: { defId: string; star: number }[] }) {
  return (
    <Canvas shadows dpr={[1, 2]} camera={{ fov: 30, position: [0, 6, 15.5] }} style={{ position: 'absolute', inset: 0, background: 'linear-gradient(180deg,#fff1c8 0%,#ffd6ea 100%)' }}>
      <hemisphereLight args={['#fffaf0', '#ffd6ea', 1.4]} />
      <directionalLight position={[3, 8, 5]} intensity={1.5} castShadow />
      <CamLook target={[0.9, 0.7, 0]} />
      <mesh position={[0, -0.15, 0]} material={toon('#ffd35c')} receiveShadow>
        <cylinderGeometry args={[3.6, 3.8, 0.3, 32]} />
      </mesh>
      <mesh position={[0, -0.5, 0]} material={toon('#ff9bc8')}>
        <cylinderGeometry args={[3.9, 4.1, 0.4, 32]} />
      </mesh>
      {board.slice(0, 9).map((u, i) => {
        const n = Math.min(board.length, 9);
        const a = ((i - (n - 1) / 2) / Math.max(1, n - 1)) * Math.PI * 0.8;
        return <StaticUnit key={i} defId={u.defId} star={u.star} pos={[Math.sin(a) * 2.6, 0.02, -Math.cos(a) * 1.2 + 0.6]} facing={-a * 0.4} />;
      })}
      <Bot pos={[0, 0.25, 1.7]} scale={1.2} />
      <Confetti />
    </Canvas>
  );
}

function Confetti() {
  const ref = useRef<THREE.InstancedMesh>(null);
  const parts = useMemo(() => Array.from({ length: 120 }, () => ({ x: (Math.random() - 0.5) * 12, y: Math.random() * 8, z: (Math.random() - 0.5) * 6, s: Math.random() * 0.5 + 0.5, r: Math.random() * 6 })), []);
  const colors = useMemo(() => parts.map((_, i) => new THREE.Color(['#ff5fa2', '#ffd35c', '#7ad1a8', '#8a7aff', '#5ac8e0'][i % 5])), [parts]);
  useFrame((_, dt) => {
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    parts.forEach((p, i) => {
      p.y -= dt * (0.8 + p.s);
      p.r += dt * 3;
      if (p.y < -0.5) p.y = 8;
      q.setFromEuler(new THREE.Euler(p.r, p.r * 0.7, 0));
      m.compose(new THREE.Vector3(p.x, p.y, p.z), q, new THREE.Vector3(0.12, 0.2, 0.02));
      ref.current?.setMatrixAt(i, m);
      ref.current?.setColorAt(i, colors[i]);
    });
    if (ref.current) {
      ref.current.instanceMatrix.needsUpdate = true;
      if (ref.current.instanceColor) ref.current.instanceColor.needsUpdate = true;
    }
  });
  return (
    <instancedMesh ref={ref} args={[undefined, undefined, parts.length]}>
      <boxGeometry />
      <meshBasicMaterial side={THREE.DoubleSide} />
    </instancedMesh>
  );
}

export function ResultScreen() {
  const players = useGame((s) => s.players);
  const setScreen = useGame((s) => s.setScreen);
  const newGame = useGame((s) => s.newGame);
  const me = players[0];
  if (!me) return null;
  const ranking = [...players].sort((a, b) => (a.place || 1) - (b.place || 1));
  const board = me.board.map((b) => ({ defId: b.unit.defId, star: b.unit.star }));
  const win = me.place === 1;
  return (
    <div className="screen result-screen">
      <Podium board={board} />
      <div className="result-ui">
        <div className={`place-big ${win ? 'win' : ''}`}>
          <small>{win ? '동기화 완료!' : '연결이 끊어졌습니다'}</small>
          <b>{me.place}위</b>
          <span>{win ? '모든 노드 코어를 정화했어요 🎉' : '다음엔 더 좋은 족보를 노려봐요'}</span>
        </div>
        <div className="panel ranking">
          {ranking.map((p) => (
            <div key={p.idx} className={`rank-row ${p.human ? 'me' : ''}`}>
              <b>{p.place || 1}</b>
              <span className="avatar" style={{ background: p.color }}>
                {p.avatar}
              </span>
              <span className="rname">{p.name}</span>
              <span className="rteam">
                {p.board.slice(0, 6).map((u, i) => (
                  <Thumb key={i} defId={u.unit.defId} size={30} />
                ))}
              </span>
            </div>
          ))}
        </div>
        <div className="result-btns">
          <button className="btn big primary" onClick={() => newGame()}>
            🔁 한 판 더
          </button>
          <button className="btn big" onClick={() => setScreen('map')}>
            🗺️ 섹터 지도
          </button>
        </div>
      </div>
    </div>
  );
}

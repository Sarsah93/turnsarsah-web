// 섹터별 떠 있는 섬(디오라마) 배경
import { useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import type { Sector } from '../game/types';
import { SECTOR_INFO } from '../game/data/meta';
import { makeRng } from '../game/sim/rng';
import { toon } from './chibi';
import { bigCardTexture } from './textures';

type Prop = { kind: string; x: number; z: number; s: number; r: number; c?: string };

function propsFor(sector: Sector, seed = 7): Prop[] {
  const rng = makeRng(seed + sector.length * 13);
  const out: Prop[] = [];
  const kinds: Record<Sector, string[]> = {
    meadow: ['tree', 'tree', 'bush', 'flower', 'rock', 'mushroom'],
    desert: ['cactus', 'cactus', 'dune', 'rock', 'pyramid', 'bones'],
    forest: ['pine', 'pine', 'pine', 'bush', 'log', 'mushroom'],
    cave: ['crystal', 'crystal', 'mushroom', 'rock', 'rock', 'stalag'],
    swamp: ['reed', 'lily', 'lily', 'tree', 'reed', 'rock'],
  };
  for (let i = 0; i < 46; i++) {
    const a = rng() * Math.PI * 2;
    const rad = 5.6 + rng() * 2.4;
    const x = Math.cos(a) * rad * 1.05;
    const z = Math.sin(a) * rad * 0.92;
    // 보드/벤치 영역 회피
    if (Math.abs(x) < 4.6 && z > -4.4 && z < 6.4) continue;
    out.push({ kind: kinds[sector][Math.floor(rng() * kinds[sector].length)], x, z, s: 0.7 + rng() * 0.7, r: rng() * Math.PI * 2 });
  }
  return out;
}

function PropMesh({ p, sector }: { p: Prop; sector: Sector }) {
  const info = SECTOR_INFO[sector];
  const s = p.s;
  switch (p.kind) {
    case 'tree':
      return (
        <group position={[p.x, 0, p.z]} scale={s}>
          <mesh position={[0, 0.35, 0]} material={toon('#a8784a')} castShadow>
            <cylinderGeometry args={[0.1, 0.14, 0.7, 6]} />
          </mesh>
          <mesh position={[0, 0.95, 0]} material={toon(sector === 'swamp' ? '#5aa07a' : '#6cc04a')} castShadow>
            <sphereGeometry args={[0.55, 10, 8]} />
          </mesh>
          <mesh position={[0.3, 0.75, 0.2]} material={toon(sector === 'swamp' ? '#4a907a' : '#8ad86a')} castShadow>
            <sphereGeometry args={[0.32, 8, 6]} />
          </mesh>
        </group>
      );
    case 'pine':
      return (
        <group position={[p.x, 0, p.z]} scale={s}>
          <mesh position={[0, 0.2, 0]} material={toon('#8a5a3a')}>
            <cylinderGeometry args={[0.08, 0.1, 0.4, 6]} />
          </mesh>
          {[0, 1, 2].map((k) => (
            <mesh key={k} position={[0, 0.55 + k * 0.38, 0]} material={toon(['#3f8a50', '#4a9a5a', '#5aaa66'][k])} castShadow>
              <coneGeometry args={[0.55 - k * 0.14, 0.6, 7]} />
            </mesh>
          ))}
        </group>
      );
    case 'bush':
      return (
        <group position={[p.x, 0.15, p.z]} scale={s * 0.8}>
          <mesh material={toon('#7acb5a')} castShadow>
            <sphereGeometry args={[0.35, 8, 6]} />
          </mesh>
          <mesh position={[0.3, -0.05, 0.1]} material={toon('#8ad86a')}>
            <sphereGeometry args={[0.25, 8, 6]} />
          </mesh>
        </group>
      );
    case 'flower':
      return (
        <group position={[p.x, 0, p.z]} scale={s * 0.7}>
          {[0, 1, 2].map((k) => (
            <group key={k} position={[k * 0.22 - 0.2, 0, (k % 2) * 0.2]}>
              <mesh position={[0, 0.15, 0]} material={toon('#5aa04a')}>
                <cylinderGeometry args={[0.02, 0.02, 0.3, 4]} />
              </mesh>
              <mesh position={[0, 0.32, 0]} material={toon(['#ff8fb1', '#ffd35c', '#b28cff'][k])}>
                <sphereGeometry args={[0.09, 8, 6]} />
              </mesh>
            </group>
          ))}
        </group>
      );
    case 'rock':
      return (
        <mesh position={[p.x, 0.12 * s, p.z]} rotation={[0, p.r, 0]} scale={[s * 0.5, s * 0.35, s * 0.42]} material={toon(sector === 'cave' ? '#7a70a8' : sector === 'desert' ? '#d8a868' : '#b8b0a8')} castShadow>
          <dodecahedronGeometry args={[1, 0]} />
        </mesh>
      );
    case 'mushroom':
      return (
        <group position={[p.x, 0, p.z]} scale={s * 0.7}>
          <mesh position={[0, 0.18, 0]} material={toon('#fff1dc')}>
            <cylinderGeometry args={[0.08, 0.1, 0.36, 8]} />
          </mesh>
          <mesh position={[0, 0.38, 0]} material={toon(sector === 'cave' ? '#7fdcff' : '#ff6b7a', { emissive: sector === 'cave' ? '#3aa0ff' : undefined })} castShadow>
            <sphereGeometry args={[0.26, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2]} />
          </mesh>
        </group>
      );
    case 'cactus':
      return (
        <group position={[p.x, 0, p.z]} scale={s} rotation={[0, p.r, 0]}>
          <mesh position={[0, 0.45, 0]} material={toon('#5ab05a')} castShadow>
            <capsuleGeometry args={[0.16, 0.6, 4, 8]} />
          </mesh>
          <mesh position={[0.22, 0.55, 0]} rotation={[0, 0, -0.3]} material={toon('#5ab05a')}>
            <capsuleGeometry args={[0.08, 0.25, 4, 6]} />
          </mesh>
          <mesh position={[0, 0.95, 0]} material={toon('#ff8fb1')}>
            <sphereGeometry args={[0.07, 6, 5]} />
          </mesh>
        </group>
      );
    case 'dune':
      return (
        <mesh position={[p.x, -0.1, p.z]} scale={[s * 1.2, s * 0.35, s * 0.9]} material={toon('#f0cf8a')}>
          <sphereGeometry args={[1, 12, 8]} />
        </mesh>
      );
    case 'pyramid':
      return (
        <mesh position={[p.x, 0.45 * s, p.z]} rotation={[0, p.r, 0]} scale={s} material={toon('#e8c070')} castShadow>
          <coneGeometry args={[0.7, 0.9, 4]} />
        </mesh>
      );
    case 'bones':
      return (
        <mesh position={[p.x, 0.05, p.z]} rotation={[0, p.r, Math.PI / 2]} scale={s * 0.5} material={toon('#fffaf0')}>
          <capsuleGeometry args={[0.06, 0.5, 3, 6]} />
        </mesh>
      );
    case 'log':
      return (
        <mesh position={[p.x, 0.15, p.z]} rotation={[0, p.r, Math.PI / 2]} scale={s} material={toon('#a8784a')} castShadow>
          <cylinderGeometry args={[0.15, 0.15, 0.9, 8]} />
        </mesh>
      );
    case 'crystal':
      return (
        <group position={[p.x, 0, p.z]} scale={s} rotation={[0, p.r, 0]}>
          {[0, 1, 2].map((k) => (
            <mesh key={k} position={[(k - 1) * 0.18, 0.3 + (k === 1 ? 0.15 : 0), 0]} rotation={[0, 0, (k - 1) * 0.35]} scale={[0.14, 0.45 + (k === 1 ? 0.2 : 0), 0.14]} material={toon(['#c4a8ff', '#9fe8ff', '#ff9bd8'][k], { emissive: ['#7a5aff', '#3ac8ff', '#ff5ab8'][k] })}>
              <octahedronGeometry args={[1, 0]} />
            </mesh>
          ))}
        </group>
      );
    case 'stalag':
      return (
        <mesh position={[p.x, 0.4 * s, p.z]} scale={s} material={toon('#8a80b8')} castShadow>
          <coneGeometry args={[0.25, 0.8, 6]} />
        </mesh>
      );
    case 'reed':
      return (
        <group position={[p.x, 0, p.z]} scale={s}>
          {[0, 1, 2].map((k) => (
            <group key={k} position={[(k - 1) * 0.1, 0, (k % 2) * 0.08]} rotation={[0, 0, (k - 1) * 0.15]}>
              <mesh position={[0, 0.35, 0]} material={toon('#6aa04a')}>
                <cylinderGeometry args={[0.02, 0.025, 0.7, 4]} />
              </mesh>
              <mesh position={[0, 0.7, 0]} material={toon('#8a5a3a')}>
                <capsuleGeometry args={[0.04, 0.12, 3, 6]} />
              </mesh>
            </group>
          ))}
        </group>
      );
    case 'lily':
      return (
        <group position={[p.x, 0.02, p.z]} scale={s * 0.8}>
          <mesh material={toon('#5ab07a')} rotation={[0, p.r, 0]}>
            <cylinderGeometry args={[0.32, 0.32, 0.04, 12, 1, false, 0, Math.PI * 1.75]} />
          </mesh>
          <mesh position={[0.05, 0.08, 0]} material={toon('#ffb8d8')}>
            <sphereGeometry args={[0.09, 8, 6]} />
          </mesh>
        </group>
      );
    default:
      return <mesh position={[p.x, 0.2, p.z]} material={toon(info.color)} />;
  }
}

function Clouds() {
  const ref = useRef<THREE.Group>(null);
  const clouds = useMemo(() => {
    const rng = makeRng(99);
    return Array.from({ length: 9 }, () => ({
      x: (rng() - 0.5) * 34,
      y: -3 - rng() * 4,
      z: -10 + rng() * 22,
      s: 0.8 + rng() * 1.4,
    }));
  }, []);
  useFrame((_, dt) => {
    ref.current?.children.forEach((c, i) => {
      c.position.x += dt * (0.15 + (i % 3) * 0.05);
      if (c.position.x > 20) c.position.x = -20;
    });
  });
  const white = toon('#ffffff');
  return (
    <group ref={ref}>
      {clouds.map((c, i) => (
        <group key={i} position={[c.x, c.y, c.z]} scale={c.s}>
          <mesh material={white}>
            <sphereGeometry args={[1, 10, 8]} />
          </mesh>
          <mesh position={[1, -0.2, 0.2]} material={white}>
            <sphereGeometry args={[0.75, 10, 8]} />
          </mesh>
          <mesh position={[-1, -0.25, 0]} material={white}>
            <sphereGeometry args={[0.7, 10, 8]} />
          </mesh>
        </group>
      ))}
    </group>
  );
}

function FloatingCards() {
  const ref = useRef<THREE.Group>(null);
  const cards = useMemo(
    () => [
      { r: 14, s: 'S', p: [-10, 3.5, -9] },
      { r: 13, s: 'H', p: [10.5, 4.2, -8] },
      { r: 12, s: 'D', p: [-12.5, 1.5, -2] },
      { r: 11, s: 'C', p: [12.5, 2, -1] },
      { r: 10, s: 'S', p: [0, 6, -14] },
    ],
    [],
  );
  useFrame(({ clock }) => {
    ref.current?.children.forEach((c, i) => {
      c.rotation.y = Math.sin(clock.elapsedTime * 0.4 + i) * 0.5;
      c.position.y = cards[i].p[1] + Math.sin(clock.elapsedTime * 0.7 + i * 2) * 0.3;
    });
  });
  return (
    <group ref={ref}>
      {cards.map((c, i) => (
        <mesh key={i} position={c.p as [number, number, number]} rotation={[0, 0, (i - 2) * 0.12]}>
          <planeGeometry args={[1.8, 2.4]} />
          <meshBasicMaterial map={bigCardTexture(c.r, c.s)} transparent side={THREE.DoubleSide} opacity={0.85} />
        </mesh>
      ))}
    </group>
  );
}

export function Island({ sector }: { sector: Sector }) {
  const info = SECTOR_INFO[sector];
  const props = useMemo(() => propsFor(sector), [sector]);
  return (
    <group>
      {/* 섬 상판 */}
      <mesh position={[0, -0.22, 0.6]} scale={[1.08, 1, 0.94]} material={toon(info.ground)} receiveShadow>
        <cylinderGeometry args={[8.4, 8.2, 0.42, 40]} />
      </mesh>
      <mesh position={[0, -0.55, 0.6]} scale={[1.08, 1, 0.94]} material={toon(sector === 'cave' ? '#6a5aa8' : sector === 'desert' ? '#d8945a' : '#b8865a')}>
        <cylinderGeometry args={[8.25, 7.6, 0.4, 40]} />
      </mesh>
      {/* 섬 아래 바위 */}
      <mesh position={[0, -3.2, 0.6]} rotation={[Math.PI, 0, 0]} scale={[1.08, 1, 0.94]} material={toon(sector === 'cave' ? '#4a3a88' : '#8a6a4a')}>
        <coneGeometry args={[7.6, 5, 12]} />
      </mesh>
      {sector === 'swamp' && (
        <mesh position={[0, 0.005, 0.6]} rotation={[-Math.PI / 2, 0, 0]} material={toon('#7ad0c0', { transparent: true, opacity: 0.85 })}>
          <ringGeometry args={[5.2, 8.6, 40]} />
        </mesh>
      )}
      {/* 보드 받침(매트) */}
      <mesh position={[0, -0.02, 0.35]} receiveShadow material={toon(sector === 'cave' ? '#9a8ad0' : '#f4e7cf')}>
        <cylinderGeometry args={[5.25, 5.35, 0.06, 6]} />
      </mesh>
      {props.map((p, i) => (
        <PropMesh key={i} p={p} sector={sector} />
      ))}
      <Clouds />
      <FloatingCards />
    </group>
  );
}

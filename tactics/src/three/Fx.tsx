// 풀링된 전투 이펙트: 투사체 / 링 / 펑(사망)
import { useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';

interface Eff {
  kind: 'proj' | 'ring' | 'poof';
  t: number;
  life: number;
  from: THREE.Vector3;
  to: THREE.Vector3;
  color: THREE.Color;
  size: number;
}
const queue: Eff[] = [];

export const fx = {
  projectile(from: [number, number, number], to: [number, number, number], color: string, life = 0.28) {
    queue.push({ kind: 'proj', t: 0, life, from: new THREE.Vector3(...from), to: new THREE.Vector3(...to), color: new THREE.Color(color), size: 0.1 });
  },
  ring(at: [number, number, number], radius: number, color: string) {
    const v = new THREE.Vector3(...at);
    queue.push({ kind: 'ring', t: 0, life: 0.5, from: v, to: v, color: new THREE.Color(color), size: radius });
  },
  poof(at: [number, number, number], color: string) {
    const v = new THREE.Vector3(...at);
    queue.push({ kind: 'poof', t: 0, life: 0.6, from: v, to: v, color: new THREE.Color(color), size: 1 });
  },
  clear() {
    queue.length = 0;
  },
};

const N = 40;
export function FxLayer() {
  const projRef = useRef<THREE.InstancedMesh>(null);
  const ringRef = useRef<THREE.InstancedMesh>(null);
  const puffRef = useRef<THREE.InstancedMesh>(null);
  const m = new THREE.Matrix4();
  const q = new THREE.Quaternion();
  const ringQ = new THREE.Quaternion().setFromEuler(new THREE.Euler(-Math.PI / 2, 0, 0));
  const s = new THREE.Vector3();
  const p = new THREE.Vector3();

  useFrame((_, dt) => {
    const pr = projRef.current;
    const rr = ringRef.current;
    const pf = puffRef.current;
    if (!pr || !rr || !pf) return;
    let np = 0;
    let nr = 0;
    let nf = 0;
    for (let i = queue.length - 1; i >= 0; i--) {
      const e = queue[i];
      e.t += dt;
      if (e.t >= e.life) {
        queue.splice(i, 1);
        continue;
      }
      const k = e.t / e.life;
      if (e.kind === 'proj' && np < N) {
        p.lerpVectors(e.from, e.to, k);
        p.y += Math.sin(k * Math.PI) * 0.35;
        m.compose(p, q.identity(), s.setScalar(e.size * (1 + Math.sin(k * Math.PI) * 0.4)));
        pr.setMatrixAt(np, m);
        pr.setColorAt(np, e.color);
        np++;
      } else if (e.kind === 'ring' && nr < N) {
        const r = e.size * (0.3 + k * 0.9);
        m.compose(e.from, ringQ, s.set(r, r, 1));
        rr.setMatrixAt(nr, m);
        rr.setColorAt(nr, e.color.clone().multiplyScalar(1 - k * 0.6));
        nr++;
      } else if (e.kind === 'poof') {
        for (let j = 0; j < 6 && nf < N; j++) {
          const a = (j / 6) * Math.PI * 2;
          p.set(e.from.x + Math.cos(a) * k * 0.6, e.from.y + k * 0.5 + Math.sin(a * 2) * 0.1, e.from.z + Math.sin(a) * k * 0.6);
          m.compose(p, q.identity(), s.setScalar(0.2 * (1 - k) + 0.05));
          pf.setMatrixAt(nf, m);
          pf.setColorAt(nf, e.color);
          nf++;
        }
      }
    }
    pr.count = np;
    rr.count = nr;
    pf.count = nf;
    for (const im of [pr, rr, pf]) {
      im.instanceMatrix.needsUpdate = true;
      if (im.instanceColor) im.instanceColor.needsUpdate = true;
    }
  });

  return (
    <group>
      <instancedMesh ref={projRef} args={[undefined, undefined, N]} frustumCulled={false}>
        <sphereGeometry args={[1, 10, 8]} />
        <meshBasicMaterial toneMapped={false} />
      </instancedMesh>
      <instancedMesh ref={ringRef} args={[undefined, undefined, N]} frustumCulled={false}>
        <ringGeometry args={[0.82, 1, 32]} />
        <meshBasicMaterial transparent opacity={0.85} side={THREE.DoubleSide} depthWrite={false} toneMapped={false} />
      </instancedMesh>
      <instancedMesh ref={puffRef} args={[undefined, undefined, N]} frustumCulled={false}>
        <sphereGeometry args={[1, 8, 6]} />
        <meshBasicMaterial toneMapped={false} />
      </instancedMesh>
    </group>
  );
}

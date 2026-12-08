// 귀여운 로우폴리 '노드 펫' 캐릭터를 코드로 조립한다.
// - 2~2.5등신 치비 비율, 둥근 형태, 툰 셰이딩 + 외곽선(inverted hull)
// - 모델은 +z 방향을 바라보도록 만든다.
import * as THREE from 'three';
import type { ModelSpec } from '../game/types';

// ── 공용 리소스 ──
let gradient: THREE.DataTexture | null = null;
function toonGradient() {
  if (gradient) return gradient;
  const data = new Uint8Array([90, 90, 90, 255, 180, 180, 180, 255, 255, 255, 255, 255]);
  gradient = new THREE.DataTexture(data, 3, 1, THREE.RGBAFormat);
  gradient.minFilter = THREE.NearestFilter;
  gradient.magFilter = THREE.NearestFilter;
  gradient.needsUpdate = true;
  return gradient;
}

const matCache = new Map<string, THREE.Material>();
export function toon(color: string, opts: { emissive?: string; transparent?: boolean; opacity?: number } = {}) {
  const key = `${color}|${opts.emissive ?? ''}|${opts.opacity ?? 1}`;
  let m = matCache.get(key);
  if (!m) {
    m = new THREE.MeshToonMaterial({
      color,
      gradientMap: toonGradient(),
      emissive: opts.emissive ?? '#000000',
      emissiveIntensity: opts.emissive ? 0.9 : 0,
      transparent: !!opts.transparent,
      opacity: opts.opacity ?? 1,
    });
    matCache.set(key, m);
  }
  return m;
}

const outlineCache = new Map<string, THREE.Material>();
function outlineMat(color: string) {
  let m = outlineCache.get(color);
  if (!m) {
    const c = new THREE.Color(color).multiplyScalar(0.32);
    m = new THREE.MeshBasicMaterial({ color: c, side: THREE.BackSide });
    outlineCache.set(color, m);
  }
  return m;
}

const geoCache = new Map<string, THREE.BufferGeometry>();
function geo<T extends THREE.BufferGeometry>(key: string, make: () => T): T {
  let g = geoCache.get(key);
  if (!g) {
    g = make();
    geoCache.set(key, g);
  }
  return g as T;
}
const sphere = (seg = 14) => geo(`s${seg}`, () => new THREE.SphereGeometry(1, seg, Math.max(8, Math.round(seg * 0.7))));
const cone = (seg = 8) => geo(`c${seg}`, () => new THREE.ConeGeometry(1, 1, seg));
const cyl = (seg = 10) => geo(`y${seg}`, () => new THREE.CylinderGeometry(1, 1, 1, seg));
const capsule = () => geo('cap', () => new THREE.CapsuleGeometry(1, 1, 4, 10));
const box = () => geo('box', () => new THREE.BoxGeometry(1, 1, 1));
const torus = () => geo('tor', () => new THREE.TorusGeometry(1, 0.12, 6, 18));
const octa = () => geo('oct', () => new THREE.OctahedronGeometry(1, 0));

type V3 = [number, number, number];
interface PartOpts {
  pos?: V3;
  scale?: V3 | number;
  rot?: V3;
  outline?: boolean;
  emissive?: string;
}

function part(parent: THREE.Object3D, g: THREE.BufferGeometry, color: string, o: PartOpts = {}) {
  const mesh = new THREE.Mesh(g, toon(color, { emissive: o.emissive }));
  mesh.castShadow = true;
  if (o.pos) mesh.position.set(...o.pos);
  if (o.rot) mesh.rotation.set(...o.rot);
  if (o.scale !== undefined) typeof o.scale === 'number' ? mesh.scale.setScalar(o.scale) : mesh.scale.set(...o.scale);
  parent.add(mesh);
  if (o.outline !== false) {
    const ol = new THREE.Mesh(g, outlineMat(color));
    ol.scale.setScalar(1.07);
    ol.userData.outline = true;
    mesh.add(ol);
  }
  return mesh;
}

// ── 얼굴 ──
function face(head: THREE.Object3D, spec: ModelSpec, r: number, y = 0, z = 0) {
  const style = spec.eyes ?? 'big';
  const eyeY = y - r * 0.02;
  const ex = r * 0.36;
  const ez = z + r * 0.86;
  const eyeColor = style === 'glow' ? '#7ff6ff' : '#1d1630';
  const emissive = style === 'glow' ? '#3fe0ff' : undefined;
  for (const sx of [-1, 1]) {
    if (style === 'sleepy') {
      part(head, box(), '#1d1630', { pos: [sx * ex, eyeY, ez], scale: [r * 0.22, r * 0.05, r * 0.05], outline: false });
      continue;
    }
    const size = style === 'dot' ? 0.11 : style === 'angry' ? 0.15 : 0.19;
    const eye = part(head, sphere(10), eyeColor, { pos: [sx * ex, eyeY, ez], scale: [r * size, r * size * 1.25, r * size * 0.6], outline: false, emissive });
    if (style !== 'glow') {
      part(eye, sphere(6), '#ffffff', { pos: [0.35, 0.4, 0.75], scale: 0.38, outline: false });
    }
    if (style === 'angry') {
      part(head, box(), '#1d1630', { pos: [sx * ex, eyeY + r * 0.25, ez - r * 0.02], rot: [0, 0, sx * -0.45], scale: [r * 0.3, r * 0.06, r * 0.06], outline: false });
    }
  }
  // 볼터치
  for (const sx of [-1, 1]) {
    part(head, sphere(8), '#ff9bb5', { pos: [sx * r * 0.58, eyeY - r * 0.24, z + r * 0.72], scale: [r * 0.13, r * 0.07, r * 0.04], outline: false });
  }
  // 입
  part(head, torus(), '#5a2a3a', { pos: [0, eyeY - r * 0.26, z + r * 0.94], rot: [0, 0, Math.PI], scale: [r * 0.07, r * 0.05, r * 0.05], outline: false }).geometry = geo('smile', () => new THREE.TorusGeometry(1, 0.28, 6, 12, Math.PI));
}

function ears(head: THREE.Object3D, spec: ModelSpec, r: number) {
  if (!spec.ears) return;
  for (const sx of [-1, 1]) {
    if (spec.ears === 'pointy')
      part(head, cone(6), spec.skin, { pos: [sx * r * 1.12, r * 0.18, -r * 0.05], rot: [0, sx * 0.25, sx * -1.15], scale: [r * 0.3, r * 0.95, r * 0.14] });
    else if (spec.ears === 'long')
      part(head, cone(6), spec.skin, { pos: [sx * r * 1.15, -r * 0.02, 0], rot: [0, 0, sx * -1.85], scale: [r * 0.26, r * 1.0, r * 0.12] });
    else if (spec.ears === 'round')
      part(head, sphere(10), spec.skin, { pos: [sx * r * 0.72, r * 0.62, -r * 0.1], scale: [r * 0.24, r * 0.24, r * 0.12] });
    else if (spec.ears === 'fin')
      part(head, cone(4), spec.accent, { pos: [sx * r * 0.8, r * 0.35, -r * 0.2], rot: [0.3, 0, sx * -0.9], scale: [r * 0.22, r * 0.5, r * 0.05] });
  }
}

function headwear(head: THREE.Object3D, spec: ModelSpec, r: number) {
  if (spec.tusks) for (const sx of [-1, 1]) part(head, cone(6), '#fffbe8', { pos: [sx * r * 0.26, -r * 0.42, r * 0.78], rot: [0.2, 0, sx * 0.15], scale: [r * 0.07, r * 0.2, r * 0.07] });
  if (spec.horns) {
    const big = spec.horns === 'big';
    const n = spec.horns === 'crown' ? 3 : 2;
    for (let i = 0; i < n; i++) {
      const sx = n === 3 ? i - 1 : i === 0 ? -1 : 1;
      part(head, cone(6), spec.horns === 'crown' ? '#ffd35c' : '#fff1d6', {
        pos: [sx * r * (n === 3 ? 0.35 : 0.5), r * 0.85, -r * 0.05],
        rot: [-0.2, 0, sx * -0.35],
        scale: [r * (big ? 0.16 : 0.11), r * (big ? 0.55 : 0.36), r * (big ? 0.16 : 0.11)],
      });
    }
  }
  if (spec.hood) part(head, sphere(14), spec.hood, { pos: [0, r * 0.08, -r * 0.12], scale: [r * 1.08, r * 1.08, r * 1.0] }).renderOrder = -1;
  switch (spec.hat) {
    case 'crown': {
      const c = part(head, cyl(10), '#ffd35c', { pos: [0, r * 0.95, 0], scale: [r * 0.42, r * 0.22, r * 0.42] });
      for (let i = 0; i < 5; i++) {
        const a = (i / 5) * Math.PI * 2;
        part(c, cone(4), '#ffd35c', { pos: [Math.cos(a) * 0.9, 0.85, Math.sin(a) * 0.9], scale: [0.22, 0.9, 0.22], outline: false });
      }
      part(c, sphere(6), '#ff5f8a', { pos: [0, 0.1, 1], scale: 0.22, outline: false });
      break;
    }
    case 'helmet':
      part(head, sphere(14), '#b8c2d6', { pos: [0, r * 0.22, -r * 0.02], scale: [r * 1.06, r * 0.82, r * 1.06] });
      part(head, box(), '#9aa3b5', { pos: [0, r * 0.34, r * 0.95], scale: [r * 0.12, r * 0.42, r * 0.1] });
      break;
    case 'pharaoh':
      part(head, sphere(14), '#4a7fd1', { pos: [0, r * 0.3, -r * 0.3], scale: [r * 1.1, r * 0.9, r * 0.85] });
      for (const sx of [-1, 1]) part(head, box(), '#ffd35c', { pos: [sx * r * 0.95, -r * 0.35, -r * 0.05], scale: [r * 0.22, r * 0.75, r * 0.4] });
      part(head, sphere(8), '#ffd35c', { pos: [0, r * 0.85, r * 0.72], scale: r * 0.13 });
      break;
    case 'feather':
      part(head, torus(), '#e0a040', { pos: [0, r * 0.45, 0], rot: [Math.PI / 2, 0, 0], scale: [r * 0.92, r * 0.92, r * 1.4] });
      part(head, sphere(8), '#ff6b6b', { pos: [r * 0.3, r * 1.15, -r * 0.2], rot: [0, 0, -0.4], scale: [r * 0.12, r * 0.42, r * 0.06] });
      part(head, sphere(8), '#4fd1c5', { pos: [-r * 0.05, r * 1.2, -r * 0.25], rot: [0, 0, 0.1], scale: [r * 0.1, r * 0.38, r * 0.06] });
      break;
  }
  if (spec.bandage) {
    for (let i = 0; i < 3; i++) part(head, torus(), '#fffaf0', { pos: [0, r * (0.35 - i * 0.32), 0], rot: [Math.PI / 2 + (i - 1) * 0.15, 0.1 * i, 0], scale: [r * 1.0, r * 1.0, r * 0.9], outline: false });
  }
}

function weapon(hand: THREE.Object3D, kind: ModelSpec['weapon']) {
  if (!kind) return;
  const w = new THREE.Group();
  hand.add(w);
  switch (kind) {
    case 'sword':
      part(w, box(), '#e8eef8', { pos: [0, 0.22, 0], scale: [0.06, 0.38, 0.025] });
      part(w, box(), '#c49a5a', { pos: [0, 0.02, 0], scale: [0.18, 0.04, 0.05] });
      part(w, cyl(6), '#7a5a3a', { pos: [0, -0.06, 0], scale: [0.025, 0.12, 0.025] });
      break;
    case 'dagger':
      part(w, cone(4), '#d8c8ff', { pos: [0, 0.14, 0], scale: [0.05, 0.22, 0.02] });
      part(w, box(), '#5a3d7a', { pos: [0, 0.02, 0], scale: [0.12, 0.03, 0.04] });
      break;
    case 'staff':
      part(w, cyl(6), '#8a6a4a', { pos: [0, 0.12, 0], scale: [0.025, 0.62, 0.025] });
      part(w, sphere(10), '#c08cff', { pos: [0, 0.48, 0], scale: 0.085, emissive: '#a05aff' });
      break;
    case 'bow':
      part(w, torus(), '#a8783a', { pos: [0, 0.1, 0], rot: [0, Math.PI / 2, 0], scale: [0.22, 0.26, 0.22] });
      break;
    case 'axe':
      part(w, cyl(6), '#8a6a4a', { pos: [0, 0.12, 0], scale: [0.025, 0.5, 0.025] });
      part(w, box(), '#d8dee8', { pos: [0.08, 0.32, 0], scale: [0.16, 0.16, 0.03] });
      break;
    case 'spear':
      part(w, cyl(6), '#a8783a', { pos: [0, 0.18, 0], scale: [0.02, 0.75, 0.02] });
      part(w, cone(4), '#e8eef8', { pos: [0, 0.6, 0], scale: [0.05, 0.14, 0.05] });
      break;
    case 'club':
      part(w, cone(8), '#a8783a', { pos: [0, 0.2, 0], rot: [Math.PI, 0, 0], scale: [0.09, 0.45, 0.09] });
      break;
    case 'shield':
      part(w, cyl(12), '#c49a5a', { pos: [0, 0.05, 0.05], rot: [Math.PI / 2, 0, 0], scale: [0.2, 0.04, 0.2] });
      part(w, sphere(8), '#e8eef8', { pos: [0, 0.05, 0.08], scale: [0.07, 0.07, 0.04] });
      break;
  }
}

function tail(root: THREE.Object3D, spec: ModelSpec, y: number, z: number, s = 1) {
  if (!spec.tail) return;
  if (spec.tail === 'stinger') {
    let prev = root;
    const seg = new THREE.Group();
    seg.position.set(0, y, z);
    prev.add(seg);
    prev = seg;
    for (let i = 0; i < 4; i++) {
      const g = new THREE.Group();
      g.position.set(0, 0.1 * s, -0.06 * s);
      g.rotation.x = -0.55;
      prev.add(g);
      part(g, sphere(8), spec.skin, { scale: 0.08 * s });
      prev = g;
    }
    part(prev, cone(6), spec.accent, { pos: [0, 0.06 * s, 0.05 * s], rot: [1.9, 0, 0], scale: [0.05 * s, 0.14 * s, 0.05 * s] });
    return;
  }
  if (spec.tail === 'flame') return;
  const long = spec.tail === 'long';
  part(root, cone(8), spec.skin, { pos: [0, y, z - (long ? 0.22 : 0.12) * s], rot: [-Math.PI / 2 - 0.25, 0, 0], scale: [0.11 * s, (long ? 0.45 : 0.22) * s, 0.11 * s] });
}

function wings(root: THREE.Object3D, spec: ModelSpec, y: number, z: number, s = 1) {
  if (!spec.wings) return;
  for (const sx of [-1, 1]) {
    const w = new THREE.Group();
    w.position.set(sx * 0.18 * s, y, z);
    w.rotation.set(0, sx * 0.5, sx * -0.35);
    w.userData.wing = sx;
    root.add(w);
    if (spec.wings === 'feather') {
      part(w, sphere(10), spec.skin, { pos: [sx * 0.2 * s, 0, 0], scale: [0.26 * s, 0.13 * s, 0.07 * s] });
      part(w, sphere(10), spec.accent, { pos: [sx * 0.3 * s, -0.04 * s, 0.02 * s], scale: [0.16 * s, 0.07 * s, 0.05 * s], outline: false });
    } else {
      const col = spec.wings === 'bat' ? spec.skin : spec.accent;
      for (let k = 0; k < 3; k++)
        part(w, cone(3), col, { pos: [sx * (0.12 + k * 0.11) * s, 0.06 * s - k * 0.04 * s, 0], rot: [Math.PI / 2, 0, sx * (1.2 + k * 0.25)], scale: [0.1 * s, 0.32 * s, 0.02 * s] });
    }
  }
}

function crystals(root: THREE.Object3D, color: string | undefined, y: number, z: number, s = 1) {
  if (!color) return;
  const spots: V3[] = [[0, 0.12, -0.05], [-0.14, 0.05, -0.1], [0.14, 0.04, -0.1], [0.05, 0.0, -0.2]];
  spots.forEach(([x, yy, zz], i) =>
    part(root, octa(), color, { pos: [x * s, y + yy * s, z + zz * s], rot: [0.3 * i, 0.5 * i, 0.2], scale: [0.07 * s, (0.15 + (i % 2) * 0.05) * s, 0.07 * s], emissive: color }),
  );
}

// ── 몸체 타입별 ──
export interface ChibiRig {
  root: THREE.Group;
  body: THREE.Object3D;
  head: THREE.Object3D;
  armL?: THREE.Object3D;
  armR?: THREE.Object3D;
  height: number;
}

export function buildChibi(spec: ModelSpec): ChibiRig {
  const root = new THREE.Group();
  const body = new THREE.Group();
  root.add(body);
  let head: THREE.Object3D = body;
  let armL: THREE.Object3D | undefined;
  let armR: THREE.Object3D | undefined;
  let height = 1.1;
  const belly = spec.belly ?? '#fff6e0';

  switch (spec.body) {
    case 'bean':
    case 'golem': {
      const golem = spec.body === 'golem';
      const bw = golem ? 0.34 : 0.24;
      const hr = golem ? 0.27 : 0.31;
      if (spec.mount) {
        // 탈것(늑대)
        const mount = new THREE.Group();
        body.add(mount);
        part(mount, sphere(14), spec.mount, { pos: [0, 0.26, 0], scale: [0.26, 0.22, 0.38] });
        part(mount, sphere(14), spec.mount, { pos: [0, 0.38, 0.34], scale: 0.18 });
        for (const sx of [-1, 1]) {
          part(mount, cone(4), spec.mount, { pos: [sx * 0.09, 0.55, 0.32], scale: [0.05, 0.12, 0.04] });
          part(mount, sphere(6), '#1d1630', { pos: [sx * 0.07, 0.42, 0.5], scale: 0.025, outline: false });
          for (const fz of [-0.2, 0.2]) part(mount, capsule(), spec.mount, { pos: [sx * 0.15, 0.1, fz], scale: [0.06, 0.08, 0.06] });
        }
        part(mount, sphere(6), '#1d1630', { pos: [0, 0.36, 0.52], scale: 0.035, outline: false });
        body.position.y = 0;
        const rider = new THREE.Group();
        rider.position.set(0, 0.32, -0.02);
        rider.scale.setScalar(0.78);
        body.add(rider);
        const torso = part(rider, sphere(16), spec.skin, { pos: [0, 0.32, 0], scale: [bw, bw * 1.05, bw * 0.92] });
        part(torso, sphere(12), spec.accent, { pos: [0, -0.1, 0.1], scale: [1.02, 0.6, 0.95], outline: false });
        head = new THREE.Group();
        head.position.set(0, 0.32 + bw + hr * 0.78, 0.02);
        rider.add(head);
        part(head, sphere(18), spec.skin, { scale: [hr * 1.05, hr, hr] });
        armR = new THREE.Group();
        armR.position.set(bw * 0.95, 0.38, 0.05);
        rider.add(armR);
        part(armR, capsule(), spec.skin, { pos: [0, -0.06, 0], scale: [0.06, 0.06, 0.06] });
        height = 1.35;
        break;
      }
      // 발
      for (const sx of [-1, 1]) part(body, sphere(10), spec.accent, { pos: [sx * bw * 0.5, 0.05, 0.04], scale: [bw * 0.38, bw * 0.26, bw * 0.48] });
      // 몸통
      const torso = part(body, sphere(16), spec.skin, { pos: [0, 0.07 + bw * 1.05, 0], scale: [bw, bw * 1.1, bw * 0.92] });
      part(torso, sphere(12), belly, { pos: [0, -0.08, 0.62], scale: [0.62, 0.6, 0.42], outline: false });
      // 옷/벨트
      part(torso, cyl(14), spec.accent, { pos: [0, -0.32, 0], scale: [1.01, 0.28, 1.01], outline: false });
      // 팔
      const armY = 0.07 + bw * 1.35;
      armL = new THREE.Group();
      armL.position.set(-bw * 1.02, armY, 0.02);
      armR = new THREE.Group();
      armR.position.set(bw * 1.02, armY, 0.02);
      body.add(armL, armR);
      const armS = golem ? 0.12 : 0.07;
      part(armL, sphere(10), spec.skin, { pos: [0, -0.08, 0], scale: [armS, armS * 1.5, armS] });
      part(armR, sphere(10), spec.skin, { pos: [0, -0.08, 0], scale: [armS, armS * 1.5, armS] });
      // 머리
      head = new THREE.Group();
      head.position.set(0, 0.07 + bw * 2.05 + hr * 0.72, 0.02);
      body.add(head);
      part(head, sphere(20), spec.skin, { scale: [hr * 1.06, hr, hr * 0.98] });
      height = head.position.y + hr + 0.1;
      tail(body, spec, 0.2, -bw * 0.8);
      wings(body, spec, armY + 0.05, -bw * 0.6);
      crystals(body, spec.crystals, armY + 0.02, -bw * 0.75);
      if (spec.shell) part(body, sphere(14), spec.accent, { pos: [0, armY - 0.05, -bw * 0.55], scale: [bw * 0.95, bw * 1.05, bw * 0.6] });
      break;
    }
    case 'blob': {
      const r = 0.42;
      part(body, sphere(22), spec.skin, { pos: [0, r * 0.78, 0], scale: [r, r * 0.82, r * 0.95] });
      part(body, sphere(12), spec.accent, { pos: [-r * 0.35, r * 1.25, r * 0.4], scale: [r * 0.16, r * 0.09, r * 0.08], outline: false });
      if (spec.hood) {
        // 유령 꼬리
        for (let i = 0; i < 3; i++) part(body, cone(8), spec.skin, { pos: [(i - 1) * r * 0.45, r * 0.12, -r * 0.1], rot: [Math.PI, 0, 0], scale: [r * 0.22, r * 0.35, r * 0.22] });
      }
      head = new THREE.Group();
      head.position.set(0, r * 0.82, 0);
      body.add(head);
      face(head, spec, r * 0.62, 0.02, r * 0.42);
      headwear(head, { ...spec, hood: undefined, bandage: undefined }, r * 0.82);
      armL = undefined;
      height = r * 1.75 + 0.15;
      return { root, body, head, armL, armR, height };
    }
    case 'quad': {
      const L = 0.36;
      const torso = part(body, sphere(16), spec.skin, { pos: [0, 0.3, -0.05], scale: [L * 0.72, L * 0.62, L] });
      part(torso, sphere(12), belly, { pos: [0, -0.35, 0.1], scale: [0.8, 0.5, 0.9], outline: false });
      for (const sx of [-1, 1]) for (const fz of [-0.22, 0.14]) part(body, capsule(), spec.skin, { pos: [sx * L * 0.55, 0.1, fz], scale: [0.07, 0.07, 0.07] });
      head = new THREE.Group();
      head.position.set(0, 0.52, 0.32);
      body.add(head);
      const hr = 0.26;
      part(head, sphere(18), spec.skin, { scale: [hr * 1.05, hr * 0.92, hr] });
      // 주둥이
      part(head, sphere(12), spec.skin, { pos: [0, -hr * 0.35, hr * 0.7], scale: [hr * 0.62, hr * 0.38, hr * 0.55] });
      tail(body, spec, 0.3, -L * 0.85, 1.2);
      wings(body, spec, 0.52, -0.05, 1.3);
      crystals(body, spec.crystals, 0.5, 0.02, 1.2);
      if (spec.shell) {
        const sh = part(body, sphere(16), spec.accent, { pos: [0, 0.42, -0.06], scale: [L * 0.88, L * 0.62, L * 1.08] });
        for (let i = 0; i < 4; i++) part(sh, cyl(6), '#a8885a', { pos: [(i % 2 ? 0.35 : -0.35), 0.75, i < 2 ? 0.3 : -0.3], rot: [0.4 * (i < 2 ? 1 : -1), 0, 0], scale: [0.25, 0.05, 0.25], outline: false });
      }
      height = 0.95;
      break;
    }
    case 'serpent': {
      const n = spec.heads ?? 1;
      // 똬리
      for (let i = 0; i < 3; i++) part(body, torus(), spec.skin, { pos: [0, 0.08 + i * 0.11, 0], rot: [Math.PI / 2, 0, i], scale: [0.3 - i * 0.06, 0.3 - i * 0.06, 0.9] });
      part(body, sphere(14), spec.skin, { pos: [0, 0.12, 0], scale: [0.28, 0.12, 0.28] });
      const heads: THREE.Object3D[] = [];
      for (let k = 0; k < n; k++) {
        const ang = n === 1 ? 0 : (k - (n - 1) / 2) * 0.75;
        const neck = new THREE.Group();
        neck.position.set(Math.sin(ang) * 0.16, 0.35, 0.02);
        neck.rotation.z = -ang * 0.9;
        body.add(neck);
        part(neck, capsule(), spec.skin, { pos: [0, 0.12, 0], scale: [0.08, 0.16, 0.08] });
        const h = new THREE.Group();
        h.position.set(0, 0.36 + (k === (n - 1) / 2 ? 0.06 : 0), 0.05);
        neck.add(h);
        const hs = n > 1 ? 0.8 : 1;
        h.scale.setScalar(hs);
        h.rotation.z = ang * 0.6;
        part(h, sphere(16), spec.skin, { scale: [0.2, 0.17, 0.2] });
        part(h, sphere(10), spec.accent, { pos: [0, -0.08, 0.1], scale: [0.09, 0.035, 0.08], outline: false });
        face(h, spec, 0.19, 0.02, 0);
        heads.push(h);
      }
      head = heads[Math.floor(n / 2)];
      return { root, body, head, height: 0.95 };
    }
    case 'bird': {
      const r = 0.27;
      const torso = part(body, sphere(18), spec.skin, { pos: [0, 0.38, 0], scale: [r, r * 1.05, r] });
      part(torso, sphere(12), spec.accent, { pos: [0, -0.15, 0.6], scale: [0.62, 0.6, 0.4], outline: false });
      for (const sx of [-1, 1]) part(body, cone(4), '#f0a040', { pos: [sx * 0.08, 0.06, 0.04], rot: [Math.PI, 0, 0], scale: [0.04, 0.14, 0.04] });
      head = new THREE.Group();
      head.position.set(0, 0.62, 0.04);
      body.add(head);
      part(head, sphere(16), spec.skin, { scale: [0.2, 0.19, 0.19] });
      part(head, cone(6), '#f6b740', { pos: [0, -0.04, 0.2], rot: [Math.PI / 2, 0, 0], scale: [0.05, 0.1, 0.04] });
      ears(head, spec, 0.2);
      face(head, spec, 0.2);
      wings(body, spec, 0.42, -0.02, 1.4);
      body.position.y = spec.wings === 'bat' ? 0.25 : 0;
      return { root, body, head, height: 1.05 };
    }
    case 'spider': {
      const torso = part(body, sphere(16), spec.skin, { pos: [0, 0.3, -0.12], scale: [0.27, 0.22, 0.3] });
      part(torso, sphere(8), spec.accent, { pos: [0, 0.7, -0.2], scale: [0.3, 0.2, 0.3], outline: false });
      for (const sx of [-1, 1])
        for (let i = 0; i < (spec.tail === 'stinger' ? 3 : 4); i++) {
          const leg = new THREE.Group();
          leg.position.set(sx * 0.18, 0.28, 0.05 - i * 0.1);
          leg.rotation.set(0, sx * (0.6 - i * 0.35), sx * -0.9);
          body.add(leg);
          part(leg, capsule(), spec.skin, { pos: [0, -0.16, 0], scale: [0.035, 0.14, 0.035] });
        }
      if (spec.tail === 'stinger') {
        for (const sx of [-1, 1]) part(body, sphere(10), spec.accent, { pos: [sx * 0.2, 0.28, 0.32], scale: [0.09, 0.06, 0.12] });
        tail(body, spec, 0.36, -0.32, 1.1);
      }
      head = new THREE.Group();
      head.position.set(0, 0.36, 0.17);
      body.add(head);
      part(head, sphere(16), spec.skin, { scale: [0.21, 0.19, 0.18] });
      face(head, spec, 0.2, 0.03, 0);
      return { root, body, head, height: 0.85 };
    }
    case 'bot': {
      const torso = part(body, capsule(), spec.skin, { pos: [0, 0.55, 0], scale: [0.3, 0.16, 0.27] });
      part(torso, box(), '#2a2340', { pos: [0, 0.35, 0.78], scale: [1.2, 1.1, 0.3], outline: false });
      for (const sx of [-1, 1]) {
        part(body, sphere(10), '#7ff6ff', { pos: [sx * 0.11, 0.62, 0.26], scale: [0.05, 0.07, 0.02], outline: false, emissive: '#3fe0ff' });
        part(body, sphere(10), spec.accent, { pos: [sx * 0.34, 0.52, 0], scale: 0.08 });
      }
      part(body, sphere(8), '#ff9bb5', { pos: [0, 0.5, 0.27], scale: [0.05, 0.025, 0.02], outline: false });
      part(body, cyl(6), '#c8c2e0', { pos: [0, 0.98, 0], scale: [0.015, 0.16, 0.015], outline: false });
      part(body, sphere(10), spec.accent, { pos: [0, 1.08, 0], scale: 0.06, emissive: spec.accent });
      part(body, cyl(14), '#c8c2e0', { pos: [0, 0.16, 0], scale: [0.16, 0.06, 0.16] });
      part(body, octa(), '#ffd35c', { pos: [0, 0.66, -0.3], scale: [0.08, 0.12, 0.04], emissive: '#ffb21e' });
      return { root, body, head: body, height: 1.2 };
    }
  }

  face(head, spec, spec.body === 'golem' ? 0.27 : spec.body === 'quad' ? 0.26 : 0.31);
  ears(head, spec, spec.body === 'golem' ? 0.27 : 0.31);
  headwear(head, spec, spec.body === 'golem' ? 0.27 : spec.body === 'quad' ? 0.26 : 0.31);
  if (spec.bandage && spec.body !== 'quad') {
    for (let i = 0; i < 3; i++) part(body, torus(), '#fffaf0', { pos: [0, 0.2 + i * 0.13, 0], rot: [Math.PI / 2 + (i - 1) * 0.2, 0, 0], scale: [0.25, 0.25, 0.8], outline: false });
  }
  if (spec.weapon) {
    if (spec.weapon === 'shield' && armL) weapon(armL, 'shield');
    else if (armR) {
      const hand = new THREE.Group();
      hand.position.set(0.02, -0.14, 0.06);
      hand.rotation.x = 0.5;
      armR.add(hand);
      weapon(hand, spec.weapon);
    }
  }
  return { root, body, head, armL, armR, height };
}

/** 플레이어 아바타 '가이드 봇' (리틀 레전드 역할) */
export function buildGuideBot(color = '#ff5fa2'): ChibiRig {
  return buildChibi({ body: 'bot', skin: '#f4f1ff', accent: color, eyes: 'glow' });
}

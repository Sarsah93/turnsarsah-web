// 3D 좌표에 붙는 DOM 오버레이 (체력바·별·피해 숫자)
// React 재렌더 없이 매 프레임 transform만 갱신한다.
import { useEffect, useRef } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import * as THREE from 'three';
import { overlayRegistry } from './uiState';

const root = typeof document !== 'undefined' ? document.createElement('div') : (null as unknown as HTMLDivElement);
if (root) root.className = 'overlay-root';

export function OverlayRoot() {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    ref.current?.appendChild(root);
    return () => {
      root.remove();
    };
  }, []);
  return <div ref={ref} className="overlay-host" />;
}

export function addOverlay(key: string, className: string, html = ''): HTMLDivElement {
  const el = document.createElement('div');
  el.className = className;
  el.innerHTML = html;
  root.appendChild(el);
  overlayRegistry.set(key, { el, pos: { x: 0, y: -999, z: 0 }, visible: true });
  return el;
}

export function removeOverlay(key: string) {
  const e = overlayRegistry.get(key);
  e?.el.remove();
  overlayRegistry.delete(key);
}

// ── 떠오르는 숫자 ──
interface Floater {
  el: HTMLDivElement;
  pos: THREE.Vector3;
  t: number;
  life: number;
  drift: number;
}
const floaters: Floater[] = [];

export function spawnFloater(text: string, pos: [number, number, number], cls: string, life = 0.9) {
  if (floaters.length > 60) {
    const old = floaters.shift();
    old?.el.remove();
  }
  const el = document.createElement('div');
  el.className = `floater ${cls}`;
  el.textContent = text;
  root.appendChild(el);
  floaters.push({ el, pos: new THREE.Vector3(...pos), t: 0, life, drift: (Math.random() - 0.5) * 30 });
}

const v = new THREE.Vector3();
export function OverlaySync() {
  const { camera, size } = useThree();
  useFrame((_, dt) => {
    for (const e of overlayRegistry.values()) {
      if (!e.visible) {
        e.el.style.display = 'none';
        continue;
      }
      v.set(e.pos.x, e.pos.y, e.pos.z).project(camera);
      const x = (v.x * 0.5 + 0.5) * size.width;
      const y = (-v.y * 0.5 + 0.5) * size.height;
      e.el.style.display = '';
      e.el.style.transform = `translate(${x.toFixed(1)}px, ${y.toFixed(1)}px) translate(-50%, -100%)`;
    }
    for (let i = floaters.length - 1; i >= 0; i--) {
      const f = floaters[i];
      f.t += dt;
      const k = f.t / f.life;
      if (k >= 1) {
        f.el.remove();
        floaters.splice(i, 1);
        continue;
      }
      v.copy(f.pos).project(camera);
      const x = (v.x * 0.5 + 0.5) * size.width + f.drift * k;
      const y = (-v.y * 0.5 + 0.5) * size.height - 46 * Math.sqrt(k);
      const sc = k < 0.15 ? 0.6 + k * 4 : 1.2 - k * 0.3;
      f.el.style.transform = `translate(${x.toFixed(1)}px, ${y.toFixed(1)}px) translate(-50%, -50%) scale(${sc.toFixed(2)})`;
      f.el.style.opacity = String(k > 0.7 ? (1 - k) / 0.3 : 1);
    }
  });
  return null;
}

export function clearFloaters() {
  floaters.splice(0).forEach((f) => f.el.remove());
}

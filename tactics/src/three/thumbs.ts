// 상점/패널용 유닛 초상화: 오프스크린 렌더 → dataURL 캐시
import * as THREE from 'three';
import { UNIT_MAP } from '../game/data/units';
import { buildChibi } from './chibi';

let renderer: THREE.WebGLRenderer | null = null;
let scene: THREE.Scene | null = null;
let camera: THREE.PerspectiveCamera | null = null;
const cache = new Map<string, string>();

function setup() {
  if (renderer) return;
  renderer = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true });
  renderer.setSize(256, 256);
  renderer.setPixelRatio(1);
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  scene = new THREE.Scene();
  scene.add(new THREE.HemisphereLight('#fff4fb', '#c8b8e8', 1.6));
  const d = new THREE.DirectionalLight('#ffffff', 1.5);
  d.position.set(2, 3, 4);
  scene.add(d);
  camera = new THREE.PerspectiveCamera(30, 1, 0.1, 50);
}

export function getThumb(defId: string): string {
  const hit = cache.get(defId);
  if (hit) return hit;
  const def = UNIT_MAP[defId];
  if (!def) return '';
  try {
    setup();
    const rig = buildChibi(def.model);
    const root = rig.root;
    root.rotation.y = -0.35;
    scene!.add(root);
    const h = rig.height;
    camera!.position.set(0, h * 0.62, 2.55 + h * 0.45);
    camera!.lookAt(0, h * 0.5, 0);
    renderer!.render(scene!, camera!);
    const url = renderer!.domElement.toDataURL('image/png');
    scene!.remove(root);
    cache.set(defId, url);
    return url;
  } catch {
    return '';
  }
}

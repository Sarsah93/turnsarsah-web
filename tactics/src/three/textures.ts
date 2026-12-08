// 캔버스로 그리는 텍스처 (외부 폰트/이미지 없이)
import * as THREE from 'three';
import { SUIT_COLOR, SUIT_GLYPH, rankLabel } from '../game/data/units';

const cache = new Map<string, THREE.CanvasTexture>();

/** 유닛 발밑에 떠 있는 미니 트럼프 카드 */
export function cardTexture(rank: number, suit: string): THREE.CanvasTexture {
  const key = `card${rank}${suit}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const c = document.createElement('canvas');
  c.width = 96;
  c.height = 128;
  const g = c.getContext('2d')!;
  const r = 16;
  g.fillStyle = suit === 'W' ? '#2a2340' : '#fffdf8';
  g.beginPath();
  g.roundRect(4, 4, 88, 120, r);
  g.fill();
  g.lineWidth = 6;
  g.strokeStyle = SUIT_COLOR[suit];
  g.stroke();
  g.fillStyle = suit === 'W' ? '#ffd35c' : SUIT_COLOR[suit];
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.font = '700 46px Jua, sans-serif';
  g.fillText(suit === 'W' ? 'JK' : rankLabel(rank), 48, 44);
  g.font = '700 44px sans-serif';
  g.fillText(SUIT_GLYPH[suit], 48, 92);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  cache.set(key, t);
  return t;
}

/** 부드러운 원형 그림자/광원 텍스처 */
export function radialTexture(inner = 'rgba(0,0,0,0.45)', outer = 'rgba(0,0,0,0)'): THREE.CanvasTexture {
  const key = `rad${inner}${outer}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const c = document.createElement('canvas');
  c.width = c.height = 128;
  const g = c.getContext('2d')!;
  const grd = g.createRadialGradient(64, 64, 4, 64, 64, 62);
  grd.addColorStop(0, inner);
  grd.addColorStop(1, outer);
  g.fillStyle = grd;
  g.fillRect(0, 0, 128, 128);
  const t = new THREE.CanvasTexture(c);
  cache.set(key, t);
  return t;
}

/** 하늘에 떠다니는 큰 카드 */
export function bigCardTexture(rank: number, suit: string): THREE.CanvasTexture {
  const key = `big${rank}${suit}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const c = document.createElement('canvas');
  c.width = 192;
  c.height = 256;
  const g = c.getContext('2d')!;
  g.fillStyle = 'rgba(255,255,255,0.92)';
  g.beginPath();
  g.roundRect(6, 6, 180, 244, 26);
  g.fill();
  g.strokeStyle = SUIT_COLOR[suit];
  g.globalAlpha = 0.7;
  g.lineWidth = 6;
  g.stroke();
  g.globalAlpha = 1;
  g.fillStyle = SUIT_COLOR[suit];
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.font = '700 64px Jua, sans-serif';
  g.fillText(rankLabel(rank), 96, 80);
  g.font = '700 84px sans-serif';
  g.fillText(SUIT_GLYPH[suit], 96, 176);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  cache.set(key, t);
  return t;
}

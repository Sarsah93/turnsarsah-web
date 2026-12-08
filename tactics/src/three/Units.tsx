// 유닛 렌더링: 준비 단계(드래그 가능) / 전투 단계(시뮬레이션 상태 반영)
import { useEffect, useMemo, useRef } from 'react';
import { useFrame, type ThreeEvent } from '@react-three/fiber';
import * as THREE from 'three';
import type { UnitInst } from '../game/types';
import { UNIT_MAP, SUIT_COLOR } from '../game/data/units';
import { ITEM_MAP } from '../game/data/meta';
import { HAND_BONUS } from '../game/data/hands';
import { useGame } from '../game/state/store';
import { cellToWorld } from '../game/sim/hex';
import { fighterWorld, step, TICK, type CombatState, type Fighter } from '../game/sim/combat';
import { buildChibi, type ChibiRig } from './chibi';
import { cardTexture, radialTexture } from './textures';
import { slotWorld } from './Board';
import { useUI, type Slot, overlayRegistry } from './uiState';
import { addOverlay, removeOverlay, spawnFloater } from './overlay';
import { fx } from './Fx';

const STAR_SCALE = [1, 1.2, 1.37, 1.56];
const shadowTex = () => radialTexture('rgba(40,20,60,0.35)', 'rgba(40,20,60,0)');

function useRig(defId: string) {
  return useMemo<ChibiRig>(() => buildChibi(UNIT_MAP[defId].model), [defId]);
}

function starsHtml(star: number) {
  return `<span class="stars s${star}">${'★'.repeat(star)}</span>`;
}

function itemsHtml(items: string[]) {
  return items.length ? `<span class="uitems">${items.map((i) => ITEM_MAP[i]?.icon ?? '').join('')}</span>` : '';
}

/** 발밑 카드 + 그림자 + 족보 링 */
function Base({ defId, scoringColor }: { defId: string; scoringColor?: string | null }) {
  const d = UNIT_MAP[defId];
  const ringRef = useRef<THREE.Mesh>(null);
  useFrame(({ clock }) => {
    if (ringRef.current) {
      ringRef.current.rotation.z = clock.elapsedTime * 0.8;
      const m = ringRef.current.material as THREE.MeshBasicMaterial;
      m.opacity = 0.55 + Math.sin(clock.elapsedTime * 4) * 0.25;
    }
  });
  return (
    <group>
      <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.15, 0]}>
        <planeGeometry args={[1.1, 1.1]} />
        <meshBasicMaterial map={shadowTex()} transparent depthWrite={false} />
      </mesh>
      {scoringColor && (
        <mesh ref={ringRef} rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.16, 0]}>
          <ringGeometry args={[0.42, 0.52, 6]} />
          <meshBasicMaterial color={scoringColor} transparent depthWrite={false} />
        </mesh>
      )}
      <mesh position={[0.36, 0.34, 0.32]} rotation={[-0.75, 0, 0]}>
        <planeGeometry args={[0.24, 0.32]} />
        <meshBasicMaterial map={cardTexture(d.rank, d.suit)} transparent />
      </mesh>
    </group>
  );
}

// ───────────────────────── 준비 단계 유닛 ─────────────────────────
export function PlannedUnit({ unit, slot, scoringColor, interactive = true }: { unit: UnitInst; slot: Slot; scoringColor?: string | null; interactive?: boolean }) {
  const rig = useRig(unit.defId);
  const group = useRef<THREE.Group>(null);
  const d = UNIT_MAP[unit.defId];
  const setDrag = useUI((s) => s.setDrag);
  const select = useGame((s) => s.select);
  const key = `p-${unit.uid}`;
  const phase = useGame((s) => s.phase);

  useEffect(() => {
    const el = addOverlay(key, 'ubar planning');
    el.innerHTML = starsHtml(unit.star) + itemsHtml(unit.items);
    return () => removeOverlay(key);
  }, [key, unit.star, unit.items]);

  const [tx, tz] = slotWorld(slot);
  const scale = (d.model.scale ?? 1) * STAR_SCALE[unit.star] * (slot.kind === 'bench' ? 0.86 : 1);
  const seed = useMemo(() => Math.random() * 10, []);

  useFrame(({ clock }, dt) => {
    const g = group.current;
    if (!g) return;
    const ui = useUI.getState();
    const dragging = ui.dragUid === unit.uid && ui.dragPos;
    const gx = dragging ? ui.dragPos![0] : tx;
    const gz = dragging ? ui.dragPos![1] : tz;
    const gy = dragging ? 0.55 : 0.12;
    const k = 1 - Math.exp(-dt * 14);
    g.position.x += (gx - g.position.x) * k;
    g.position.z += (gz - g.position.z) * k;
    g.position.y += (gy - g.position.y) * k;
    const t = clock.elapsedTime + seed;
    rig.body.position.y = Math.abs(Math.sin(t * 2.2)) * 0.03;
    rig.body.scale.set(1 + Math.sin(t * 4.4) * 0.015, 1 - Math.sin(t * 4.4) * 0.015, 1);
    if (rig.armL) rig.armL.rotation.z = Math.sin(t * 2.2) * 0.12;
    if (rig.armR) rig.armR.rotation.z = -Math.sin(t * 2.2) * 0.12;
    // 준비 단계에서는 카메라(플레이어)를 바라본다 — 귀여운 얼굴이 보이도록
    rig.root.rotation.y = Math.sin(t * 0.7) * 0.18 + (dragging ? Math.sin(t * 9) * 0.2 : 0);
    const e = overlayRegistry.get(key);
    if (e) {
      e.pos.x = g.position.x;
      e.pos.y = g.position.y + rig.height * scale + 0.12;
      e.pos.z = g.position.z;
      e.visible = !dragging;
    }
  });

  const onDown = (e: ThreeEvent<PointerEvent>) => {
    if (!interactive) return;
    e.stopPropagation();
    if (phase === 'combat' && slot.kind === 'board') {
      select(unit.uid);
      return;
    }
    setDrag(unit.uid);
    select(unit.uid);
  };

  return (
    <group ref={group} position={[tx, 0.12, tz]} onPointerDown={onDown} onPointerOver={() => useUI.getState().setHoverUid(unit.uid)} onPointerOut={() => useUI.getState().setHoverUid(null)}>
      <Base defId={unit.defId} scoringColor={scoringColor} />
      <primitive object={rig.root} scale={scale} />
    </group>
  );
}

// ───────────────────────── 전투 유닛 ─────────────────────────
export function CombatUnit({ f, combat }: { f: Fighter; combat: CombatState }) {
  const rig = useRig(f.defId);
  const group = useRef<THREE.Group>(null);
  const rot = useRef<THREE.Group>(null);
  const inner = useRef<THREE.Group>(null);
  const d = UNIT_MAP[f.defId];
  const key = `f-${f.id}`;
  const deathT = useRef(0);
  const hand = combat.hands[f.team];
  const scoringColor = f.scoring && hand.scoring.length >= 2 ? HAND_BONUS[hand.type].color : null;

  useEffect(() => {
    const el = addOverlay(key, `ubar combat ${f.team === 0 ? 'ally' : 'enemy'}${f.isBoss ? ' boss' : ''}`);
    el.innerHTML = `${starsHtml(f.star)}<div class="hp"><i class="shield"></i><b></b></div><div class="mp"><b></b></div>`;
    return () => removeOverlay(key);
  }, [key, f.star, f.team, f.isBoss]);

  const scale = (d.model.scale ?? 1) * STAR_SCALE[f.star] * (f.isBoss ? 1.55 : 1);
  const seed = useMemo(() => Math.random() * 10, []);

  useFrame(({ clock }, dt) => {
    const g = group.current;
    if (!g || !inner.current || !rot.current) return;
    const [x, z] = fighterWorld(f);
    g.position.set(x, 0.12, z);
    const t = clock.elapsedTime + seed;
    // 대상 바라보기
    const tgt = f.target != null ? combat.fighters.find((o) => o.id === f.target) : null;
    let face = f.team === 0 ? Math.PI : 0;
    if (tgt && tgt.alive) {
      const [tx, tz] = fighterWorld(tgt);
      face = Math.atan2(tx - x, tz - z);
    }
    const r = rot.current;
    r.rotation.y += (((face - r.rotation.y + Math.PI * 3) % (Math.PI * 2)) - Math.PI) * Math.min(1, dt * 10);
    // 애니메이션
    const moving = f.moveT < 1;
    const atk = f.attackAnim / 0.3;
    const lunge = atk > 0 ? Math.sin(atk * Math.PI) * (f.range > 1 ? 0.05 : 0.28) : 0;
    inner.current.position.z = lunge;
    inner.current.position.y = moving ? Math.abs(Math.sin(t * 14)) * 0.12 : Math.abs(Math.sin(t * 3)) * 0.02;
    const squash = f.hitFlash > 0 ? 0.12 : 0;
    const cast = f.castFlash > 0 ? Math.sin((f.castFlash / 0.6) * Math.PI) : 0;
    inner.current.scale.set(scale * (1 + squash), scale * (1 - squash + cast * 0.18), scale * (1 + squash));
    inner.current.rotation.y = cast * Math.PI * 2 * (f.castFlash / 0.6);
    if (rig.armR) rig.armR.rotation.x = atk > 0 ? -Math.sin(atk * Math.PI) * 2 : Math.sin(t * 3) * 0.1;
    rig.root.traverse((o) => {
      if (o.userData.wing) o.rotation.z = o.userData.wing * (-0.35 + Math.sin(t * 12) * 0.35);
    });
    // 사망
    if (!f.alive) {
      deathT.current += dt;
      const k = Math.min(1, deathT.current / 0.45);
      inner.current.scale.setScalar(scale * (1 - k));
      inner.current.position.y = k * 0.6;
      g.visible = k < 1;
    } else {
      deathT.current = 0;
      g.visible = true;
    }
    const e = overlayRegistry.get(key);
    if (e) {
      e.pos.x = x;
      e.pos.y = rig.height * scale + 0.22 + inner.current.position.y;
      e.pos.z = z;
      e.visible = f.alive;
      const hp = e.el.querySelector('.hp b') as HTMLElement;
      const mp = e.el.querySelector('.mp b') as HTMLElement;
      const sh = e.el.querySelector('.hp .shield') as HTMLElement;
      if (hp) hp.style.width = `${Math.max(0, (f.hp / f.maxHp) * 100)}%`;
      if (mp) mp.style.width = `${(f.mana / f.maxMana) * 100}%`;
      if (sh) sh.style.width = `${Math.min(100, (f.shield / f.maxHp) * 100)}%`;
      e.el.classList.toggle('stunned', f.statuses.some((s) => s.kind === 'stun'));
    }
  });

  return (
    <group ref={group}>
      <Base defId={f.defId} scoringColor={scoringColor} />
      <group ref={rot} rotation={[0, f.team === 0 ? Math.PI : 0, 0]}>
        <group ref={inner}>
          <primitive object={rig.root} />
        </group>
      </group>
    </group>
  );
}

// ───────────────────────── 전투 진행기 ─────────────────────────
export function CombatDriver() {
  const acc = useRef(0);
  const lastEvt = useRef(0);
  const combatRef = useRef<CombatState | null>(null);
  useFrame((_, rawDt) => {
    const s = useGame.getState();
    const c = s.combat;
    if (!c) {
      combatRef.current = null;
      return;
    }
    if (combatRef.current !== c) {
      combatRef.current = c;
      lastEvt.current = 0;
      acc.current = -0.6; // 시작 전 잠깐 대기 (족보 배너)
    }
    if (s.freeze) return;
    const dt = Math.min(rawDt, 0.1);
    if (!c.over) {
      acc.current += dt * s.speed;
      let n = 0;
      while (acc.current >= TICK && n++ < 12 && !c.over) {
        step(c);
        acc.current -= TICK;
      }
    }
    // 이벤트 → 이펙트
    const evs = c.events;
    for (let i = lastEvt.current; i < evs.length; i++) {
      const ev = evs[i];
      const find = (id: number) => c.fighters.find((f) => f.id === id);
      const posOf = (f: Fighter, y = 0.7): [number, number, number] => {
        const [x, z] = fighterWorld(f);
        return [x, y, z];
      };
      if (ev.type === 'dmg') {
        const f = find(ev.dst);
        if (!f || ev.amount < 1) continue;
        if (ev.dot && ev.amount < 8) continue;
        spawnFloater(String(ev.amount), posOf(f, 1.1), `${ev.crit ? 'crit' : ''} ${ev.magic ? 'magic' : ''} ${ev.dot ? 'dot' : ''} ${f.team === 0 ? 'on-ally' : ''}`);
      } else if (ev.type === 'heal') {
        const f = find(ev.dst);
        if (f) spawnFloater(`+${ev.amount}`, posOf(f, 1.2), 'heal');
      } else if (ev.type === 'miss') {
        const f = find(ev.dst);
        if (f) spawnFloater('회피!', posOf(f, 1.2), 'miss');
      } else if (ev.type === 'attack' && ev.ranged) {
        const a = find(ev.src);
        const b = find(ev.dst);
        if (a && b) fx.projectile(posOf(a, 0.65), posOf(b, 0.6), SUIT_COLOR[UNIT_MAP[a.defId].suit] ?? '#fff');
      } else if (ev.type === 'cast') {
        const a = find(ev.src);
        if (!a) continue;
        const col = SUIT_COLOR[UNIT_MAP[a.defId].suit] ?? '#c157ff';
        fx.ring(posOf(a, 0.2), 0.9, col);
        spawnFloater(ev.name, posOf(a, 1.6), 'skill', 1.1);
        const b = ev.dst != null ? find(ev.dst) : null;
        if (b && ev.radius > 0) fx.ring(posOf(b, 0.2), 0.6 + ev.radius * 0.95, col);
        if (b && (ev.kind === 'bolt' || ev.kind === 'dot' || ev.kind === 'stun')) fx.projectile(posOf(a, 0.8), posOf(b, 0.6), col, 0.22);
      } else if (ev.type === 'death') {
        const f = find(ev.dst);
        if (f) fx.poof(posOf(f, 0.4), f.team === 0 ? '#ffb8d8' : '#c8b8ff');
      } else if (ev.type === 'revive') {
        const f = find(ev.dst);
        if (f) {
          fx.ring(posOf(f, 0.2), 1.1, '#7ff6ff');
          spawnFloater('위상전이!', posOf(f, 1.6), 'skill');
        }
      } else if (ev.type === 'gold') {
        const f = find(ev.src);
        if (f) spawnFloater('+1🪙', posOf(f, 1.5), 'gold');
      }
    }
    lastEvt.current = evs.length;

    if (c.over && s.combatEndAt == null) {
      const win = c.winner === 0;
      useGame.setState({ combatEndAt: performance.now() + 2600 });
      s.showBanner({ title: win ? '승리!' : c.winner === 1 ? '패배…' : '무승부', sub: win ? '노드 정화 성공' : '코어 안정도가 흔들립니다', kind: 'result', color: win ? '#3fbf7f' : '#e2475f' }, 2.4);
    }
    if (s.combatEndAt != null && performance.now() > s.combatEndAt) {
      useGame.setState({ combatEndAt: null });
      s.endCombat();
    }
  });
  return null;
}

/** 상대 진영 미리보기(전투 전) — 보스 라운드 연출용 */
export function EnemyPreview({ placed }: { placed: { unit: UnitInst; hex: { c: number; r: number } }[] }) {
  return (
    <group>
      {placed.map((p, i) => (
        <StaticUnit key={p.unit.uid + i} defId={p.unit.defId} star={p.unit.star} C={6 - p.hex.c} R={3 - p.hex.r} boss={i === 0 && useGame.getState().info.kind === 'boss'} />
      ))}
    </group>
  );
}

export function StaticUnit({ defId, star, C, R, boss = false, facing = 0, pos }: { defId: string; star: number; C?: number; R?: number; boss?: boolean; facing?: number; pos?: [number, number, number] }) {
  const rig = useRig(defId);
  const d = UNIT_MAP[defId];
  const ref = useRef<THREE.Group>(null);
  const seed = useMemo(() => Math.random() * 10, []);
  const [x, z] = pos ? [pos[0], pos[2]] : cellToWorld(C ?? 0, R ?? 0);
  const scale = (d.model.scale ?? 1) * STAR_SCALE[star] * (boss ? 1.55 : 1);
  useFrame(({ clock }) => {
    const t = clock.elapsedTime + seed;
    rig.body.position.y = Math.abs(Math.sin(t * 2.2)) * 0.035;
    if (rig.armR) rig.armR.rotation.z = -Math.sin(t * 2.2) * 0.15;
    if (ref.current) ref.current.rotation.y = facing + Math.sin(t * 0.6) * 0.15;
  });
  return (
    <group position={[x, pos ? pos[1] : 0.12, z]}>
      <Base defId={defId} />
      <group ref={ref}>
        <primitive object={rig.root} scale={scale} />
      </group>
    </group>
  );
}

// 인게임 HUD (DOM)
import { useEffect, useMemo, useState } from 'react';
import { useShallow } from 'zustand/react/shallow';
import { useGame, computeMyHand, sellValue, findUnit, type PlayerState } from '../game/state/store';
import { UNIT_MAP, SUIT_COLOR, SUIT_GLYPH, COST_COLOR, rankLabel } from '../game/data/units';
import { TRAIT_MAP } from '../game/data/traits';
import { HAND_BONUS } from '../game/data/hands';
import { AUG_MAP, ITEM_MAP, SECTOR_INFO, XP_TO_NEXT, REROLL_COST, XP_COST, roundsInStage, roundInfo, MAX_LEVEL } from '../game/data/meta';
import { computeTraits } from '../game/sim/synergy';
import { getThumb } from '../three/thumbs';
import { useUI } from '../three/uiState';
import type { HandResult, Sector } from '../game/types';

export function Thumb({ defId, size = 64 }: { defId: string; size?: number }) {
  const url = useMemo(() => getThumb(defId), [defId]);
  return url ? <img className="thumb" src={url} width={size} height={size} alt="" draggable={false} /> : <div style={{ width: size, height: size }} />;
}

export function MiniCard({ rank, suit, wild = false, small = false }: { rank: number; suit: string; wild?: boolean; small?: boolean }) {
  return (
    <span className={`mini-card ${small ? 'small' : ''} ${wild ? 'wild' : ''}`} style={{ color: SUIT_COLOR[suit], borderColor: SUIT_COLOR[suit] }}>
      <b>{suit === 'W' ? 'JK' : rankLabel(rank)}</b>
      <i>{SUIT_GLYPH[suit]}</i>
    </span>
  );
}

// ───────────── 라운드 트래커 ─────────────
function RoundTracker() {
  const { stage, round, phase, timer } = useGame(useShallow((s) => ({ stage: s.stage, round: s.round, phase: s.phase, timer: s.timer })));
  const n = roundsInStage(stage);
  const icon = (k: string) => (k === 'pvp' ? '⚔️' : k === 'creep' ? '🐾' : k === 'boss' ? '👑' : '🎁');
  const total = stage === 1 ? 20 : 30;
  const label = phase === 'planning' ? '준비' : phase === 'combat' ? '전투' : phase === 'augment' ? '증강 선택' : phase === 'draft' ? '드래프트' : '';
  return (
    <div className="round-tracker">
      <div className="stage-chip">
        {stage}-{round}
      </div>
      <div className="pips">
        {Array.from({ length: n }, (_, i) => {
          const info = roundInfo(stage, i + 1);
          return (
            <span key={i} className={`pip ${i + 1 < round ? 'done' : i + 1 === round ? 'now' : ''} ${info.kind}`}>
              {icon(info.kind)}
            </span>
          );
        })}
      </div>
      <div className="phase">
        <span>{label}</span>
        {phase === 'planning' && (
          <div className="timer">
            <i style={{ width: `${(timer / total) * 100}%` }} />
            <em>{Math.ceil(timer)}</em>
          </div>
        )}
      </div>
    </div>
  );
}

// ───────────── 시너지 패널 ─────────────
function TraitPanel({ me }: { me: PlayerState }) {
  const traits = useMemo(() => computeTraits(me.board), [me.board]);
  const setHover = useGame((s) => s.setHoverTrait);
  const hover = useGame((s) => s.hoverTrait);
  return (
    <div className="panel traits">
      <div className="panel-title">시너지</div>
      {traits.length === 0 && <div className="empty">유닛을 보드에 올려보세요!</div>}
      {traits.map((t) => (
        <div key={t.trait.id} className={`trait ${t.level ? 'on' : ''} lv${t.level}`} onMouseEnter={() => setHover(t.trait.id)} onMouseLeave={() => setHover(null)}>
          <span className="ticon" style={{ background: t.level ? t.trait.color : '#cfc6da' }}>
            {t.trait.icon}
          </span>
          <span className="tname">{t.trait.name.split(' · ')[1] ?? t.trait.name}</span>
          <span className="tcount">
            {t.trait.thresholds.map((th, i) => (
              <b key={i} className={t.count >= th ? 'hit' : ''}>
                {th}
              </b>
            ))}
          </span>
          {hover === t.trait.id && (
            <div className="tooltip right">
              <h4>
                {t.trait.icon} {t.trait.name}
              </h4>
              <p>{t.trait.desc}</p>
              {t.trait.levels.map((l, i) => (
                <div key={i} className={t.level === i + 1 ? 'cur' : ''}>
                  ({t.trait.thresholds[i]}) {l}
                </div>
              ))}
            </div>
          )}
        </div>
      ))}
    </div>
  );
}

// ───────────── 족보(연산 결과) 패널 ─────────────
export function HandPanel({ hand, title = '연산 결과 (족보)' }: { hand: HandResult; title?: string }) {
  const hb = HAND_BONUS[hand.type];
  return (
    <div className="panel hand" style={{ ['--hand' as string]: hb.color }}>
      <div className="panel-title">{title}</div>
      <div className="hand-name" style={{ color: hb.color }}>
        {hb.name}
      </div>
      <div className="hand-cards">
        {hand.cards.map((c, i) => (
          <MiniCard key={i} rank={c.rank} suit={c.wild ? 'W' : c.suit} wild={c.wild} />
        ))}
        {Array.from({ length: Math.max(0, 5 - hand.cards.length) }, (_, i) => (
          <span key={`e${i}`} className="mini-card ghost" />
        ))}
      </div>
      <div className="hand-desc">{hand.cards.length ? hb.desc : '필드 유닛의 카드로 족보를 만드세요'}</div>
    </div>
  );
}

// ───────────── 플레이어 목록 ─────────────
function PlayerList() {
  const players = useGame((s) => s.players);
  const opponent = useGame((s) => s.opponent);
  const sorted = [...players].sort((a, b) => (b.alive ? 1 : 0) - (a.alive ? 1 : 0) || b.hp - a.hp);
  return (
    <div className="panel players">
      {sorted.map((p) => (
        <div key={p.idx} className={`player ${p.human ? 'me' : ''} ${!p.alive ? 'dead' : ''} ${opponent === p.idx ? 'vs' : ''}`}>
          <span className="avatar" style={{ background: p.color }}>
            {p.avatar}
          </span>
          <div className="pinfo">
            <div className="pname">
              {p.name}
              {opponent === p.idx && <em>VS</em>}
            </div>
            <div className="php">
              <i style={{ width: `${Math.max(0, p.hp)}%`, background: p.human ? '#ff5fa2' : '#7ad1a8' }} />
              <span>{Math.max(0, p.hp)}</span>
            </div>
          </div>
          {!p.alive && <span className="place">{p.place}위</span>}
        </div>
      ))}
    </div>
  );
}

// ───────────── 상점 ─────────────
function ShopCard({ defId, onBuy, affordable, owned }: { defId: string | null; onBuy: () => void; affordable: boolean; owned: number }) {
  if (!defId) return <div className="shop-card empty" />;
  const d = UNIT_MAP[defId];
  const sector = d.sector !== 'joker' ? SECTOR_INFO[d.sector as Sector] : null;
  return (
    <button className={`shop-card ${affordable ? '' : 'poor'} ${owned >= 2 ? 'upgrade' : ''}`} style={{ ['--cost' as string]: COST_COLOR[d.cost] }} onClick={onBuy}>
      <div className="sc-portrait" style={{ background: `linear-gradient(160deg, ${sector?.sky ?? '#efe6ff'}, ${sector?.color ?? '#c8b8ff'})` }}>
        <Thumb defId={defId} size={96} />
        <span className="sc-card">
          <MiniCard rank={d.rank} suit={d.suit} small />
        </span>
        {owned > 0 && <span className="sc-owned">{owned >= 2 ? '★ 합성!' : `보유 ${owned}`}</span>}
      </div>
      <div className="sc-info">
        <div className="sc-name">{d.name}</div>
        <div className="sc-tags">
          <span style={{ color: SUIT_COLOR[d.suit] }}>{SUIT_GLYPH[d.suit]}</span>
          {sector && <span>{sector.name}</span>}
        </div>
        <div className="sc-cost">
          <i>🪙</i>
          {d.cost}
        </div>
      </div>
    </button>
  );
}

function ShopBar({ me }: { me: PlayerState }) {
  const { buy, reroll, buyXp, toggleLock } = useGame(useShallow((s) => ({ buy: s.buy, reroll: s.reroll, buyXp: s.buyXp, toggleLock: s.toggleLock })));
  const overShop = useUI((s) => s.overShop);
  const dragUid = useUI((s) => s.dragUid);
  const setOverShop = useUI((s) => s.setOverShop);
  const ownedCount = (id: string) => [...me.bench, ...me.board.map((b) => b.unit)].filter((u) => u && u.defId === id && u.star === 1).length;
  const dragUnit = dragUid ? findUnit(me, dragUid)?.unit : null;
  return (
    <div className={`shop ${dragUid ? 'drag' : ''} ${overShop ? 'over' : ''}`} onPointerEnter={() => setOverShop(true)} onPointerLeave={() => setOverShop(false)}>
      {dragUnit && <div className="sell-hint">여기에 놓으면 판매 (+{sellValue(dragUnit)}🪙)</div>}
      <div className="shop-left">
        <div className="level">
          <span className="lv">Lv.{me.level}</span>
          <div className="xp">
            <i style={{ width: me.level >= MAX_LEVEL ? '100%' : `${(me.xp / XP_TO_NEXT[me.level]) * 100}%` }} />
            <span>{me.level >= MAX_LEVEL ? 'MAX' : `${me.xp}/${XP_TO_NEXT[me.level]}`}</span>
          </div>
        </div>
        <button className="btn xp-btn" onClick={buyXp} disabled={me.gold < XP_COST}>
          <b>경험치</b>
          <small>🪙{XP_COST} · F</small>
        </button>
        <button className="btn reroll-btn" onClick={reroll} disabled={me.gold < REROLL_COST}>
          <b>새로고침</b>
          <small>🪙{REROLL_COST} · D</small>
        </button>
      </div>
      <div className="shop-cards">
        {me.shop.map((id, i) => (
          <ShopCard key={i} defId={id} affordable={!!id && me.gold >= UNIT_MAP[id].cost} owned={id ? ownedCount(id) : 0} onBuy={() => buy(i)} />
        ))}
      </div>
      <div className="shop-right">
        <div className="gold">
          <span className="coin">🪙</span>
          <b>{me.gold}</b>
          <small>이자 +{Math.min(5, Math.floor(me.gold / 10))}</small>
        </div>
        <button className={`btn lock ${me.locked ? 'on' : ''}`} onClick={toggleLock}>
          {me.locked ? '🔒 잠김' : '🔓 잠금'}
        </button>
        <div className="streak">{me.streak > 1 ? `🔥 ${me.streak}연승` : me.streak < -1 ? `💧 ${-me.streak}연패` : ''}</div>
      </div>
    </div>
  );
}

// ───────────── 아이템 인벤토리 ─────────────
function Inventory({ me, sel, setSel }: { me: PlayerState; sel: number | null; setSel: (n: number | null) => void }) {
  if (!me.items.length) return null;
  return (
    <div className="inventory">
      <span className="inv-title">전리품</span>
      {me.items.map((it, i) => (
        <button key={i} className={`item ${sel === i ? 'sel' : ''}`} title={`${ITEM_MAP[it].name}: ${ITEM_MAP[it].desc}`} onClick={() => setSel(sel === i ? null : i)}>
          {ITEM_MAP[it].icon}
        </button>
      ))}
      {sel !== null && <span className="inv-hint">장착할 유닛을 클릭하세요</span>}
    </div>
  );
}

// ───────────── 유닛 정보 ─────────────
export function UnitInfo({ uid, onClose }: { uid: string; onClose: () => void }) {
  const me = useGame((s) => s.players[0]);
  const sell = useGame((s) => s.sell);
  const phase = useGame((s) => s.phase);
  const f = findUnit(me, uid);
  if (!f) return null;
  const u = f.unit;
  const d = UNIT_MAP[u.defId];
  const sm = [0, 1, 1.8, 3.2][u.star];
  const stats: [string, string][] = [
    ['체력', String(Math.round(d.hp * sm))],
    ['공격력', String(Math.round(d.ad * sm))],
    ['공속', d.as.toFixed(2)],
    ['사거리', String(d.range)],
    ['방어', String(d.armor)],
    ['마저', String(d.mr)],
  ];
  const sector = d.sector !== 'joker' ? TRAIT_MAP[d.sector] : null;
  const suitT = d.suit !== 'W' ? TRAIT_MAP[d.suit] : null;
  return (
    <div className="panel unit-info" style={{ ['--cost' as string]: COST_COLOR[d.cost] }}>
      <button className="close" onClick={onClose}>
        ✕
      </button>
      <div className="ui-head">
        <div className="ui-portrait">
          <Thumb defId={d.id} size={92} />
        </div>
        <div>
          <div className="ui-name">
            {d.name} <span className={`stars s${u.star}`}>{'★'.repeat(u.star)}</span>
          </div>
          <div className="ui-tags">
            <MiniCard rank={d.rank} suit={d.suit} small />
            {suitT && <span style={{ background: suitT.color }}>{suitT.name}</span>}
            {sector && <span style={{ background: sector.color }}>{sector.name}</span>}
            {d.suit === 'W' && <span style={{ background: '#a35cff' }}>와일드 카드</span>}
          </div>
          <div className="ui-cost">🪙 {d.cost}코스트 · 판매 {sellValue(u)}</div>
        </div>
      </div>
      <div className="ui-stats">
        {stats.map(([k, v]) => (
          <div key={k}>
            <small>{k}</small>
            <b>{v}</b>
          </div>
        ))}
      </div>
      <div className="ui-ability">
        <div className="ab-name">
          ✨ {d.ability.name} <small>마나 {d.mana}</small>
        </div>
        <p>{d.ability.desc}</p>
      </div>
      {u.items.length > 0 && (
        <div className="ui-items">
          {u.items.map((it, i) => (
            <span key={i} title={ITEM_MAP[it].desc}>
              {ITEM_MAP[it].icon} {ITEM_MAP[it].name}
            </span>
          ))}
        </div>
      )}
      {!(phase === 'combat' && f.where === 'board') && (
        <button className="btn sell" onClick={() => (sell(uid), onClose())}>
          판매 +{sellValue(u)}🪙
        </button>
      )}
    </div>
  );
}

// ───────────── 증강 선택 ─────────────
function AugmentPick() {
  const choices = useGame((s) => s.augmentChoices);
  const choose = useGame((s) => s.chooseAugment);
  const stage = useGame((s) => s.stage);
  const tierName = ['', '실버', '골드', '프리즘'];
  return (
    <div className="modal-back">
      <div className="augment-modal">
        <div className="aug-title">
          <span>🛕 제단의 선택</span>
          <small>스테이지 {stage} · 증강 1개를 선택하세요</small>
        </div>
        <div className="aug-cards">
          {choices.map((id, i) => {
            const a = AUG_MAP[id];
            return (
              <button key={id} className={`aug-card tier${a.tier}`} onClick={() => choose(id)} style={{ animationDelay: `${i * 0.08}s` }}>
                <span className="aug-tier">{tierName[a.tier]}</span>
                <span className="aug-icon">{a.icon}</span>
                <b>{a.name}</b>
                <p>{a.desc}</p>
              </button>
            );
          })}
        </div>
        <div className="guide-tip">
          <span>🤖</span> 가이드 봇: "제단의 힘은 이번 동기화 동안 계속 유지됩니다."
        </div>
      </div>
    </div>
  );
}

// ───────────── 드래프트 ─────────────
function DraftPanel() {
  const draft = useGame((s) => s.draft);
  const pick = useGame((s) => s.pickDraft);
  const players = useGame((s) => s.players);
  const mine = draft.find((d) => d.takenBy === 0);
  return (
    <div className="draft-panel">
      <div className="draft-title">🎁 노드 드래프트 — 유닛과 전리품을 하나 고르세요</div>
      <div className="draft-list">
        {draft.map((d, i) => {
          const u = UNIT_MAP[d.defId];
          const by = d.takenBy !== null ? players[d.takenBy] : null;
          return (
            <button key={i} className={`draft-opt ${by ? 'taken' : ''}`} disabled={!!by || !!mine} onClick={() => pick(i)} style={{ borderColor: COST_COLOR[u.cost] }}>
              <Thumb defId={d.defId} size={56} />
              <span>{u.name}</span>
              <span className="d-item">{ITEM_MAP[d.item].icon}</span>
              {by && <em style={{ background: by.color }}>{by.avatar}</em>}
            </button>
          );
        })}
      </div>
    </div>
  );
}

// ───────────── 배너 ─────────────
function BannerView() {
  const banner = useGame((s) => s.banner);
  const [, force] = useState(0);
  useEffect(() => {
    if (!banner) return;
    const id = setTimeout(() => force((n) => n + 1), Math.max(0, banner.until - performance.now()) + 20);
    return () => clearTimeout(id);
  }, [banner]);
  if (!banner || performance.now() > banner.until) return null;
  return (
    <div className={`banner ${banner.kind}`} key={banner.until} style={{ ['--bc' as string]: banner.color ?? '#ff5fa2' }}>
      <div className="b-title">{banner.title}</div>
      {banner.sub && <div className="b-sub">{banner.sub}</div>}
    </div>
  );
}

function CombatControls() {
  const speed = useGame((s) => s.speed);
  const setSpeed = useGame((s) => s.setSpeed);
  const combat = useGame((s) => s.combat);
  const opponent = useGame((s) => s.opponent);
  const players = useGame((s) => s.players);
  const boss = useGame((s) => s.boss);
  const oppName = typeof opponent === 'number' ? players[opponent].name : opponent === 'boss' && boss ? UNIT_MAP[boss.unitId].name : '야생 노드';
  if (!combat) return null;
  return (
    <div className="combat-controls">
      <div className="vs-chip">
        <span>나</span> VS <span>{oppName}</span>
      </div>
      {boss && <div className="rule-chip">📜 {boss.ruleText}</div>}
      <div className="speed">
        {[1, 2, 3].map((n) => (
          <button key={n} className={speed === n ? 'on' : ''} onClick={() => setSpeed(n)}>
            x{n}
          </button>
        ))}
      </div>
    </div>
  );
}

function EnemyHand() {
  const combat = useGame((s) => s.combat);
  if (!combat || combat.hands[1].cards.length === 0) return null;
  return (
    <div className="enemy-hand">
      <HandPanel hand={combat.hands[1]} title="상대 족보" />
    </div>
  );
}

// ───────────── HUD 루트 ─────────────
export function Hud() {
  const me = useGame((s) => s.players[0]);
  const phase = useGame((s) => s.phase);
  const selected = useGame((s) => s.selected);
  const select = useGame((s) => s.select);
  const startCombat = useGame((s) => s.startCombat);
  const equip = useGame((s) => s.equip);
  const augments = me?.augments ?? [];
  const [itemSel, setItemSel] = useState<number | null>(null);
  const combatHand = useGame((s) => s.combat?.hands[0] ?? null);
  const planHand = useMemo(() => (me ? computeMyHand(me) : null), [me]);
  const hand = phase === 'combat' && combatHand ? combatHand : planHand;

  // 아이템 선택 후 유닛 클릭 → 장착
  useEffect(() => {
    if (itemSel !== null && selected) {
      equip(itemSel, selected);
      setItemSel(null);
    }
  }, [selected, itemSel, equip]);

  // 단축키
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const s = useGame.getState();
      if (s.screen !== 'game') return;
      const k = e.key.toLowerCase();
      if (k === 'd') s.reroll();
      else if (k === 'f') s.buyXp();
      else if (k === 'e') {
        const h = useUI.getState().hoverUid ?? s.selected;
        if (h) s.sell(h);
      } else if (k === ' ' && s.phase === 'planning') {
        e.preventDefault();
        s.startCombat();
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);

  if (!me) return null;
  return (
    <div className="hud">
      <RoundTracker />
      <div className="left-col">
        <TraitPanel me={me} />
        {hand && <HandPanel hand={hand} />}
        {augments.length > 0 && (
          <div className="panel augs">
            {augments.map((a) => (
              <span key={a} className="aug-chip" title={AUG_MAP[a].desc}>
                {AUG_MAP[a].icon} {AUG_MAP[a].name}
              </span>
            ))}
          </div>
        )}
      </div>
      <PlayerList />
      {phase === 'planning' && (
        <button className="btn ready" onClick={startCombat}>
          ⚔️ 전투 시작 <small>Space</small>
        </button>
      )}
      {phase === 'combat' && <CombatControls />}
      {phase === 'combat' && <EnemyHand />}
      {selected && <UnitInfo uid={selected} onClose={() => select(null)} />}
      <Inventory me={me} sel={itemSel} setSel={setItemSel} />
      {phase !== 'draft' && <ShopBar me={me} />}
      {phase === 'augment' && <AugmentPick />}
      {phase === 'draft' && <DraftPanel />}
      <BannerView />
    </div>
  );
}

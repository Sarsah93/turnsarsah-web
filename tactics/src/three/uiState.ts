// 3D ↔ DOM 상호작용 상태 (드래그 등)
import { create } from 'zustand';

export type Slot = { kind: 'board'; c: number; r: number } | { kind: 'bench'; i: number };

interface UIState {
  dragUid: string | null;
  dragPos: [number, number] | null;
  hoverSlot: Slot | null;
  overShop: boolean;
  hoverUid: string | null;
  setDrag: (uid: string | null) => void;
  setDragPos: (p: [number, number] | null, slot: Slot | null) => void;
  setOverShop: (b: boolean) => void;
  setHoverUid: (u: string | null) => void;
}

export const useUI = create<UIState>((set) => ({
  dragUid: null,
  dragPos: null,
  hoverSlot: null,
  overShop: false,
  hoverUid: null,
  setDrag: (dragUid) => set({ dragUid, ...(dragUid ? {} : { dragPos: null, hoverSlot: null }) }),
  setDragPos: (dragPos, hoverSlot) => set({ dragPos, hoverSlot }),
  setOverShop: (overShop) => set({ overShop }),
  setHoverUid: (hoverUid) => set({ hoverUid }),
}));

/** 3D 위 DOM 오버레이(체력바 등) 레지스트리 — 매 프레임 좌표만 갱신 */
export interface OverlayEntry {
  el: HTMLElement;
  pos: { x: number; y: number; z: number };
  visible: boolean;
}
export const overlayRegistry = new Map<string, OverlayEntry>();

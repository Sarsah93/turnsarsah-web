import { useEffect, useState } from 'react';
import '@fontsource/jua/400.css';
import { useGame } from './game/state/store';
import { GameScene } from './three/GameScene';
import { OverlayRoot } from './three/overlay';
import { Hud } from './ui/Hud';
import { TitleScreen, SectorMap, ResultScreen } from './ui/Screens';

// 개발/테스트용 전역 핸들
if (import.meta.env.DEV) (window as unknown as { __game: typeof useGame }).__game = useGame;

function useTicker() {
  useEffect(() => {
    let last = performance.now();
    let raf = 0;
    const loop = (t: number) => {
      const dt = Math.min(0.1, (t - last) / 1000);
      last = t;
      useGame.getState().tick(dt);
      raf = requestAnimationFrame(loop);
    };
    raf = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(raf);
  }, []);
}

export default function App() {
  const screen = useGame((s) => s.screen);
  const [ready, setReady] = useState(false);
  useTicker();
  useEffect(() => {
    // 캔버스 텍스처가 Jua 폰트를 쓰므로 폰트 로드 후 시작
    Promise.race([document.fonts.load('700 40px Jua'), new Promise((r) => setTimeout(r, 1500))]).then(async () => {
      const shot = new URLSearchParams(location.search).get('shot');
      if (shot) {
        const { applyShot } = await import('./dev/shots');
        await applyShot(shot);
      }
      setReady(true);
    });
  }, []);
  if (!ready) return <div className="boot">노드 공간에 접속 중…</div>;
  return (
    <div className={`app screen-${screen}`}>
      {screen === 'title' && <TitleScreen />}
      {screen === 'map' && <SectorMap />}
      {screen === 'game' && (
        <div className="game-root">
          <GameScene />
          <OverlayRoot />
          <Hud />
        </div>
      )}
      {screen === 'result' && <ResultScreen />}
    </div>
  );
}

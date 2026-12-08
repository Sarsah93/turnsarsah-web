// 개발용: 전체 유닛 모델 갤러리 (?gallery)
import { Canvas } from '@react-three/fiber';
import { OrbitControls } from '@react-three/drei';
import { useMemo } from 'react';
import { ALL_UNITS } from '../game/data/units';
import { buildChibi } from '../three/chibi';

function Model({ id, x, z }: { id: string; x: number; z: number }) {
  const obj = useMemo(() => {
    const d = ALL_UNITS.find((u) => u.id === id)!;
    const rig = buildChibi(d.model);
    rig.root.scale.setScalar(d.model.scale ?? 1);
    return rig.root;
  }, [id]);
  return <primitive object={obj} position={[x, 0, z]} />;
}

export default function Gallery() {
  const q = new URLSearchParams(location.search);
  const only = q.get('only')?.split(',');
  const list = only ? ALL_UNITS.filter((u) => only.includes(u.id)) : ALL_UNITS;
  const cols = only ? Math.min(list.length, 6) : 9;
  const camZ = only ? 7 : 11;
  return (
    <div style={{ position: 'fixed', inset: 0, background: 'linear-gradient(#cfeaff,#fff2f8)' }}>
      <Canvas shadows camera={{ position: [0, camZ * 0.55, camZ], fov: 40 }} dpr={[1, 2]}>
        <hemisphereLight args={['#fff4fb', '#b8d8a8', 1.4]} />
        <directionalLight position={[4, 8, 6]} intensity={1.6} castShadow />
        <OrbitControls target={[0, 0, 0.5]} />
        {list.map((u, i) => (
          <Model key={u.id} id={u.id} x={((i % cols) - (cols - 1) / 2) * 1.25} z={(Math.floor(i / cols) - (only ? (Math.ceil(list.length / cols) - 1) / 2 : 2)) * 1.35} />
        ))}
        <mesh rotation-x={-Math.PI / 2} receiveShadow>
          <planeGeometry args={[40, 40]} />
          <meshToonMaterial color="#d8f0c8" />
        </mesh>
      </Canvas>
    </div>
  );
}

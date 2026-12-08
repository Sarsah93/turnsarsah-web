import { StrictMode, lazy, Suspense } from 'react';
import { createRoot } from 'react-dom/client';
import './styles.css';

const params = new URLSearchParams(location.search);
const Root = lazy(() => (params.has('gallery') ? import('./dev/Gallery') : import('./App')));

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <Suspense fallback={null}>
      <Root />
    </Suspense>
  </StrictMode>,
);

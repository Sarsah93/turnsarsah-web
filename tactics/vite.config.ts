import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// 턴살사 택틱스 — 기존 앱(루트)과 분리된 독립 Vite 앱
export default defineConfig({
  plugins: [react()],
  base: './',
  server: { port: 5180, host: true },
  build: {
    outDir: 'dist',
    chunkSizeWarningLimit: 1600,
    rollupOptions: {
      output: { manualChunks: { three: ['three'], r3f: ['@react-three/fiber', '@react-three/drei'] } },
    },
  },
});

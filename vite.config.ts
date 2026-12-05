/// <reference types="vitest" />
import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');
  // Default production base is the GitHub Pages project path (https://varunraj0618.github.io/project-ybab/).
  // Override with VITE_BASE (e.g. "/" for a custom domain).
  let base = env.VITE_BASE || (mode === 'production' ? '/project-ybab/' : '/');
  if (!base.startsWith('/')) base = `/${base}`;
  if (!base.endsWith('/')) base = `${base}/`;
  return {
    base,
    plugins: [react()],
    define: {
      __APP_VERSION__: JSON.stringify('5.0.0'),
      __BUILD_TIME__: JSON.stringify(new Date().toISOString()),
    },
    build: { sourcemap: false, target: 'es2020', chunkSizeWarningLimit: 900 },
    test: {
      environment: 'jsdom',
      globals: true,
      setupFiles: ['./tests/setup.ts'],
      include: ['tests/**/*.test.{ts,tsx}'],
      testTimeout: 60000,
      hookTimeout: 120000,
    },
  };
});

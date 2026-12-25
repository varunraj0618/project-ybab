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
    build: {
      sourcemap: false,
      target: 'es2020',
      chunkSizeWarningLimit: 500,
      rollupOptions: {
        output: {
          // Long-lived vendor chunks so app updates don't re-download libraries.
          manualChunks(id) {
            if (id.includes('node_modules/@supabase')) return 'vendor-supabase';
            if (id.includes('node_modules/motion') || id.includes('node_modules/framer-motion')) return 'vendor-motion';
            if (/node_modules\/(react|react-dom|react-router|react-router-dom|scheduler)\//.test(id)) return 'vendor-react';
            if (id.includes('src/data/')) return 'content';
          },
        },
      },
    },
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

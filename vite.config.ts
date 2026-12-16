import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    environment: 'jsdom',
    include: ['src/**/*.test.ts'],
    clearMocks: true,
    pool: 'threads',
    maxWorkers: 2,
    // Both default and shuffled suite order passed without per-file jsdom worker restarts.
    isolate: false,
  },
});

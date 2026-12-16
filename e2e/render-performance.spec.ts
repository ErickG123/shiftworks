import { expect, test } from '@playwright/test';
import { mkdir, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';

test('opt-in renderer profiling reports frame, draw-call, geometry, texture, and heap samples', async ({
  page,
}) => {
  const browserErrors: string[] = [];
  page.on('console', (message) => {
    if (message.type() === 'error') {
      browserErrors.push(`${message.text()} (${message.location().url})`);
    }
  });
  page.on('pageerror', (error) => browserErrors.push(error.message));
  page.on('requestfailed', (request) => {
    browserErrors.push(`request failed: ${request.url()} (${request.failure()?.errorText})`);
  });
  page.on('response', (response) => {
    if (response.status() >= 400) {
      browserErrors.push(`${response.status()} ${response.url()}`);
    }
  });
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/?diagnostics=render');
  await expect(page.locator('#game-screen-overlay')).toBeVisible();
  await page.waitForTimeout(1000);

  const readMetrics = () =>
    page.evaluate(() => {
      const diagnostics = window as Window & {
        __shiftworksRenderStats?: () => {
          calls: number;
          triangles: number;
          geometries: number;
          textures: number;
          fps: number;
          averageFrameMs: number;
          averageWorkAndRenderMs: number;
          measuredFrames: number;
        };
      };
      const stats = diagnostics.__shiftworksRenderStats?.();
      if (!stats) throw new Error('Opt-in renderer diagnostics did not initialize.');
      const canvas = document.querySelector<HTMLCanvasElement>('#factory-canvas');
      const context = canvas?.getContext('webgl2') ?? canvas?.getContext('webgl');
      const debugInfo = context?.getExtension('WEBGL_debug_renderer_info') as {
        UNMASKED_RENDERER_WEBGL: number;
      } | null;
      const rendererName = debugInfo
        ? context?.getParameter(debugInfo.UNMASKED_RENDERER_WEBGL)
        : null;
      const memory = (performance as Performance & { memory?: { usedJSHeapSize: number } }).memory
        ?.usedJSHeapSize;
      return {
        ...stats,
        heapBytes: memory ?? null,
        rendererName: typeof rendererName === 'string' ? rendererName : null,
        devicePixelRatio: window.devicePixelRatio,
      };
    });

  const menu = await readMetrics();
  expect(menu.measuredFrames).toBeGreaterThan(10);
  expect(menu.fps).toBeGreaterThan(0);
  expect(menu.calls).toBeGreaterThan(0);
  expect(menu.triangles).toBeGreaterThan(0);
  expect(menu.geometries).toBeGreaterThan(0);

  await page.locator('#menu-continue').click();
  await page.locator('#equipment-info-btn').click();
  await expect(page.locator('#equipment-preview-canvas')).toBeVisible();
  await page.waitForTimeout(1000);
  const preview = await readMetrics();
  await page.keyboard.press('Escape');
  await expect(page.locator('#equipment-preview-canvas')).toHaveCount(0);
  await page.waitForTimeout(1000);
  const closed = await readMetrics();
  await expect(page.locator('#factory-canvas')).toHaveCount(1);
  const profile = {
    environment: 'Playwright headless Chromium on Windows; WebGL renderer name included per sample',
    viewport: '1280x720',
    menu,
    preview,
    closed,
    note: 'Performance.memory is Chromium-specific; heapBytes is null when unavailable.',
  };
  const artifactsDirectory = resolve('artifacts');
  const profilePath = resolve(artifactsDirectory, 'render-profile-chromium-1280x720.json');
  await mkdir(artifactsDirectory, { recursive: true });
  await writeFile(profilePath, JSON.stringify(profile, null, 2), 'utf8');
  console.log('[renderer-profile:chromium] ' + JSON.stringify(profile));

  await test.info().attach('chromium-render-profile.json', {
    body: JSON.stringify(profile, null, 2),
    contentType: 'application/json',
  });
  expect(browserErrors).toEqual([]);
});

import { expect, test } from '@playwright/test';

test('registra a tela Godot atual nos viewports suportados', async ({ page }) => {
  await page.goto('/');
  await expect(page.locator('#shiftworks-godot-status')).toContainText('EDITING', { timeout: 60_000 });
  for (const viewport of [
    { width: 1024, height: 768 },
    { width: 1280, height: 720 },
    { width: 1600, height: 900 },
    { width: 1920, height: 1080 },
  ]) {
    await page.setViewportSize(viewport);
    await page.waitForTimeout(300);
    await page.screenshot({
      path: `experiments/shiftworks-godot-v2/docs/audits/evidence/baseline-${viewport.width}x${viewport.height}.png`,
    });
  }
});

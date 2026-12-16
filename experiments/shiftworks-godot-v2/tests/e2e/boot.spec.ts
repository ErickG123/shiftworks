import { expect, test, type Page } from '@playwright/test';

async function openL02(page: Page): Promise<void> {
  await page.goto('/');
  await expect(page.locator('#shiftworks-godot-status')).toContainText('MENU', { timeout: 60_000 });
  await page.mouse.click(720, 512);
  await expect(page.locator('#shiftworks-godot-status')).toContainText('EDITING');
}

test('abre a exportação estática Godot no navegador', async ({ page }) => {
  const errors: string[] = [];
  page.on('pageerror', (error) => errors.push(error.message));
  page.on('console', (message) => {
    if (message.type() === 'error') errors.push(message.text());
  });
  await page.goto('/');
  await expect(page.locator('canvas')).toBeVisible();
  await expect(page.locator('#shiftworks-godot-status')).toContainText('MENU', {
    timeout: 60_000,
  });
  await page.waitForTimeout(1_000);
  await page.screenshot({ path: 'experiments/shiftworks-godot-v2/test-results/main-menu.png' });
  const wasmTransfer = await page.evaluate(() => {
    const entry = performance
      .getEntriesByType('resource')
      .find((item) => item.name.endsWith('/index.wasm')) as PerformanceResourceTiming | undefined;
    return entry ? { encoded: entry.encodedBodySize, decoded: entry.decodedBodySize } : null;
  });
  expect(wasmTransfer).not.toBeNull();
  expect(wasmTransfer!.encoded).toBeLessThan(wasmTransfer!.decoded);
  await page.waitForTimeout(2_000);
  expect(errors).toEqual([]);
});

test('constrói a linha da L02 usando o mouse na exportação', async ({ page }) => {
  const errors: string[] = [];
  page.on('pageerror', (error) => errors.push(error.message));
  page.on('console', (message) => {
    if (message.type() === 'error' && !message.text().includes('Failed to load resource'))
      errors.push(message.text());
  });
  await openL02(page);
  const status = page.locator('#shiftworks-godot-status');
  await expect(status).toContainText('EDITING', { timeout: 60_000 });
  await page.waitForTimeout(500);
  await page.screenshot({
    path: 'experiments/shiftworks-godot-v2/test-results/l02-empty-board.png',
  });

  await page.mouse.click(400, 42); // Switch PT-BR to English from the visible UI.
  await page.mouse.click(400, 42); // Return to PT-BR from the same visible control.
  await page.mouse.click(700, 520); // Focus the game canvas.
  await page.keyboard.press('d');
  await page.keyboard.press('a');
  await page.keyboard.press('e');
  await page.keyboard.press('q');
  await page.mouse.wheel(0, -120);
  await page.mouse.wheel(0, 120);
  await page.mouse.click(242, 816); // Select Processor to rotate the real placement ghost.
  await page.keyboard.press('r');
  await page.keyboard.press('r');
  await page.keyboard.press('r');
  await page.keyboard.press('r'); // Four quarter turns return the ghost to its east-facing route.
  await page.keyboard.press('Escape');

  await page.mouse.click(242, 816); // Processor tool in the visible toolbar.
  await page.mouse.click(662, 372); // Cell (2,3), along the source-to-dock row.
  await expect(status).toContainText('Placed PROCESSOR at 2,3');

  await page.mouse.click(89, 816); // Conveyor tool.
  await page.mouse.click(604, 330); // Cell (1,3).
  await expect(status).toContainText('Placed CONVEYOR at 1,3');
  await page.mouse.click(720, 414); // Cell (3,3).
  await expect(status).toContainText('Placed CONVEYOR at 3,3');
  await page.mouse.click(778, 457); // Cell (4,3).
  await expect(status).toContainText('Placed CONVEYOR at 4,3');
  await page.mouse.click(383, 816); // Selection tool.
  await page.mouse.click(662, 372); // Select the Processor.
  await page.screenshot({
    path: 'experiments/shiftworks-godot-v2/test-results/l02-processor-inspector.png',
  });
  await page.mouse.click(1278, 398); // Save the visible canonical BLUE/CUT and AMBER/PRESS rules.
  await page.mouse.click(95, 862); // Start from the visible toolbar.
  await expect(status).toContainText('RUNNING', { timeout: 5_000 });
  await expect(status).toContainText(/tick [1-9]/i, { timeout: 5_000 });
  await page.mouse.click(95, 862); // Pause.
  await expect(status).toContainText('PAUSED');
  await page.mouse.click(95, 862); // Resume.
  await expect(status).toContainText('RUNNING');
  await expect(status).toContainText('RESULT', { timeout: 30_000 });
  await expect(status).toContainText('3 of 3 cut plates and 3 of 3 pressed blocks delivered.');
  await page.screenshot({ path: 'experiments/shiftworks-godot-v2/test-results/l02-results.png' });
  expect(errors).toEqual([]);
});

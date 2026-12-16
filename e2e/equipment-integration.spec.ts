import { expect, test, type Page } from '@playwright/test';

async function clickGridCell(page: Page, x: number, y: number): Promise<void> {
  const canvas = page.locator('#factory-canvas');
  const bounds = await canvas.boundingBox();
  if (!bounds) throw new Error('Factory canvas is not visible.');
  const worldX = x - 3.5;
  const worldZ = y - 3.5;
  const cameraRight = (worldX - worldZ) / Math.sqrt(2);
  const cameraUp = -0.479 * (worldX + worldZ);
  const localX = bounds.width / 2 + (cameraRight * bounds.height) / 10.8;
  const localY = bounds.height / 2 - (cameraUp * bounds.height) / 10.8;
  await canvas.click({ position: { x: localX, y: localY } });
  await expect(page.locator('#selected-cell')).toContainText(`${x}, ${y}`);
}

test('builds and inspects all eight tools; Sensor and Assembler accept domain configurations', async ({
  page,
}) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/');
  await page.locator('#menu-continue').click();
  await page.locator('#game-mode-select').selectOption('SANDBOX');

  const pieces = [
    { type: 'CONVEYOR', x: 1, y: 1 },
    { type: 'PROCESSOR', x: 2, y: 1 },
    { type: 'DIVERTER', x: 3, y: 1 },
    { type: 'BUFFER', x: 4, y: 1 },
    { type: 'SENSOR', x: 1, y: 2 },
    { type: 'SPLITTER', x: 2, y: 2 },
    { type: 'MERGER', x: 3, y: 2 },
    { type: 'ASSEMBLER', x: 4, y: 2 },
  ] as const;

  for (const piece of pieces) {
    const tool = page.locator(`[data-tool="${piece.type}"]`);
    await expect(tool).toBeEnabled();
    await tool.click();
    await page.locator('#equipment-info-btn').click();
    await expect(page.locator('#equipment-preview-overlay')).toBeVisible();
    await expect(page.locator('#equipment-preview-canvas')).toBeVisible();
    await expect(page.locator('#preview-card-title')).not.toContainText(piece.type);
    await page.keyboard.press('Escape');
    await expect(page.locator('#equipment-preview-canvas')).toHaveCount(0);
    await clickGridCell(page, piece.x, piece.y);
    await page.locator('[data-tool="SELECT"]').click();
    await clickGridCell(page, piece.x, piece.y);
    await expect(page.locator('#selected-component-details')).toContainText(
      `(${piece.x}, ${piece.y})`,
    );
    await page.keyboard.press('r');
    await expect(page.locator('#placement-direction')).toHaveValue('S');
    await page.keyboard.press('r');
    await expect(page.locator('#placement-direction')).toHaveValue('W');
    await page.keyboard.press('r');
    await expect(page.locator('#placement-direction')).toHaveValue('N');
    await page.keyboard.press('r');
    await expect(page.locator('#placement-direction')).toHaveValue('E');
  }

  await page.screenshot({ path: 'artifacts/equipment-eight-models-1280x720.png', fullPage: true });

  await clickGridCell(page, 1, 2);
  await expect(page.locator('#sensor-config-panel')).toBeVisible();
  await expect(page.locator('#sensor-watch-item option')).toHaveCount(11);
  await page.locator('#sensor-watch-item').selectOption('COPPER_BLANK');
  await page.locator('#save-sensor-config').click();
  await expect(page.locator('#editor-feedback')).toContainText('Sensor configurado');

  await clickGridCell(page, 4, 2);
  await expect(page.locator('#assembler-config-panel')).toBeVisible();
  await expect(page.locator('#assembler-recipe option')).toHaveCount(4);
  await page.locator('#assembler-recipe').selectOption('AUTOMATION_UNIT');
  await expect(page.locator('#assembler-recipe-inputs')).toContainText('Módulo de controle');
  await expect(page.locator('#assembler-recipe-inputs')).toContainText('Bloco prensado');
  await page.locator('#save-assembler-config').click();
  await expect(page.locator('#editor-feedback')).toContainText('Receita da montadora salva');
});

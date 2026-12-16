import { expect, test, type Page } from '@playwright/test';

async function clickGridCell(page: Page, x: number, y: number): Promise<void> {
  const canvas = page.locator('#factory-canvas');
  const bounds = await canvas.boundingBox();
  if (!bounds) throw new Error('Factory canvas is not visible.');
  const worldX = x - 3.5;
  const worldZ = y - 3.5;
  const cameraRight = (worldX - worldZ) / Math.sqrt(2);
  const cameraUp = -0.479 * (worldX + worldZ);
  await canvas.click({
    position: {
      x: bounds.width / 2 + (cameraRight * bounds.height) / 10.8,
      y: bounds.height / 2 - (cameraUp * bounds.height) / 10.8,
    },
  });
  await expect(page.locator('#selected-cell')).toContainText(`${x}, ${y}`);
}

async function dragGridPath(
  page: Page,
  start: Readonly<{ x: number; y: number }>,
  end: Readonly<{ x: number; y: number }>,
): Promise<void> {
  const canvas = page.locator('#factory-canvas');
  const bounds = await canvas.boundingBox();
  if (!bounds) throw new Error('Factory canvas is not visible.');
  const toScreen = (cell: Readonly<{ x: number; y: number }>) => {
    const worldX = cell.x - 3.5;
    const worldZ = cell.y - 3.5;
    const cameraRight = (worldX - worldZ) / Math.sqrt(2);
    const cameraUp = -0.479 * (worldX + worldZ);
    return {
      x: bounds.x + bounds.width / 2 + (cameraRight * bounds.height) / 10.8,
      y: bounds.y + bounds.height / 2 - (cameraUp * bounds.height) / 10.8,
    };
  };
  await page.mouse.move(toScreen(start).x, toScreen(start).y);
  await page.mouse.down();
  await page.mouse.move(toScreen(end).x, toScreen(end).y, { steps: 24 });
  await page.mouse.up();
}

test('disconnected layouts report a bottleneck, never fake a win, and return to editing after pause', async ({
  page,
}) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/');
  await page.locator('#menu-continue').click();
  await page.locator('#simulation-speed').selectOption('4');

  await page.locator('#start-simulation').click();
  await expect(page.locator('#simulation-tick')).not.toHaveText('Ciclo 0');
  await expect(page.locator('#result-panel')).toBeHidden();
  await page.locator('[data-inspector-tab="diagnostics"]').click();
  await expect(page.locator('#bottleneck-list')).not.toHaveText('Nenhum gargalo detectado.');
  await expect(page.locator('#efficiency-snapshot')).toContainText('Ritmo:');

  await page.locator('#pause-simulation').click();
  await expect(page.locator('#paused-edit-cta')).toBeVisible();
  await page.locator('#paused-edit-cta').click();
  await expect(page.locator('#start-simulation')).toBeEnabled();
  await expect(page.locator('[data-tool="CONVEYOR"]')).toBeEnabled();

  await page.locator('[data-tool="CONVEYOR"]').click();
  await page.locator('#placement-direction').selectOption('E');
  await clickGridCell(page, 1, 1);
  await page.locator('#start-simulation').click();
  await expect(page.locator('#simulation-tick')).not.toHaveText('Ciclo 0');
  await expect(page.locator('#result-panel')).toBeHidden();
  await expect(page.locator('#goal-status')).toContainText('0/3');

  await page.locator('#pause-simulation').click();
  await page.locator('#paused-edit-cta').click();
  await expect(page.locator('[data-tool="CONVEYOR"]')).toBeEnabled();
  await expect(page.locator('#start-simulation')).toBeEnabled();
});

test('drag builds one undoable path and camera rotation does not steal piece rotation', async ({
  page,
}) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/');
  await page.locator('#menu-continue').click();
  await expect(page.locator('[data-tool-count="CONVEYOR"]')).toHaveText('12');
  await page.locator('[data-tool="CONVEYOR"]').click();

  await dragGridPath(page, { x: 1, y: 3 }, { x: 6, y: 3 });
  await expect(page.locator('#editor-feedback')).toHaveText(
    '6 esteiras posicionadas em uma única construção.',
  );
  await expect(page.locator('[data-tool-count="CONVEYOR"]')).toHaveText('6');
  await expect(page.locator('#editor-undo')).toBeEnabled();
  await page.locator('#editor-undo').click();
  await expect(page.locator('[data-tool-count="CONVEYOR"]')).toHaveText('12');
  await page.locator('#editor-redo').click();
  await expect(page.locator('[data-tool-count="CONVEYOR"]')).toHaveText('6');

  await clickGridCell(page, 3, 3);
  await expect(page.locator('#placement-direction')).toHaveValue('E');
  await page.keyboard.press('e');
  await page.keyboard.press('r');
  await expect(page.locator('#placement-direction')).toHaveValue('S');
});

test('invalid cells and insufficient drag inventory do not partially build', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/');
  await page.locator('#menu-continue').click();
  await page.locator('[data-tool="CONVEYOR"]').click();

  await clickGridCell(page, 0, 3);
  await expect(page.locator('#editor-feedback')).toContainText('Essa célula já está ocupada');
  await expect(page.locator('[data-tool-count="CONVEYOR"]')).toHaveText('12');

  await dragGridPath(page, { x: 1, y: 0 }, { x: 7, y: 7 });
  await expect(page.locator('#editor-feedback')).toContainText('Inventário insuficiente');
  await expect(page.locator('[data-tool-count="CONVEYOR"]')).toHaveText('12');
  await expect(page.locator('#editor-undo')).toBeDisabled();
});

test('pause freezes ticks, resume advances, reset clears the run, and menu navigation is safe', async ({
  page,
}) => {
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/');
  await page.locator('#menu-continue').click();
  await page.locator('#simulation-speed').selectOption('2');
  await page.locator('#start-simulation').click();
  await expect(page.locator('#simulation-tick')).not.toHaveText('Ciclo 0');

  await page.locator('#pause-simulation').click();
  const pausedTick = await page.locator('#simulation-tick').textContent();
  await expect(page.locator('#resume-simulation')).toBeEnabled();
  await page.waitForTimeout(300);
  await expect(page.locator('#simulation-tick')).toHaveText(pausedTick ?? '');

  await page.locator('#resume-simulation').click();
  await expect(page.locator('#simulation-tick')).not.toHaveText(pausedTick ?? '');
  await page.locator('#pause-simulation').click();
  await page.locator('#open-main-menu').click();
  await expect(page.locator('#game-screen-overlay')).toBeVisible();
  await page.locator('#menu-continue').click();
  await expect(page.locator('#start-simulation')).toBeEnabled();
  await expect(page.locator('#simulation-tick')).toHaveText('Ciclo 0');

  await page.locator('#simulation-speed').selectOption('2');
  await page.locator('#start-simulation').click();
  await page.locator('#pause-simulation').click();
  await expect(page.locator('#reset-simulation')).toBeEnabled();
  await page.locator('#reset-simulation').click();
  await expect(page.locator('#simulation-tick')).toHaveText('Ciclo 0');
  await expect(page.locator('#start-simulation')).toBeEnabled();
});

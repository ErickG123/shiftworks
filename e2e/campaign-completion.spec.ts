import { expect, test, type Page } from '@playwright/test';
import { LEVEL_CATALOG } from '../src/game/domain/level-catalog.model';
import { ALL_EDITABLE_TYPES, type EditableComponent } from '../src/game/domain/component.model';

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

async function selectAndConfigure(page: Page, component: EditableComponent): Promise<void> {
  await page.locator('[data-tool="SELECT"]').click();
  await clickGridCell(page, component.position.x, component.position.y);

  if (component.type === 'PROCESSOR') {
    await expect(page.locator('#processor-rule-panel')).toBeVisible();
    for (const [index, rule] of component.rules.entries()) {
      const row = page.locator(`#processor-rule-grid [data-rule-slot="${index}"]`);
      await row.locator('[data-rule-role="condition"]').selectOption(rule.when);
      await row.locator('[data-rule-role="target"]').selectOption(rule.then);
    }
    await page.locator('#save-processor-rules').click();
  } else if (component.type === 'DIVERTER') {
    await expect(page.locator('#diverter-rule-panel')).toBeVisible();
    for (const [index, rule] of component.rules.entries()) {
      const row = page.locator(`#diverter-rule-grid [data-rule-slot="${index}"]`);
      await row.locator('[data-rule-role="condition"]').selectOption(rule.when);
      await row.locator('[data-rule-role="target"]').selectOption(rule.then);
    }
    await page.locator('#save-diverter-rules').click();
  } else if (component.type === 'SENSOR') {
    await expect(page.locator('#sensor-config-panel')).toBeVisible();
    await page.locator('#sensor-watch-item').selectOption(component.watchItemType);
    await page.locator('#save-sensor-config').click();
  } else if (component.type === 'ASSEMBLER') {
    await expect(page.locator('#assembler-config-panel')).toBeVisible();
    await page.locator('#assembler-recipe').selectOption(component.recipeId);
    await page.locator('#save-assembler-config').click();
  }
}

async function playReferenceLevel(page: Page, index: number): Promise<void> {
  const level = LEVEL_CATALOG[index]!;
  await expect(page.locator('#level-select')).toHaveValue(level.id);
  await expect(page.locator('#level-instructions')).not.toBeEmpty();
  await expect(page.locator('#goal-status')).not.toBeEmpty();

  for (const type of ALL_EDITABLE_TYPES) {
    const budget = level.inventory[type] ?? 0;
    await expect(page.locator(`[data-tool-count="${type}"]`)).toHaveText(String(budget));
    if (budget > 0) await expect(page.locator(`[data-tool="${type}"]`)).toBeEnabled();
    else await expect(page.locator(`[data-tool="${type}"]`)).toBeDisabled();
  }

  const placedByType = new Map<EditableComponent['type'], number>();
  for (const component of level.referenceComponents) {
    if (component.isFixed) continue;
    const count = page.locator(`[data-tool-count="${component.type}"]`);
    const usedBefore = placedByType.get(component.type) ?? 0;
    const budget = level.inventory[component.type] ?? 0;
    await expect(count).toHaveText(String(budget - usedBefore));
    await page.locator(`[data-tool="${component.type}"]`).click();
    await page.locator('#placement-direction').selectOption(component.direction);
    await clickGridCell(page, component.position.x, component.position.y);
    placedByType.set(component.type, usedBefore + 1);
    await expect(count).toHaveText(String(budget - usedBefore - 1));
  }

  for (const component of level.referenceComponents) {
    if (component.isFixed) continue;
    await selectAndConfigure(page, component);
  }

  await page.locator('#simulation-speed').selectOption('4');
  await page.locator('#start-simulation').click();
  await expect(page.locator('#pause-simulation')).toBeEnabled();
  await expect(page.locator('#result-panel')).toBeVisible({ timeout: 20_000 });
  await expect(page.locator('#result-level-title')).not.toContainText('levels.');
  await expect(page.locator('#result-stars-visual [data-earned="true"]')).toHaveCount(3);
  await expect(page.locator('#result-bottlenecks')).toHaveText('Nenhum gargalo detectado.');
  await expect(page.locator('#result-efficiency')).toContainText('Ritmo:');
  await expect(page.locator('#result-achievements')).not.toContainText('SECTOR_');
  await expect(page.locator('#simulation-metrics')).toContainText('Rejeitados: 0');
  const sectorAchievement: Readonly<Record<string, string>> = {
    L04: 'Setor de Fundamentos',
    L08: 'Setor de Eficiência',
    L12: 'Setor de Automação',
    L16: 'Setor de Produção Avançada',
    L20: 'Setor de Turnos Dinâmicos',
  };
  if (sectorAchievement[level.id]) {
    await expect(page.locator('#result-achievements')).toContainText(sectorAchievement[level.id]!);
  }
  for (const goal of level.goals) {
    await expect(page.locator('#goal-status')).toContainText(`${goal.quantity}/${goal.quantity}`);
  }

  if (['L01', 'L04', 'L05', 'L09', 'L13', 'L17', 'L20'].includes(level.id)) {
    await page.screenshot({
      path: `artifacts/campaign-${level.id}-result-1280x720.png`,
      fullPage: true,
    });
  }

  if (index < LEVEL_CATALOG.length - 1) {
    await expect(page.locator('#next-level')).toBeEnabled();
    await page.locator('#next-level').click();
    await expect(page.locator('#level-select')).toHaveValue(LEVEL_CATALOG[index + 1]!.id);
  }
}

test('plays the complete L01-L20 campaign through real interface actions and unlock progression', async ({
  page,
}) => {
  test.setTimeout(300_000);
  await page.setViewportSize({ width: 1280, height: 720 });
  await page.goto('/');
  await expect(page.locator('#game-screen-overlay')).toBeVisible();
  await page.locator('#menu-levels').click();
  await expect(page.locator('.level-card')).toHaveCount(20);
  await expect(page.locator('.level-play-btn[data-level-id="L01"]')).toBeEnabled();
  await expect(page.locator('.level-play-btn[data-level-id="L02"]')).toBeDisabled();
  await page.locator('.level-play-btn[data-level-id="L01"]').click();

  for (let index = 0; index < LEVEL_CATALOG.length; index += 1) {
    await playReferenceLevel(page, index);
  }

  await page.locator('#result-main-menu').click();
  await page.locator('#menu-levels').click();
  await expect(page.locator('.level-card[data-status="COMPLETED"]')).toHaveCount(20);
  await page.screenshot({
    path: 'artifacts/campaign-L01-L20-completed-level-select.png',
    fullPage: true,
  });

  await page.reload();
  await page.locator('#menu-levels').click();
  await expect(page.locator('.level-card[data-status="COMPLETED"]')).toHaveCount(20);
});

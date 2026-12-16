import { execFileSync } from 'node:child_process';
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import process from 'node:process';
import prettier from 'prettier';
import { createServer } from 'vite';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repositoryRoot = resolve(projectRoot, '../..');
const outputPath = resolve(projectRoot, 'data/canonical/campaign.v1.json');
const server = await createServer({
  root: repositoryRoot,
  server: { middlewareMode: true },
  appType: 'custom',
  logLevel: 'error',
});

function snapshot(state) {
  return {
    tick: state.tick,
    mode: state.mode,
    slots: state.slots,
    processors: state.processors,
    diverters: state.diverters,
    buffers: state.buffers,
    splitters: state.splitters,
    assemblers: state.assemblers,
    sources: state.sources,
    goals: state.goals,
    diagnostics: state.diagnostics,
    metrics: state.metrics,
  };
}

try {
  const [
    catalog,
    sectors,
    components,
    recipes,
    equipment,
    achievements,
    progression,
    session,
    engine,
  ] = await Promise.all([
    server.ssrLoadModule('/src/game/domain/level-catalog.model.ts'),
    server.ssrLoadModule('/src/game/domain/campaign-levels.model.ts'),
    server.ssrLoadModule('/src/game/domain/component.model.ts'),
    server.ssrLoadModule('/src/game/domain/recipes.model.ts'),
    server.ssrLoadModule('/src/game/domain/equipment-catalog.model.ts'),
    server.ssrLoadModule('/src/game/domain/achievements.model.ts'),
    server.ssrLoadModule('/src/game/domain/level-progression.model.ts'),
    server.ssrLoadModule('/src/game/domain/session.model.ts'),
    server.ssrLoadModule('/src/game/simulation/simulation-engine.ts'),
  ]);
  const sourceCommit = execFileSync('git', ['rev-parse', 'HEAD'], {
    cwd: repositoryRoot,
    encoding: 'utf8',
  }).trim();
  const sectorByLevel = new Map(
    sectors.CAMPAIGN_SECTORS_V2.flatMap((sector) => sector.levelIds.map((id) => [id, sector.id])),
  );
  const levels = catalog.LEVEL_CATALOG.map((level) => {
    const start = session.startSession(
      session.createSimulationState(level, level.referenceComponents),
    );
    if (!start.ok) throw new Error(`V1 reference ${level.id} did not start.`);
    let state = start.state;
    const trace = [{ state: snapshot(state), events: [] }];
    while (state.mode === 'RUNNING' && state.tick < 1000) {
      const result = engine.step(state);
      state = result.state;
      trace.push({ state: snapshot(state), events: result.events });
    }
    if (state.mode !== 'RESULT') throw new Error(`V1 reference ${level.id} did not reach RESULT.`);
    return {
      definition: {
        id: level.id,
        sectorId: level.sectorId ?? sectorByLevel.get(level.id),
        width: level.width,
        height: level.height,
        fixedComponents: level.fixedComponents,
        inventory: level.inventory,
        goals: level.goals,
        obstacles: level.obstacles,
        referenceLayoutId: level.referenceLayoutId,
        referenceComponents: level.referenceComponents,
        twoStarMaxTicks: level.twoStarMaxTicks,
        threeStarMaxTicks: level.threeStarMaxTicks,
        threeStarMaxPieces: level.threeStarMaxPieces,
        title: level.title,
        lesson: level.lesson,
        tutorial: level.tutorial,
      },
      trace,
      final: { tick: state.tick, mode: state.mode, goals: state.goals, metrics: state.metrics },
    };
  });
  const artifact = {
    schemaVersion: 1,
    generatedBy: 'SHIFTWORKS V1 TypeScript campaign and simulation',
    sourceCommit,
    sectors: sectors.CAMPAIGN_SECTORS_V2,
    progression: catalog.LEVEL_CATALOG.map((level, index) => ({
      levelId: level.id,
      unlockedWithNoCompletions: progression.isLevelUnlocked(level.id, []),
      unlockAfterLevelId: index > 0 ? catalog.LEVEL_CATALOG[index - 1].id : null,
    })),
    achievementDefinitions: achievements.ACHIEVEMENT_CATALOG,
    itemTypes: components.ALL_ITEM_TYPES,
    editableEquipment: components.ALL_EDITABLE_TYPES,
    equipmentCatalog: equipment.EQUIPMENT_CATALOG,
    processorRecipes: recipes.PROCESSOR_RECIPES,
    assemblerRecipes: recipes.ASSEMBLER_RECIPES,
    levels,
  };
  await mkdir(dirname(outputPath), { recursive: true });
  const formatted = await prettier.format(JSON.stringify(artifact), { parser: 'json' });
  await writeFile(outputPath, formatted, 'utf8');
  process.stdout.write(
    `Wrote ${outputPath}\nV1 source commit: ${sourceCommit}\nLevels: ${levels.length}; golden tick states: ${levels.reduce((total, level) => total + level.trace.length, 0)}\n`,
  );
} finally {
  await server.close();
}

import { execFileSync } from 'node:child_process';
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import process from 'node:process';
import prettier from 'prettier';
import { createServer } from 'vite';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repositoryRoot = resolve(projectRoot, '../..');
const outputPath = resolve(projectRoot, 'data/canonical/l02.v1.json');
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
  const [catalog, session, engine] = await Promise.all([
    server.ssrLoadModule('/src/game/domain/level-catalog.model.ts'),
    server.ssrLoadModule('/src/game/domain/session.model.ts'),
    server.ssrLoadModule('/src/game/simulation/simulation-engine.ts'),
  ]);
  const level = catalog.getLevel('L02');
  if (!level) throw new Error('Canonical V1 level L02 was not found.');

  const created = session.createSimulationState(level, level.referenceComponents);
  const started = session.startSession(created);
  if (!started.ok) throw new Error('Canonical V1 L02 reference could not start.');

  const trace = [{ state: snapshot(started.state), events: [] }];
  let state = started.state;
  while (state.mode === 'RUNNING' && state.tick < 200) {
    const result = engine.step(state);
    state = result.state;
    trace.push({ state: snapshot(state), events: result.events });
  }
  if (state.mode !== 'RESULT') {
    throw new Error(`Canonical V1 L02 did not reach RESULT (mode=${state.mode}).`);
  }

  const artifact = {
    schemaVersion: 1,
    generatedBy: 'SHIFTWORKS V1 TypeScript simulation',
    sourceCommit: execFileSync('git', ['rev-parse', 'HEAD'], {
      cwd: repositoryRoot,
      encoding: 'utf8',
    }).trim(),
    level: {
      id: level.id,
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
    },
    trace,
    final: {
      tick: state.tick,
      mode: state.mode,
      metrics: state.metrics,
      goals: state.goals,
    },
  };

  await mkdir(dirname(outputPath), { recursive: true });
  const formatted = await prettier.format(JSON.stringify(artifact), { parser: 'json' });
  await writeFile(outputPath, formatted, 'utf8');
  process.stdout.write(
    `Wrote ${outputPath}\n` +
      `V1 source commit: ${artifact.sourceCommit}\n` +
      `trace states: ${trace.length}; final tick: ${state.tick}; mode: ${state.mode}\n`,
  );
} finally {
  await server.close();
}

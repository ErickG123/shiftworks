import { describe, expect, it } from 'vitest';
import { LEVEL_CATALOG } from '../domain/level-catalog.model';
import { createEditorState, type EditorCommand, type EditorState } from '../domain/editor.model';
import { createSimulationState, startSession } from '../domain/session.model';
import { calculateStarRating } from '../domain/level-scoring.model';
import { reduceEditor } from '../editor/editor-reducer';
import { step } from './simulation-engine';

/**
 * Plays every campaign level the way the UI does: only editor commands, constrained by the
 * level's real inventory (no direct injection of reference components into the simulation).
 */
function buildLikePlayer(levelId: string): EditorState {
  const level = LEVEL_CATALOG.find((candidate) => candidate.id === levelId)!;
  let state = createEditorState(level);
  const apply = (command: EditorCommand): void => {
    const result = reduceEditor(state, command);
    if (!result.ok) {
      throw new Error(`${levelId}: ${command.kind} failed with ${result.error.code}`);
    }
    state = result.state;
  };
  for (const reference of level.referenceComponents) {
    if (reference.isFixed) continue;
    const id = `piece-${state.nextComponentOrdinal}`;
    apply({
      kind: 'PLACE',
      componentType: reference.type,
      position: reference.position,
      direction: reference.direction,
    });
    if (reference.type === 'PROCESSOR') {
      apply({ kind: 'SET_PROCESSOR_RULES', componentId: id, rules: reference.rules });
    } else if (reference.type === 'DIVERTER') {
      apply({ kind: 'SET_DIVERTER_RULES', componentId: id, rules: reference.rules });
    } else if (reference.type === 'SENSOR') {
      apply({ kind: 'SET_SENSOR_ITEM', componentId: id, itemType: reference.watchItemType });
    } else if (reference.type === 'ASSEMBLER') {
      apply({ kind: 'SET_ASSEMBLER_RECIPE', componentId: id, recipeId: reference.recipeId });
    }
  }
  return state;
}

describe('campaign playthrough through editor commands (budget + configuration)', () => {
  it.each(LEVEL_CATALOG.map((level) => level.id))(
    '%s can be built, configured and won with the offered inventory',
    (levelId) => {
      const level = LEVEL_CATALOG.find((candidate) => candidate.id === levelId)!;
      const editor = buildLikePlayer(levelId);
      const started = startSession(createSimulationState(level, editor.components));
      expect(started.ok).toBe(true);
      if (!started.ok) return;
      let state = started.state;
      for (let tick = 0; tick < 400 && state.mode === 'RUNNING'; tick += 1) {
        state = step(state).state;
      }
      expect(state.mode).toBe('RESULT');
      expect(state.metrics.rejectedCount).toBe(0);
      expect(calculateStarRating(level, state)).toBeGreaterThanOrEqual(1);
    },
  );

  it('rejects unsupported sensor and assembler configuration', () => {
    const level = LEVEL_CATALOG.find((candidate) => candidate.id === 'L20')!;
    const editor = buildLikePlayer('L20');
    const sensor = editor.components.find((component) => component.type === 'SENSOR')!;
    expect(
      reduceEditor(editor, {
        kind: 'SET_ASSEMBLER_RECIPE',
        componentId: sensor.id,
        recipeId: 'FRAME',
      }).ok,
    ).toBe(false);
    expect(
      reduceEditor(editor, {
        kind: 'SET_SENSOR_ITEM',
        componentId: sensor.id,
        itemType: 'CIRCUIT',
      }).ok,
    ).toBe(true);
    expect(level.id).toBe('L20');
  });
});

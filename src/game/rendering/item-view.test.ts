import { afterEach, describe, expect, it, vi } from 'vitest';
import { Scene } from 'three';
import { DEFAULT_GRID_DIMENSIONS } from '../domain/grid.model';
import type { ItemInstance } from '../domain/simulation.model';
import { ItemView } from './item-view';

const ITEM: ItemInstance = Object.freeze({
  id: 'item-1',
  type: 'BLUE_BLANK',
  sequence: 0,
  bornTick: 0,
  route: null,
});

afterEach(() => vi.restoreAllMocks());

describe('ItemView frame lifecycle', () => {
  it('interpolates on the renderer frame and freezes/resumes without a second loop', () => {
    const scene = new Scene();
    const view = new ItemView(scene, DEFAULT_GRID_DIMENSIONS);
    vi.spyOn(performance, 'now').mockReturnValue(1000);

    view.render([{ item: ITEM, position: { x: 1, y: 1 } }], false);
    const mesh = scene.getObjectByName('item-item-1');
    expect(mesh).toBeDefined();
    if (!mesh) return;
    const startX = mesh.position.x;

    view.render([{ item: ITEM, position: { x: 3, y: 1 } }]);
    view.animate(1125);
    expect(mesh.position.x).toBeCloseTo(startX + 1);

    view.pause();
    const pausedX = mesh.position.x;
    view.animate(1200);
    expect(mesh.position.x).toBe(pausedX);

    view.resume();
    view.animate(1125);
    expect(mesh.position.x).toBeCloseTo(startX + 2);

    view.dispose();
    expect(scene.getObjectByName('item-item-1')).toBeUndefined();
  });
});

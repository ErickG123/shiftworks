import {
  BoxGeometry,
  CylinderGeometry,
  Group,
  Mesh,
  MeshStandardMaterial,
  SphereGeometry,
  TorusGeometry,
  type Material,
  type Object3D,
} from 'three';
import type { EditableComponentType } from '../domain/component.model';

export type AdvancedEquipmentType = Exclude<
  EditableComponentType,
  'CONVEYOR' | 'PROCESSOR' | 'DIVERTER'
>;

export type AdvancedEquipmentModel = Readonly<{
  /** Parts that spin or pulse while the simulation (or a preview) is running. */
  animated: readonly Object3D[];
}>;

const ADVANCED_TYPES: ReadonlySet<string> = new Set([
  'BUFFER',
  'SENSOR',
  'SPLITTER',
  'MERGER',
  'ASSEMBLER',
]);

export function isAdvancedEquipment(type: string): type is AdvancedEquipmentType {
  return ADVANCED_TYPES.has(type);
}

function accent(color: number): MeshStandardMaterial {
  return new MeshStandardMaterial({ color, roughness: 0.4, metalness: 0.3 });
}

function box(
  parent: Object3D,
  size: readonly [number, number, number],
  position: readonly [number, number, number],
  material: Material,
  rotationY = 0,
): Mesh {
  const mesh = new Mesh(new BoxGeometry(...size), material);
  mesh.position.set(...position);
  mesh.rotation.y = rotationY;
  parent.add(mesh);
  return mesh;
}

/**
 * Builds the distinct Three.js silhouette of each advanced machine in a local frame where
 * +x is the machine front. Purely visual: it never decides simulation outcomes.
 */
export function buildAdvancedEquipment(
  type: AdvancedEquipmentType,
  parent: Group,
  bodyMaterial: Material,
): AdvancedEquipmentModel {
  const animated: Object3D[] = [];
  switch (type) {
    case 'BUFFER': {
      box(parent, [0.62, 0.3, 0.62], [0, 0.31, 0], bodyMaterial);
      for (let slot = -1; slot <= 1; slot += 1) {
        box(parent, [0.1, 0.05, 0.5], [slot * 0.17, 0.49, 0], accent(0xe0f2fe));
      }
      const gate = box(parent, [0.06, 0.24, 0.4], [0.31, 0.31, 0], accent(0x0369a1));
      animated.push(gate);
      break;
    }
    case 'SENSOR': {
      box(parent, [0.5, 0.05, 0.62], [0, 0.2, 0], accent(0x0f766e));
      for (const side of [-1, 1]) {
        box(parent, [0.08, 0.5, 0.08], [0, 0.45, side * 0.27], bodyMaterial);
      }
      box(parent, [0.1, 0.08, 0.62], [0, 0.7, 0], bodyMaterial);
      const lens = new Mesh(new SphereGeometry(0.1, 12, 10), accent(0xfef08a));
      lens.position.set(0.04, 0.62, 0);
      parent.add(lens);
      animated.push(lens);
      break;
    }
    case 'SPLITTER': {
      box(parent, [0.5, 0.26, 0.5], [-0.05, 0.31, 0], bodyMaterial);
      box(parent, [0.3, 0.14, 0.2], [0.3, 0.25, 0], accent(0xfdba74));
      box(parent, [0.2, 0.14, 0.3], [0, 0.25, 0.3], accent(0xfdba74));
      const deflector = new Group();
      deflector.position.set(0, 0.5, 0);
      box(deflector, [0.42, 0.06, 0.08], [0.12, 0, 0], accent(0x7c2d12));
      parent.add(deflector);
      animated.push(deflector);
      break;
    }
    case 'MERGER': {
      box(parent, [0.46, 0.26, 0.46], [0.07, 0.31, 0], bodyMaterial);
      box(parent, [0.3, 0.14, 0.2], [-0.3, 0.25, 0], accent(0xfde68a));
      box(parent, [0.2, 0.14, 0.3], [0, 0.25, -0.3], accent(0xfde68a));
      box(parent, [0.3, 0.14, 0.2], [0.3, 0.25, 0], accent(0xca8a04));
      box(parent, [0.34, 0.05, 0.05], [-0.1, 0.5, -0.12], accent(0xfef3c7), Math.PI / 4);
      box(parent, [0.34, 0.05, 0.05], [-0.1, 0.5, 0.12], accent(0xfef3c7), -Math.PI / 4);
      break;
    }
    case 'ASSEMBLER': {
      box(parent, [0.66, 0.34, 0.66], [0, 0.32, 0], bodyMaterial);
      const pillar = new Mesh(new CylinderGeometry(0.07, 0.09, 0.4, 10), accent(0x4338ca));
      pillar.position.set(0, 0.69, 0);
      parent.add(pillar);
      const arm = new Group();
      arm.position.set(0, 0.86, 0);
      box(arm, [0.46, 0.07, 0.09], [0.16, 0, 0], accent(0xc7d2fe));
      const claw = new Mesh(new TorusGeometry(0.06, 0.02, 6, 10), accent(0x312e81));
      claw.position.set(0.38, -0.05, 0);
      claw.rotation.x = Math.PI / 2;
      arm.add(claw);
      parent.add(arm);
      animated.push(arm);
      break;
    }
  }
  return Object.freeze({ animated: Object.freeze(animated) });
}

/** Per-frame motion for advanced parts; intensity is zero while the simulation is idle. */
export function animateAdvancedParts(
  parts: readonly Object3D[],
  type: AdvancedEquipmentType,
  time: number,
  running: boolean,
): void {
  const t = time * 0.004;
  for (const part of parts) {
    if (type === 'ASSEMBLER' || type === 'SPLITTER') {
      part.rotation.y = running ? t : 0;
    } else if (type === 'SENSOR') {
      const scale = running ? 1 + Math.sin(t * 2) * 0.25 : 1;
      part.scale.setScalar(scale);
    } else if (type === 'BUFFER') {
      part.position.y = running ? 0.31 + Math.max(0, Math.sin(t)) * 0.1 : 0.31;
    }
  }
}

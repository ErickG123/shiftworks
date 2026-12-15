import type { ComponentType } from './component.model';
import type { EquipmentCatalogEntry } from './expansion-contracts.model';

const BASE_EQUIPMENT_CATALOG: readonly EquipmentCatalogEntry[] = Object.freeze([
  Object.freeze({
    id: 'SOURCE',
    editable: false,
    nameKey: 'components.SOURCE',
    summaryKey: 'catalog.SOURCE.summary',
    usageKey: 'catalog.SOURCE.usage',
    portsSummaryKey: 'catalog.SOURCE.ports',
    unlockLevelId: null,
    previewScenario: 'SOURCE_EMIT',
  }),
  Object.freeze({
    id: 'CONVEYOR',
    editable: true,
    nameKey: 'components.CONVEYOR',
    summaryKey: 'catalog.CONVEYOR.summary',
    usageKey: 'catalog.CONVEYOR.usage',
    portsSummaryKey: 'catalog.CONVEYOR.ports',
    unlockLevelId: 'L01',
    previewScenario: 'CONVEYOR_FLOW',
  }),
  Object.freeze({
    id: 'PROCESSOR',
    editable: true,
    nameKey: 'components.PROCESSOR',
    summaryKey: 'catalog.PROCESSOR.summary',
    usageKey: 'catalog.PROCESSOR.usage',
    portsSummaryKey: 'catalog.PROCESSOR.ports',
    unlockLevelId: 'L02',
    previewScenario: 'PROCESSOR_SHIFT',
  }),
  Object.freeze({
    id: 'DIVERTER',
    editable: true,
    nameKey: 'components.DIVERTER',
    summaryKey: 'catalog.DIVERTER.summary',
    usageKey: 'catalog.DIVERTER.usage',
    portsSummaryKey: 'catalog.DIVERTER.ports',
    unlockLevelId: 'L03',
    previewScenario: 'DIVERTER_SPLIT',
  }),
  Object.freeze({
    id: 'OUTPUT',
    editable: false,
    nameKey: 'components.OUTPUT',
    summaryKey: 'catalog.OUTPUT.summary',
    usageKey: 'catalog.OUTPUT.usage',
    portsSummaryKey: 'catalog.OUTPUT.ports',
    unlockLevelId: null,
    previewScenario: 'OUTPUT_DOCK',
  }),
]);

function advancedEntry(
  id: 'BUFFER' | 'SENSOR' | 'SPLITTER' | 'MERGER' | 'ASSEMBLER',
  unlockLevelId: string,
  previewScenario: EquipmentCatalogEntry['previewScenario'],
): EquipmentCatalogEntry {
  return Object.freeze({
    id,
    editable: true,
    nameKey: `components.${id}`,
    summaryKey: `catalog.${id}.summary`,
    usageKey: `catalog.${id}.usage`,
    portsSummaryKey: `catalog.${id}.ports`,
    unlockLevelId,
    previewScenario,
  });
}

export const EQUIPMENT_CATALOG: readonly EquipmentCatalogEntry[] = Object.freeze([
  ...BASE_EQUIPMENT_CATALOG,
  advancedEntry('BUFFER', 'L05', 'BUFFER_QUEUE'),
  advancedEntry('SENSOR', 'L09', 'SENSOR_WATCH'),
  advancedEntry('SPLITTER', 'L10', 'SPLITTER_ALTERNATE'),
  advancedEntry('MERGER', 'L11', 'MERGER_JOIN'),
  advancedEntry('ASSEMBLER', 'L14', 'ASSEMBLER_CRAFT'),
]);

export function getEquipmentCatalogEntry(
  id: ComponentType,
): EquipmentCatalogEntry | undefined {
  return EQUIPMENT_CATALOG.find((entry) => entry.id === id);
}

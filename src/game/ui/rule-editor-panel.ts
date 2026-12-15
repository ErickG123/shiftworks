export type RuleOption = Readonly<{ value: string; label: string }>;

export type RuleSlotValue = Readonly<{ when: string; then: string }>;

export type RuleSlotsConfig = Readonly<{
  slots: number;
  conditions: readonly RuleOption[];
  targets: readonly RuleOption[];
  noneLabel: string;
  conditionAriaLabel: (slot: number) => string;
  targetAriaLabel: (slot: number) => string;
  current: readonly RuleSlotValue[];
  disabled: boolean;
}>;

const NONE = 'NONE';

function buildSelect(
  options: readonly RuleOption[],
  value: string,
  ariaLabel: string,
  role: 'condition' | 'target',
  disabled: boolean,
): HTMLSelectElement {
  const select = document.createElement('select');
  select.dataset['ruleRole'] = role;
  select.setAttribute('aria-label', ariaLabel);
  select.disabled = disabled;
  select.replaceChildren(...options.map((option) => new Option(option.label, option.value)));
  select.value = value;
  return select;
}

/**
 * Renders N generic "condition -> target" rows. Domain validation stays in the editor reducer;
 * this view only reads and writes selects.
 */
export function renderRuleSlots(grid: HTMLElement, config: RuleSlotsConfig): void {
  const rows: HTMLElement[] = [];
  for (let slot = 0; slot < config.slots; slot += 1) {
    const current = config.current[slot];
    const row = document.createElement('div');
    row.className = 'rule-slot-row';
    row.dataset['ruleSlot'] = String(slot);
    const condition = buildSelect(
      [{ value: NONE, label: config.noneLabel }, ...config.conditions],
      current?.when ?? NONE,
      config.conditionAriaLabel(slot + 1),
      'condition',
      config.disabled,
    );
    const target = buildSelect(
      config.targets,
      current?.then ?? config.targets[0]?.value ?? '',
      config.targetAriaLabel(slot + 1),
      'target',
      config.disabled,
    );
    row.append(condition, target);
    rows.push(row);
  }
  grid.replaceChildren(...rows);
}

export function readRuleSlots(grid: HTMLElement): readonly RuleSlotValue[] {
  const rules: RuleSlotValue[] = [];
  grid.querySelectorAll<HTMLElement>('[data-rule-slot]').forEach((row) => {
    const condition = row.querySelector<HTMLSelectElement>('[data-rule-role="condition"]');
    const target = row.querySelector<HTMLSelectElement>('[data-rule-role="target"]');
    if (condition && target && condition.value !== NONE) {
      rules.push(Object.freeze({ when: condition.value, then: target.value }));
    }
  });
  return rules;
}

export function setRuleGridDisabled(grid: HTMLElement, disabled: boolean): void {
  grid.querySelectorAll<HTMLSelectElement>('select').forEach((select) => {
    select.disabled = disabled;
  });
}

export function renderSingleSelect(
  select: HTMLSelectElement,
  options: readonly RuleOption[],
  value: string,
): void {
  select.replaceChildren(...options.map((option) => new Option(option.label, option.value)));
  select.value = value;
}

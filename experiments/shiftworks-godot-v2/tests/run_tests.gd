extends SceneTree

const LevelDataScript = preload("res://domain/level_data.gd")
const CampaignDataScript = preload("res://domain/campaign_data.gd")
const ShiftSimulation = preload("res://simulation/simulation_engine.gd")
const LevelScoring = preload("res://domain/scoring.gd")
const FactoryEditorScript = preload("res://editor/factory_editor.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var campaign := CampaignDataScript.load_canonical("res://data/canonical/campaign.v1.json")
	_check(bool(campaign.ok), "campaign import validates against its versioned schema")
	if campaign.ok:
		_check(campaign.campaign.levels.size() == 20, "canonical campaign contains L01-L20")
		_check(campaign.campaign.sectors.size() == 5, "canonical campaign contains five sectors")
		_check(campaign.campaign.levels[1].definition.id == "L02", "campaign importer preserves level IDs")
		_check(campaign.campaign.editableEquipment.size() == 8, "campaign import preserves all eight equipment IDs")
		_check(campaign.campaign.progression.size() == 20 and campaign.campaign.achievementDefinitions.size() > 0, "campaign import preserves progression and achievement contracts")
	var loaded := LevelDataScript.load_canonical("res://data/canonical/l02.v1.json")
	_check(bool(loaded.ok), "canonical L02 validates")
	if not loaded.ok:
		_finish()
		return
	var artifact: Dictionary = loaded.artifact
	var level: Dictionary = loaded.level
	var reference: Array = level.referenceComponents
	var trace: Array = artifact.trace
	var start_result := ShiftSimulation.start(ShiftSimulation.create_state(level, reference))
	var state: Dictionary = start_result.state
	_check(_normalize(ShiftSimulation.snapshot(state)) == _normalize(trace[0].state), "initial state matches V1 at tick 0")

	for trace_index in range(1, trace.size()):
		var stepped: Dictionary = ShiftSimulation.step(state)
		state = stepped.state
		var expected: Dictionary = trace[trace_index]
		var actual_snapshot: Dictionary = ShiftSimulation.snapshot(state)
		if _normalize(actual_snapshot) != _normalize(expected.state):
			_check(false, "state parity diverged at V1 tick %d" % int(expected.state.tick))
			print("EXPECTED STATE: ", JSON.stringify(expected.state))
			print("ACTUAL STATE:   ", JSON.stringify(actual_snapshot))
			break
		if _normalize(stepped.events) != _normalize(expected.events):
			_check(false, "event parity diverged at V1 tick %d" % int(expected.state.tick))
			print("EXPECTED EVENTS: ", JSON.stringify(expected.events))
			print("ACTUAL EVENTS:   ", JSON.stringify(stepped.events))
			break

	_check(str(state.mode) == "RESULT", "reference reaches RESULT without injected victory")
	_check(int(state.tick) == 68, "reference completes on tick 68")
	_check(int(state.metrics.rejectedCount) == 0, "reference produces no rejected items")
	_check(int(state.metrics.itemsEmitted) == 6 and int(state.metrics.itemsMoved) == 24, "item movement totals match V1")
	_check(int(state.metrics.modeShiftCount) == 5, "processor shifts five times like V1")
	_check(LevelScoring.stars(level, state) == 3, "V1 scoring contract awards three stars")

	var l01_entry: Dictionary = campaign.campaign.levels[0]
	var l01_level: Dictionary = l01_entry.definition
	var l01_trace: Array = l01_entry.trace
	var l01_state: Dictionary = ShiftSimulation.start(ShiftSimulation.create_state(l01_level, l01_level.referenceComponents)).state
	var l01_parity: bool = _normalize(ShiftSimulation.snapshot(l01_state)) == _normalize(l01_trace[0].state)
	for trace_index in range(1, l01_trace.size()):
		var l01_step: Dictionary = ShiftSimulation.step(l01_state)
		l01_state = l01_step.state
		var l01_expected: Dictionary = l01_trace[trace_index]
		if _normalize(ShiftSimulation.snapshot(l01_state)) != _normalize(l01_expected.state) or _normalize(l01_step.events) != _normalize(l01_expected.events):
			l01_parity = false
			print("L01 parity diverged at tick ", l01_state.tick)
			break
	_check(l01_parity and str(l01_state.mode) == "RESULT", "L01 state snapshots and events match V1 at every tick")

	var paused: Dictionary = ShiftSimulation.pause(ShiftSimulation.start(ShiftSimulation.create_state(level, reference)).state).state
	var paused_tick := int(paused.tick)
	_check(ShiftSimulation.step(paused).state.tick == paused_tick, "PAUSED does not advance a simulation tick")
	var resumed: Dictionary = ShiftSimulation.resume(paused).state
	_check(ShiftSimulation.step(resumed).state.tick == paused_tick + 1, "Resume advances exactly one tick")
	var reset_state: Dictionary = ShiftSimulation.reset(state).state
	_check(str(reset_state.mode) == "EDITING" and int(reset_state.tick) == 0, "Reset returns to clean editing state")
	_check(reset_state.layout.components == state.layout.components, "Reset preserves the factory layout")
	_check(not LevelDataScript.validate({"schemaVersion": 99}).ok, "unknown data schema is rejected")
	_check(not LevelDataScript.validate({"schemaVersion": 1, "level": {"id": "L01"}}).ok, "wrong level contract is rejected")
	_test_editor(level)
	_test_alternative_layouts(level)
	_finish()

func _test_editor(level: Dictionary) -> void:
	var editor: RefCounted = FactoryEditorScript.new(level)
	_check(not editor.validate_factory().ok, "disconnected empty factory cannot start")
	_check(editor.choose_tool("CONVEYOR").ok, "conveyor tool is available")
	var before := int(editor.inventory.CONVEYOR)
	_check(not editor.place(Vector2i(0, 3)).ok and int(editor.inventory.CONVEYOR) == before, "occupied fixed cell does not consume inventory")
	_check(not editor.place(Vector2i(8, 3)).ok and int(editor.inventory.CONVEYOR) == before, "out-of-grid placement does not consume inventory")
	_check(editor.choose_tool("PROCESSOR").ok, "Processor tool is available")
	var processor_result: Dictionary = editor.place(Vector2i(3, 3))
	_check(processor_result.ok, "Processor placement succeeds in a free cell")
	var processor_id := str(processor_result.component.id)
	_check(not editor.configure_processor(processor_id, []).ok, "empty Processor rules are rejected")
	_check(not editor.configure_processor(processor_id, [{"when": "BLUE_BLANK", "then": "PRESS"}, {"when": "AMBER_BLANK", "then": "CUT"}]).ok, "incompatible Processor recipes are rejected")
	_check(editor.configure_processor(processor_id, [{"when": "BLUE_BLANK", "then": "CUT"}, {"when": "AMBER_BLANK", "then": "PRESS"}]).ok, "canonical Processor rules save")
	editor.choose_tool("CONVEYOR")
	for x in [1, 2, 4]:
		_check(editor.place(Vector2i(x, 3)).ok, "conveyor placement at x=%d succeeds" % x)
	_check(editor.validate_factory().ok, "configured L02 line passes factory validation")
	var conveyor_count := int(editor.inventory.CONVEYOR)
	editor.select_cell(Vector2i(1, 3))
	_check(editor.remove_selected().ok and int(editor.inventory.CONVEYOR) == conveyor_count + 1, "removal returns the piece to inventory")
	var component_count: int = editor.components.size()
	editor.place(Vector2i(1, 3))
	_check(editor.components.size() == component_count and int(editor.inventory.CONVEYOR) == conveyor_count + 1, "clicking without a selected tool does not place a piece")

func _test_alternative_layouts(level: Dictionary) -> void:
	for processor_x in [1, 2, 3, 4]:
		var components: Array = level.fixedComponents.duplicate(true)
		var processor := {"id": "p-%d" % processor_x, "type": "PROCESSOR", "isFixed": false, "position": {"x": processor_x, "y": 3}, "direction": "E", "defaultMode": "CUT", "rules": [{"when": "BLUE_BLANK", "then": "CUT"}, {"when": "AMBER_BLANK", "then": "PRESS"}]}
		components.append(processor)
		var belt_index := 0
		for x in [1, 2, 3, 4]:
			if x == processor_x: continue
			components.append({"id": "c-%d" % belt_index, "type": "CONVEYOR", "isFixed": false, "position": {"x": x, "y": 3}, "direction": "E"})
			belt_index += 1
		var state: Dictionary = ShiftSimulation.start(ShiftSimulation.create_state(level, components)).state
		for tick in range(100):
			if str(state.mode) != "RUNNING": break
			state = ShiftSimulation.step(state).state
		_check(str(state.mode) == "RESULT", "L02 Processor placement at x=%d completes" % processor_x)
		_check(int(state.tick) == 68 and LevelScoring.stars(level, state) == 3, "L02 Processor placement at x=%d retains reference timing and score" % processor_x)

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures.append(message)
		push_error("FAIL: " + message)

func _normalize(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[key] = _normalize(value[key])
		return result
	if value is Array:
		var result: Array = []
		for entry: Variant in value:
			result.append(_normalize(entry))
		return result
	if typeof(value) == TYPE_FLOAT and is_equal_approx(float(value), round(float(value))):
		return int(round(float(value)))
	return value

func _finish() -> void:
	if failures.is_empty():
		print("PASS: SHIFTWORKS Godot V2 tests completed with no failures.")
		quit(0)
	else:
		push_error("%d Godot test(s) failed." % failures.size())
		quit(1)

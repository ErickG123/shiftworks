class_name ShiftSimulation
extends RefCounted

const ItemCatalogScript = preload("res://domain/item_catalog.gd")

static func create_state(level: Dictionary, components: Array) -> Dictionary:
	var slots: Array = []
	var processors: Array = []
	var sources: Array = []
	var source_components: Array = []
	var processor_components: Array = []
	var slot_components: Array = []
	for component_variant: Variant in components:
		var component: Dictionary = component_variant
		var kind := str(component.get("type", ""))
		if kind in ["CONVEYOR", "PROCESSOR"]:
			slot_components.append(component)
			slots.append({"componentId": str(component.id), "item": null})
		if kind == "PROCESSOR":
			processor_components.append(component)
			processors.append({
				"componentId": str(component.id), "mode": str(component.get("defaultMode", "CUT")),
				"phase": "IDLE", "ticksRemaining": 0, "targetMode": null, "itemId": null,
			})
		if kind == "SOURCE":
			source_components.append(component)
			sources.append({
				"componentId": str(component.id), "emissionOrdinal": 0,
				"nextDueTick": int(component.get("intervalTicks", 10)), "pending": false,
			})
	var goals: Array = []
	for goal: Dictionary in level.get("goals", []):
		goals.append({"goal": goal.duplicate(true), "delivered": 0})
	return {
		"tick": 0, "mode": "EDITING",
		"layout": {
			"levelId": str(level.id), "width": int(level.width), "height": int(level.height),
			"components": components.duplicate(true), "obstacles": level.get("obstacles", []).duplicate(true),
			"goals": level.get("goals", []).duplicate(true), "referenceLayoutId": str(level.get("referenceLayoutId", "")),
		},
		"slots": slots, "processors": processors, "diverters": [], "buffers": [],
		"splitters": [], "assemblers": [], "sources": sources,
		"goals": goals, "diagnostics": [],
		"metrics": {
			"itemsEmitted": 0, "itemsMoved": 0, "itemsProducedByType": _empty_item_counts(),
			"itemsDeliveredByOutput": {}, "rejectedCount": 0, "modeShiftCount": 0,
			"piecesUsed": components.filter(func(c: Dictionary) -> bool: return not bool(c.get("isFixed", false))).size(),
		},
	}

static func start(state: Dictionary) -> Dictionary:
	var next := _reset_runtime(state, "RUNNING")
	return {"ok": true, "state": next}

static func pause(state: Dictionary) -> Dictionary:
	if str(state.mode) != "RUNNING":
		return {"ok": false, "state": state, "error": "INVALID_TRANSITION"}
	var next := state.duplicate(true)
	next.mode = "PAUSED"
	return {"ok": true, "state": next}

static func resume(state: Dictionary) -> Dictionary:
	if str(state.mode) != "PAUSED":
		return {"ok": false, "state": state, "error": "INVALID_TRANSITION"}
	var next := state.duplicate(true)
	next.mode = "RUNNING"
	return {"ok": true, "state": next}

static func edit(state: Dictionary) -> Dictionary:
	if str(state.mode) == "EDITING":
		return {"ok": false, "state": state, "error": "INVALID_TRANSITION"}
	return {"ok": true, "state": _reset_runtime(state, "EDITING")}

static func reset(state: Dictionary) -> Dictionary:
	return {"ok": true, "state": _reset_runtime(state, "EDITING")}

static func snapshot(state: Dictionary) -> Dictionary:
	return {
		"tick": state.tick, "mode": state.mode, "slots": state.slots,
		"processors": state.processors, "diverters": state.diverters, "buffers": state.buffers,
		"splitters": state.splitters, "assemblers": state.assemblers,
		"sources": state.sources, "goals": state.goals,
		"diagnostics": state.diagnostics, "metrics": state.metrics,
	}

static func step(state: Dictionary) -> Dictionary:
	if str(state.mode) != "RUNNING":
		return {"state": state, "events": []}
	var next: Dictionary = state.duplicate(true)
	var tick := int(state.tick) + 1
	var events: Array = []
	var layout: Dictionary = state.layout
	var components: Array = layout.components
	var component_by_id: Dictionary = {}
	var component_by_cell: Dictionary = {}
	for component: Dictionary in components:
		component_by_id[component.id] = component
		component_by_cell[_cell_key(component.position)] = component
	var slot_indexes: Dictionary = {}
	for i in range(next.slots.size()):
		slot_indexes[str(next.slots[i].componentId)] = i
	var processor_indexes: Dictionary = {}
	for i in range(next.processors.size()):
		processor_indexes[str(next.processors[i].componentId)] = i
	var diagnostics: Dictionary = {}
	for diagnostic: Dictionary in state.diagnostics:
		if str(diagnostic.reason) == "RULE_MISSING":
			diagnostics[_diagnostic_key(diagnostic)] = diagnostic.duplicate(true)
	var previous_diagnostics: Dictionary = {}
	for diagnostic: Dictionary in state.diagnostics:
		previous_diagnostics[_diagnostic_key(diagnostic)] = diagnostic
	var pending_blocked: Array = []
	var goal_progress: Array = next.goals
	var metrics: Dictionary = next.metrics
	var delivered_by_output: Dictionary = metrics.itemsDeliveredByOutput
	var produced_by_type: Dictionary = metrics.itemsProducedByType
	var emitted_count := 0
	var moved_count := 0
	var shift_count := 0
	var rejected_count := 0

	# Match V1: advance timers before taking the transport occupancy snapshot.
	for processor_index in range(next.processors.size()):
		var runtime: Dictionary = next.processors[processor_index]
		if str(runtime.phase) not in ["SHIFTING", "PROCESSING"] or int(runtime.ticksRemaining) < 1:
			continue
		var remaining := int(runtime.ticksRemaining) - 1
		if remaining > 0:
			runtime.ticksRemaining = remaining
			continue
		if str(runtime.phase) == "SHIFTING" and runtime.get("targetMode") != null:
			var target_mode := str(runtime.targetMode)
			runtime.mode = target_mode
			runtime.targetMode = null
			runtime.phase = "PROCESSING"
			runtime.ticksRemaining = 3
			_push_event(events, tick, {"kind": "MODE_SHIFT_COMPLETED", "componentId": runtime.componentId, "itemId": str(runtime.itemId), "mode": target_mode})
			_push_event(events, tick, {"kind": "PROCESS_STARTED", "componentId": runtime.componentId, "itemId": str(runtime.itemId)})
		elif str(runtime.phase) == "PROCESSING":
			var slot_index: int = int(slot_indexes[runtime.componentId])
			var item: Variant = next.slots[slot_index].item
			if item is Dictionary and runtime.get("itemId") != null:
				var product := _processor_output(str(item.type), str(runtime.mode))
				item.type = product
				next.slots[slot_index].item = item
				runtime.phase = "READY"
				runtime.ticksRemaining = 0
				runtime.targetMode = null
				_push_event(events, tick, {"kind": "PROCESS_COMPLETED", "componentId": runtime.componentId, "itemId": str(runtime.itemId), "itemType": product})
		next.processors[processor_index] = runtime

	var occupied_at_snapshot: Dictionary = {}
	for slot: Dictionary in state.slots:
		if slot.item != null:
			occupied_at_snapshot[str(slot.componentId)] = true
	var proposals: Array = []
	var transport: Array = []
	for component: Dictionary in components:
		var kind := str(component.type)
		if kind == "CONVEYOR":
			transport.append(component)
		elif kind == "PROCESSOR":
			var pi: int = int(processor_indexes[component.id])
			if str(next.processors[pi].phase) == "READY":
				transport.append(component)
	transport.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _component_less(a, b)
	)
	for source_component: Dictionary in transport:
		var source_index: int = int(slot_indexes[source_component.id])
		var item_variant: Variant = next.slots[source_index].item
		if not item_variant is Dictionary:
			continue
		var destination := _downstream(source_component, component_by_cell)
		if destination.is_empty():
			pending_blocked.append({"componentId": source_component.id, "itemId": str(item_variant.id), "reason": "NO_PORT"})
			continue
		if str(destination.type) != "OUTPUT" and occupied_at_snapshot.has(str(destination.id)):
			pending_blocked.append({"componentId": source_component.id, "itemId": str(item_variant.id), "reason": "DESTINATION_OCCUPIED"})
			continue
		proposals.append({
			"sourceId": str(source_component.id), "destinationId": str(destination.id),
			"source": source_component.position, "destination": destination.position,
			"item": item_variant.duplicate(true), "destinationType": str(destination.type),
		})
	proposals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _proposal_less(a, b)
	)
	var reserved: Dictionary = {}
	var accepted: Array = []
	for proposal: Dictionary in proposals:
		var destination_id := str(proposal.destinationId)
		if reserved.has(destination_id):
			pending_blocked.append({"componentId": proposal.sourceId, "itemId": str(proposal.item.id), "reason": "DESTINATION_RESERVED"})
		else:
			reserved[destination_id] = true
			accepted.append(proposal)

	for proposal: Dictionary in accepted:
		var source_index: int = int(slot_indexes[proposal.sourceId])
		next.slots[source_index].item = null
		_push_event(events, tick, {"kind": "ITEM_MOVED", "componentId": proposal.sourceId, "destinationId": proposal.destinationId, "itemId": str(proposal.item.id)})
		moved_count += 1
		if str(proposal.destinationType) == "OUTPUT":
			var output: Dictionary = component_by_id[proposal.destinationId]
			var consume := _consume_output(output, proposal.item, goal_progress, delivered_by_output)
			rejected_count += int(consume.rejected)
			for event: Dictionary in consume.events:
				_push_event(events, tick, event)
		else:
			var destination_index: int = int(slot_indexes[proposal.destinationId])
			next.slots[destination_index].item = proposal.item.duplicate(true)
		if processor_indexes.has(str(proposal.sourceId)):
			var source_processor: Dictionary = next.processors[int(processor_indexes[proposal.sourceId])]
			source_processor.phase = "IDLE"
			source_processor.ticksRemaining = 0
			source_processor.targetMode = null
			source_processor.itemId = null

	# Sources emit only after accepted transfers, matching the V1 phase order.
	for source_index in range(next.sources.size()):
		var source_runtime: Dictionary = next.sources[source_index]
		if tick < int(source_runtime.nextDueTick):
			continue
		var source_component: Dictionary = component_by_id[source_runtime.componentId]
		var source_destination := _downstream(source_component, component_by_cell)
		if source_destination.is_empty():
			pending_blocked.append({"componentId": source_component.id, "itemId": "", "reason": "NO_PORT"})
			source_runtime.pending = true
			next.sources[source_index] = source_runtime
			continue
		var item_type := str(source_component.sequence[int(source_runtime.emissionOrdinal) % source_component.sequence.size()])
		var item_id := "%s:%d" % [str(source_component.id), int(source_runtime.emissionOrdinal)]
		var item := {"id": item_id, "type": item_type, "sequence": int(source_runtime.emissionOrdinal), "bornTick": tick, "route": null}
		if str(source_destination.type) == "OUTPUT":
			_push_event(events, tick, {"kind": "ITEM_EMITTED", "componentId": source_component.id, "item": item})
			emitted_count += 1
			var direct_consume := _consume_output(source_destination, item, goal_progress, delivered_by_output)
			rejected_count += int(direct_consume.rejected)
			for event: Dictionary in direct_consume.events:
				_push_event(events, tick, event)
		else:
			var destination_index: int = int(slot_indexes[source_destination.id])
			if next.slots[destination_index].item != null:
				source_runtime.pending = true
				pending_blocked.append({"componentId": source_component.id, "itemId": item_id, "reason": "SOURCE_BLOCKED"})
				next.sources[source_index] = source_runtime
				continue
			next.slots[destination_index].item = item
			_push_event(events, tick, {"kind": "ITEM_EMITTED", "componentId": source_component.id, "item": item})
			emitted_count += 1
			source_runtime.emissionOrdinal = int(source_runtime.emissionOrdinal) + 1
			source_runtime.nextDueTick = tick + int(source_component.intervalTicks)
			source_runtime.pending = false
			next.sources[source_index] = source_runtime

	# Machine admission occurs after sources emit, so input accepted on this tick gets no timer decrement.
	for processor_component: Dictionary in components:
		if str(processor_component.type) != "PROCESSOR":
			continue
		var pi: int = int(processor_indexes[processor_component.id])
		var runtime: Dictionary = next.processors[pi]
		if str(runtime.phase) != "IDLE":
			continue
		var slot_index: int = int(slot_indexes[processor_component.id])
		var admitted: Variant = next.slots[slot_index].item
		if not admitted is Dictionary:
			continue
		var rule: Dictionary = _processor_rule(processor_component, str(admitted.type))
		if rule.is_empty():
			runtime.phase = "RULE_MISSING"
			runtime.itemId = str(admitted.id)
			diagnostics[_diagnostic_key({"componentId": processor_component.id, "itemId": admitted.id})] = {"componentId": str(processor_component.id), "itemId": str(admitted.id), "reason": "RULE_MISSING"}
			_push_event(events, tick, {"kind": "RULE_MISSING", "componentId": str(processor_component.id), "itemId": str(admitted.id), "itemType": str(admitted.type)})
			continue
		var desired_mode := str(rule.then)
		runtime.itemId = str(admitted.id)
		if str(runtime.mode) == desired_mode:
			runtime.phase = "PROCESSING"
			runtime.ticksRemaining = 3
			_push_event(events, tick, {"kind": "PROCESS_STARTED", "componentId": str(processor_component.id), "itemId": str(admitted.id)})
		else:
			runtime.phase = "SHIFTING"
			runtime.ticksRemaining = 2
			runtime.targetMode = desired_mode
			_push_event(events, tick, {"kind": "MODE_SHIFT_STARTED", "componentId": str(processor_component.id), "itemId": str(admitted.id), "mode": desired_mode})
		next.processors[pi] = runtime

	var blocked_keys: Dictionary = {}
	for blocked: Dictionary in pending_blocked:
		var key := _diagnostic_key(blocked)
		blocked_keys[key] = blocked
	for key: String in blocked_keys.keys():
		var diagnostic: Dictionary = blocked_keys[key]
		diagnostics[key] = diagnostic
		if not previous_diagnostics.has(key) or str(previous_diagnostics[key].reason) != str(diagnostic.reason):
			var event_data: Dictionary = {"kind": "BLOCKED", "componentId": str(diagnostic.componentId), "reason": str(diagnostic.reason)}
			if diagnostic.has("itemId"):
				event_data.itemId = str(diagnostic.itemId)
			_push_event(events, tick, event_data)

	for event: Dictionary in events:
		if str(event.kind) == "PROCESS_COMPLETED" and event.has("itemType"):
			var product := str(event.itemType)
			produced_by_type[product] = int(produced_by_type.get(product, 0)) + 1
		if str(event.kind) == "MODE_SHIFT_STARTED":
			shift_count += 1

	next.tick = tick
	next.goals = goal_progress
	next.diagnostics = diagnostics.values()
	next.diagnostics.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.componentId) < str(b.componentId) if str(a.componentId) != str(b.componentId) else str(a.get("itemId", "")) < str(b.get("itemId", ""))
	)
	next.metrics = metrics
	metrics.itemsEmitted = int(metrics.itemsEmitted) + emitted_count
	metrics.itemsMoved = int(metrics.itemsMoved) + moved_count
	metrics.itemsProducedByType = produced_by_type
	metrics.itemsDeliveredByOutput = delivered_by_output
	metrics.rejectedCount = int(metrics.rejectedCount) + rejected_count
	metrics.modeShiftCount = int(metrics.modeShiftCount) + shift_count
	var complete := true
	for progress: Dictionary in goal_progress:
		if int(progress.delivered) < int(progress.goal.quantity):
			complete = false
	if complete and not goal_progress.is_empty():
		next.mode = "RESULT"
	return {"state": next, "events": events}

static func _reset_runtime(state: Dictionary, mode: String) -> Dictionary:
	var level: Dictionary = {
		"id": str(state.layout.levelId), "width": int(state.layout.width), "height": int(state.layout.height),
		"obstacles": state.layout.obstacles, "goals": state.layout.goals,
		"referenceLayoutId": state.layout.referenceLayoutId,
	}
	var next := create_state(level, state.layout.components)
	next.mode = mode
	return next

static func _empty_item_counts() -> Dictionary:
	var counts: Dictionary = {}
	for item_type: String in ItemCatalogScript.TYPES:
		counts[item_type] = 0
	return counts

static func _push_event(events: Array, tick: int, payload: Dictionary) -> void:
	var event := payload.duplicate(true)
	event.tick = tick
	event.sequence = events.size()
	events.append(event)

static func _cell_key(position: Dictionary) -> String:
	return "%d,%d" % [int(position.x), int(position.y)]

static func _direction_offset(direction: String) -> Vector2i:
	match direction:
		"N": return Vector2i(0, -1)
		"E": return Vector2i(1, 0)
		"S": return Vector2i(0, 1)
		"W": return Vector2i(-1, 0)
	return Vector2i.ZERO

static func _downstream(component: Dictionary, component_by_cell: Dictionary) -> Dictionary:
	var direction := str(component.direction)
	var offset := _direction_offset(direction)
	var target_position := {"x": int(component.position.x) + offset.x, "y": int(component.position.y) + offset.y}
	var target: Variant = component_by_cell.get(_cell_key(target_position), {})
	if not target is Dictionary or target.is_empty() or str(target.direction) != direction:
		return {}
	return target

static func _component_less(a: Dictionary, b: Dictionary) -> bool:
	if int(a.position.y) != int(b.position.y): return int(a.position.y) < int(b.position.y)
	if int(a.position.x) != int(b.position.x): return int(a.position.x) < int(b.position.x)
	return str(a.id) < str(b.id)

static func _proposal_less(a: Dictionary, b: Dictionary) -> bool:
	var ad: Dictionary = a.destination
	var bd: Dictionary = b.destination
	var asrc: Dictionary = a.source
	var bsrc: Dictionary = b.source
	if int(ad.y) != int(bd.y): return int(ad.y) < int(bd.y)
	if int(ad.x) != int(bd.x): return int(ad.x) < int(bd.x)
	if int(asrc.y) != int(bsrc.y): return int(asrc.y) < int(bsrc.y)
	if int(asrc.x) != int(bsrc.x): return int(asrc.x) < int(bsrc.x)
	if int(a.item.sequence) != int(b.item.sequence): return int(a.item.sequence) < int(b.item.sequence)
	return str(a.item.id) < str(b.item.id)

static func _diagnostic_key(diagnostic: Dictionary) -> String:
	return "%s:%s" % [str(diagnostic.componentId), str(diagnostic.get("itemId", ""))]

static func _processor_rule(component: Dictionary, item_type: String) -> Dictionary:
	for rule: Dictionary in component.get("rules", []):
		if str(rule.when) == item_type:
			return rule
	return {}

static func _processor_output(item_type: String, mode: String) -> String:
	if item_type == "BLUE_BLANK" and mode == "CUT": return "CUT_PLATE"
	if item_type == "AMBER_BLANK" and mode == "PRESS": return "PRESSED_BLOCK"
	return item_type

static func _consume_output(output: Dictionary, item: Dictionary, goals: Array, delivered: Dictionary) -> Dictionary:
	var events: Array = []
	var accepted: Array = output.get("acceptedTypes", [])
	var goal_index := -1
	for index in range(goals.size()):
		var goal: Dictionary = goals[index].goal
		if str(goal.outputId) == str(output.id) and str(goal.itemType) == str(item.type) and int(goals[index].delivered) < int(goal.quantity):
			goal_index = index
			break
	if str(item.type) not in accepted:
		events.append({"kind": "ITEM_REJECTED", "componentId": str(output.id), "itemId": str(item.id), "itemType": str(item.type), "reason": "WRONG_TYPE"})
		return {"events": events, "rejected": 1}
	if goals.is_empty():
		delivered[output.id] = int(delivered.get(output.id, 0)) + 1
		events.append({"kind": "ITEM_DELIVERED", "componentId": str(output.id), "itemId": str(item.id), "itemType": str(item.type), "goalOutputId": str(output.id)})
		return {"events": events, "rejected": 0}
	if goal_index < 0:
		events.append({"kind": "ITEM_REJECTED", "componentId": str(output.id), "itemId": str(item.id), "itemType": str(item.type), "reason": "NO_GOAL"})
		return {"events": events, "rejected": 1}
	var progress: Dictionary = goals[goal_index]
	progress.delivered = int(progress.delivered) + 1
	goals[goal_index] = progress
	delivered[output.id] = int(delivered.get(output.id, 0)) + 1
	events.append({"kind": "ITEM_DELIVERED", "componentId": str(output.id), "itemId": str(item.id), "itemType": str(item.type), "goalOutputId": str(progress.goal.outputId)})
	if int(progress.delivered) == int(progress.goal.quantity):
		events.append({"kind": "GOAL_COMPLETED", "outputId": str(output.id), "itemType": str(item.type)})
	return {"events": events, "rejected": 0}

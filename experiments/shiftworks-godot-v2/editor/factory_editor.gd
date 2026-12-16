class_name FactoryEditor
extends RefCounted

const DIRECTIONS: Array[String] = ["N", "E", "S", "W"]

var level: Dictionary
var components: Array = []
var inventory: Dictionary = {}
var selected_tool := ""
var selected_component_id := ""
var ghost_direction := "E"
var next_piece_id := 1

func _init(level_data: Dictionary) -> void:
	level = level_data
	components = level_data.fixedComponents.duplicate(true)
	inventory = level_data.inventory.duplicate(true)

func choose_tool(tool_type: String) -> Dictionary:
	if tool_type not in ["SELECT", "CONVEYOR", "PROCESSOR"]:
		return _error("tool_unavailable")
	if tool_type != "SELECT" and int(inventory.get(tool_type, 0)) <= 0:
		return _error("inventory_empty")
	selected_tool = "" if tool_type == "SELECT" else tool_type
	selected_component_id = ""
	return {"ok": true}

func rotate_active() -> void:
	if selected_component_id != "":
		for index in range(components.size()):
			if str(components[index].id) == selected_component_id and not bool(components[index].get("isFixed", false)):
				var component: Dictionary = components[index].duplicate(true)
				component.direction = _next_direction(str(component.direction))
				components[index] = component
				return
	ghost_direction = _next_direction(ghost_direction)

func place(cell: Vector2i) -> Dictionary:
	if selected_tool == "":
		return select_cell(cell)
	if not _inside(cell):
		return _error("outside_grid")
	if _component_at(cell) != -1:
		return _error("cell_occupied")
	var type := selected_tool
	if int(inventory.get(type, 0)) <= 0:
		return _error("inventory_empty")
	var component: Dictionary = {
		"id": "piece-%02d" % next_piece_id,
		"type": type,
		"isFixed": false,
		"position": {"x": cell.x, "y": cell.y},
		"direction": ghost_direction,
	}
	if type == "PROCESSOR":
		component.defaultMode = "CUT"
		component.rules = []
	components.append(component)
	inventory[type] = int(inventory[type]) - 1
	selected_component_id = str(component.id)
	next_piece_id += 1
	return {"ok": true, "component": component}

func select_cell(cell: Vector2i) -> Dictionary:
	selected_tool = ""
	selected_component_id = ""
	var index := _component_at(cell)
	if index < 0:
		return {"ok": true, "component": {}}
	selected_component_id = str(components[index].id)
	return {"ok": true, "component": components[index]}

func configure_processor(component_id: String, rules: Array) -> Dictionary:
	for index in range(components.size()):
		if str(components[index].id) != component_id:
			continue
		if str(components[index].type) != "PROCESSOR":
			return _error("not_a_processor")
		if not _valid_rules(rules):
			return _error("invalid_processor_rules")
		var updated: Dictionary = components[index].duplicate(true)
		updated.rules = rules.duplicate(true)
		components[index] = updated
		return {"ok": true, "component": updated}
	return _error("component_missing")

func remove_selected() -> Dictionary:
	if selected_component_id == "":
		return _error("nothing_selected")
	for index in range(components.size()):
		var component: Dictionary = components[index]
		if str(component.id) != selected_component_id:
			continue
		if bool(component.get("isFixed", false)):
			return _error("fixed_component")
		components.remove_at(index)
		inventory[str(component.type)] = int(inventory.get(str(component.type), 0)) + 1
		selected_component_id = ""
		return {"ok": true}
	return _error("component_missing")

func validate_factory() -> Dictionary:
	var cells: Dictionary = {}
	var processor_count := 0
	for component: Dictionary in components:
		var position: Dictionary = component.position
		if not _inside(Vector2i(int(position.x), int(position.y))):
			return _error("outside_grid")
		var key := "%d,%d" % [int(position.x), int(position.y)]
		if cells.has(key):
			return _error("cell_occupied")
		cells[key] = component
		if str(component.type) == "PROCESSOR":
			processor_count += 1
		if not bool(component.get("isFixed", false)) and str(component.type) == "PROCESSOR" and not _valid_rules(component.get("rules", [])):
			return _error("invalid_processor_rules")
	if processor_count != 1:
		return _error("processor_required")
	var source: Dictionary = _find_component("source-1")
	var dock: Dictionary = _find_component("dock")
	if source.is_empty() or dock.is_empty() or str(source.direction) != "E" or str(dock.direction) != "E":
		return _error("source_or_dock_disconnected")
	var source_x := int(source.position.x)
	var dock_x := int(dock.position.x)
	if int(source.position.y) != int(dock.position.y) or dock_x <= source_x + 1:
		return _error("source_or_dock_disconnected")
	for x in range(source_x + 1, dock_x):
		var component: Dictionary = cells.get("%d,%d" % [x, int(source.position.y)], {})
		if component.is_empty() or str(component.direction) != "E":
			return _error("line_disconnected")
	return {"ok": true}

func get_processor() -> Dictionary:
	for component: Dictionary in components:
		if str(component.type) == "PROCESSOR":
			return component
	return {}

func get_selected_component() -> Dictionary:
	for component: Dictionary in components:
		if str(component.id) == selected_component_id:
			return component
	return {}

func _valid_rules(rules: Array) -> bool:
	if rules.size() != 2:
		return false
	var seen: Dictionary = {}
	for rule: Dictionary in rules:
		var input := str(rule.get("when", ""))
		var mode := str(rule.get("then", ""))
		if input not in ["BLUE_BLANK", "AMBER_BLANK"] or mode not in ["CUT", "PRESS"] or seen.has(input):
			return false
		if (input == "BLUE_BLANK" and mode != "CUT") or (input == "AMBER_BLANK" and mode != "PRESS"):
			return false
		seen[input] = true
	return seen.has("BLUE_BLANK") and seen.has("AMBER_BLANK")

func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < int(level.width) and cell.y < int(level.height)

func _component_at(cell: Vector2i) -> int:
	for index in range(components.size()):
		var position: Dictionary = components[index].position
		if int(position.x) == cell.x and int(position.y) == cell.y:
			return index
	return -1

func _find_component(component_id: String) -> Dictionary:
	for component: Dictionary in components:
		if str(component.id) == component_id:
			return component
	return {}

func _next_direction(direction: String) -> String:
	var index := DIRECTIONS.find(direction)
	return DIRECTIONS[(index + 1) % DIRECTIONS.size()]

func _error(code: String) -> Dictionary:
	return {"ok": false, "error": code}

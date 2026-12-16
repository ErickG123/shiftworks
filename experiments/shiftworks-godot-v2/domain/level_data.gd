class_name LevelData
extends RefCounted

const EXPECTED_SCHEMA_VERSION := 1
const EXPECTED_LEVEL_ID := "L02"

static func load_canonical(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "canonical_file_missing"}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {"ok": false, "error": "invalid_json_object"}
	return validate(parsed)

static func validate(root: Dictionary) -> Dictionary:
	if int(root.get("schemaVersion", -1)) != EXPECTED_SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}
	var level: Variant = root.get("level")
	if not level is Dictionary:
		return {"ok": false, "error": "missing_level"}
	if str(level.get("id", "")) != EXPECTED_LEVEL_ID:
		return {"ok": false, "error": "unexpected_level_id"}
	if int(level.get("width", 0)) != 8 or int(level.get("height", 0)) != 8:
		return {"ok": false, "error": "invalid_grid_dimensions"}
	var inventory: Variant = level.get("inventory")
	if not inventory is Dictionary or int(inventory.get("CONVEYOR", -1)) != 10 or int(inventory.get("PROCESSOR", -1)) != 1:
		return {"ok": false, "error": "invalid_inventory_contract"}
	var goals: Variant = level.get("goals")
	if not goals is Array or goals.size() != 2:
		return {"ok": false, "error": "invalid_goal_contract"}
	var reference: Variant = level.get("referenceComponents")
	if not reference is Array or reference.size() != 6:
		return {"ok": false, "error": "invalid_reference_layout"}
	if not root.get("trace", []) is Array or root.get("trace", []).size() < 2:
		return {"ok": false, "error": "missing_reference_trace"}
	return {"ok": true, "artifact": root, "level": level}

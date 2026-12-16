class_name CampaignData
extends RefCounted

const SCHEMA_VERSION := 1
const EXPECTED_LEVEL_COUNT := 20
const EXPECTED_SECTOR_COUNT := 5

static func load_canonical(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "campaign_file_missing"}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {"ok": false, "error": "invalid_campaign_json"}
	return validate(parsed)

static func validate(root: Dictionary) -> Dictionary:
	if int(root.get("schemaVersion", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_campaign_schema"}
	var levels: Variant = root.get("levels")
	var sectors: Variant = root.get("sectors")
	var progression: Variant = root.get("progression")
	var equipment: Variant = root.get("editableEquipment")
	var processor_recipes: Variant = root.get("processorRecipes")
	var assembler_recipes: Variant = root.get("assemblerRecipes")
	var achievements: Variant = root.get("achievementDefinitions")
	if not levels is Array or levels.size() != EXPECTED_LEVEL_COUNT:
		return {"ok": false, "error": "invalid_campaign_level_count"}
	if not sectors is Array or sectors.size() != EXPECTED_SECTOR_COUNT:
		return {"ok": false, "error": "invalid_campaign_sector_count"}
	if not progression is Array or progression.size() != EXPECTED_LEVEL_COUNT:
		return {"ok": false, "error": "invalid_campaign_progression"}
	if not equipment is Array or equipment.size() != 8 or not processor_recipes is Array or not assembler_recipes is Array or not achievements is Array:
		return {"ok": false, "error": "invalid_campaign_catalogs"}
	var ids := {}
	for entry_variant: Variant in levels:
		if not entry_variant is Dictionary:
			return {"ok": false, "error": "invalid_campaign_level"}
		var entry: Dictionary = entry_variant
		var definition: Variant = entry.get("definition")
		var trace: Variant = entry.get("trace")
		var final: Variant = entry.get("final")
		if not definition is Dictionary or not trace is Array or not final is Dictionary:
			return {"ok": false, "error": "incomplete_campaign_level"}
		var level_id := str(definition.get("id", ""))
		if level_id not in _expected_level_ids() or ids.has(level_id):
			return {"ok": false, "error": "invalid_campaign_level_id"}
		if int(definition.get("width", 0)) <= 0 or int(definition.get("height", 0)) <= 0:
			return {"ok": false, "error": "invalid_campaign_grid"}
		if not definition.get("referenceComponents") is Array or not definition.get("goals") is Array or not definition.get("inventory") is Dictionary:
			return {"ok": false, "error": "invalid_campaign_contract"}
		if trace.is_empty() or str(final.get("mode", "")) != "RESULT":
			return {"ok": false, "error": "missing_campaign_reference_result"}
		var last: Variant = trace.back()
		if not last is Dictionary or not last.get("state") is Dictionary:
			return {"ok": false, "error": "invalid_campaign_trace"}
		if int(last.state.get("tick", -1)) != int(final.get("tick", -2)):
			return {"ok": false, "error": "campaign_trace_tick_mismatch"}
		ids[level_id] = true
	return {"ok": true, "campaign": root}

static func _expected_level_ids() -> Array[String]:
	var ids: Array[String] = []
	for number in range(1, EXPECTED_LEVEL_COUNT + 1):
		ids.append("L%02d" % number)
	return ids

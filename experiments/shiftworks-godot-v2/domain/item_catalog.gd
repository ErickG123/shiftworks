class_name ItemCatalog
extends RefCounted

const TYPES: Array[String] = [
	"BLUE_BLANK", "AMBER_BLANK", "CUT_PLATE", "PRESSED_BLOCK", "COPPER_BLANK",
	"COPPER_STRIP", "INSULATOR", "CIRCUIT", "FRAME", "CONTROL_MODULE", "AUTOMATION_UNIT",
]

const DISPLAY_PT: Dictionary = {
	"BLUE_BLANK": "Bloco azul", "AMBER_BLANK": "Bloco âmbar",
	"CUT_PLATE": "Placa cortada", "PRESSED_BLOCK": "Bloco prensado",
}
const DISPLAY_EN: Dictionary = {
	"BLUE_BLANK": "Blue blank", "AMBER_BLANK": "Amber blank",
	"CUT_PLATE": "Cut plate", "PRESSED_BLOCK": "Pressed block",
}
const COLORS: Dictionary = {
	"BLUE_BLANK": Color("#3196e8"), "AMBER_BLANK": Color("#f0a33a"),
	"CUT_PLATE": Color("#7fd5ff"), "PRESSED_BLOCK": Color("#ffcf72"),
}

static func display_name(item_type: String, english: bool = false) -> String:
	var names: Dictionary = DISPLAY_EN if english else DISPLAY_PT
	return str(names.get(item_type, item_type.replace("_", " ").capitalize()))

static func color(item_type: String) -> Color:
	return COLORS.get(item_type, Color("#b5c4d2"))

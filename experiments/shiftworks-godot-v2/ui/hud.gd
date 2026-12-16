extends CanvasLayer

const LevelScoringScript = preload("res://domain/scoring.gd")
const ItemCatalogScript = preload("res://domain/item_catalog.gd")

signal tool_selected(tool_type: String)
signal start_requested
signal pause_requested
signal resume_requested
signal step_requested
signal reset_requested
signal edit_requested
signal remove_requested
signal rules_requested(rules: Array)

var _level: Dictionary = {}
var _inventory: Dictionary = {}
var _english := false
var _last_state: Dictionary = {}
var _root: Control
var _header: Panel
var _objectives: PanelContainer
var _toolbar: PanelContainer
var _title_label: Label
var _instruction_label: Label
var _objective_label: Label
var _status_label: Label
var _stats_label: Label
var _conveyor_button: Button
var _processor_button: Button
var _start_button: Button
var _step_button: Button
var _remove_button: Button
var _language_button: Button
var _inspector: PanelContainer
var _blue_rule: OptionButton
var _amber_rule: OptionButton
var _result_panel: PanelContainer
var _result_label: Label
var _toast_label: Label

func _ready() -> void:
	_build_ui()

func initialize(level: Dictionary, inventory: Dictionary, english: bool = false) -> void:
	_level = level
	_inventory = inventory.duplicate(true)
	_english = english
	_title_label.text = "L02 - One Machine, Two Jobs" if _english else "L02 - Uma máquina, dois trabalhos"
	_instruction_label.text = "Connect Source > SHIFT Processor > Conveyors > Dock. Set BLUE to CUT and AMBER to PRESS." if _english else "Ligue Origem > Processador SHIFT > Esteiras > Doca. Configure AZUL para CORTAR e AMBAR para PRENSAR."
	_refresh_inventory()
	objective_text([])

func update_inventory(inventory: Dictionary) -> void:
	_inventory = inventory.duplicate(true)
	_refresh_inventory()

func update_state(state: Dictionary) -> void:
	_last_state = state
	var mode := str(state.get("mode", "EDITING"))
	var metrics: Dictionary = state.get("metrics", {})
	var goals: Array = state.get("goals", [])
	var lines: Array[String] = []
	for progress: Dictionary in goals:
		var goal: Dictionary = progress.goal
		lines.append("%s  %d / %d" % [_item_name(str(goal.itemType)), int(progress.delivered), int(goal.quantity)])
	_objective_label.text = "OBJETIVOS\n%s" % "\n".join(lines)
	_stats_label.text = "TICK %03d  •  %s\nMovidos: %d   Rejeitados: %d   SHIFT: %d" % [int(state.get("tick", 0)), _mode_name(mode), int(metrics.get("itemsMoved", 0)), int(metrics.get("rejectedCount", 0)), int(metrics.get("modeShiftCount", 0))]
	if mode == "RUNNING":
		_start_button.text = "Pausar" if not _english else "Pause"
		_start_button.disabled = false
		_step_button.disabled = true
		_remove_button.disabled = true
	elif mode == "PAUSED":
		_start_button.text = "Retomar" if not _english else "Resume"
		_start_button.disabled = false
		_step_button.disabled = false
		_remove_button.disabled = true
	else:
		_start_button.text = "Iniciar produção" if not _english else "Start production"
		_start_button.disabled = mode == "RESULT"
		_step_button.disabled = true
		_remove_button.disabled = false
	if mode == "RESULT":
		var stars := LevelScoringScript.stars(_level, state)
		_result_label.text = ("FASE CONCLUÍDA\n%s\n%d estrelas\n%d ticks • %d peças • %d rejeições" if not _english else "LEVEL COMPLETE\n%s\n%d stars\n%d ticks • %d pieces • %d rejects") % [_goals_result(goals), stars, int(state.tick), int(metrics.piecesUsed), int(metrics.rejectedCount)]
		_result_panel.visible = true
	else:
		_result_panel.visible = false

func show_processor(component: Dictionary) -> void:
	_inspector.visible = not component.is_empty() and str(component.get("type", "")) == "PROCESSOR"
	_remove_button.disabled = bool(component.get("isFixed", false)) if not component.is_empty() else true
	if _inspector.visible:
		var rules: Array = component.get("rules", [])
		_blue_rule.select(_rule_index(rules, "BLUE_BLANK"))
		_amber_rule.select(_rule_index(rules, "AMBER_BLANK"))

func show_error(code: String) -> void:
	var messages: Dictionary = {
		"inventory_empty": "Sem peças disponíveis" if not _english else "No pieces available",
		"cell_occupied": "Essa célula está ocupada" if not _english else "That cell is occupied",
		"outside_grid": "Escolha uma célula do tabuleiro" if not _english else "Choose a board cell",
		"invalid_processor_rules": "Regras incompatíveis: Azul→Cortar e Âmbar→Prensar" if not _english else "Invalid rules: Blue→Cut and Amber→Press",
		"line_disconnected": "A linha precisa ligar a origem à doca" if not _english else "Connect the source to the dock",
		"source_or_dock_disconnected": "Origem e doca precisam estar alinhadas" if not _english else "Align the source and dock",
		"processor_required": "Posicione um Processador SHIFT na linha" if not _english else "Place a SHIFT Processor in the line",
		"processor_missing": "Configure as duas regras do Processador" if not _english else "Configure both Processor rules",
		"not_a_processor": "Selecione o Processador SHIFT" if not _english else "Select the SHIFT Processor",
		"nothing_selected": "Selecione uma peça para remover" if not _english else "Select a piece to remove",
		"fixed_component": "A origem e a doca não podem ser removidas" if not _english else "The source and dock are fixed",
		"tool_unavailable": "Ferramenta indisponível nesta fase" if not _english else "Tool unavailable in this level",
	}
	_toast_label.text = str(messages.get(code, code))
	_toast_label.visible = true
	get_tree().create_timer(2.4).timeout.connect(func() -> void: if is_instance_valid(_toast_label): _toast_label.visible = false)

func announce(message: String) -> void:
	_status_label.text = message

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_header = Panel.new()
	_header.name = "Header"
	_header.position = Vector2(20, 18)
	_header.size = Vector2(520, 155)
	_header.add_theme_stylebox_override("panel", _style(Color("#141f2b", 0.94)))
	_root.add_child(_header)
	var header_box := _vbox(_header)
	header_box.position = Vector2(14, 10)
	header_box.size = Vector2(492, 160)
	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 12)
	header_box.add_child(brand_row)
	var brand := _label("SHIFTWORKS   /   GODOT EXPERIMENTAL", 14, Color("#71d7c2"))
	brand_row.add_child(brand)
	_language_button = _button("EN", 70)
	_language_button.pressed.connect(func() -> void: set_language(not _english))
	brand_row.add_child(_language_button)
	_title_label = _label("L02 - Uma máquina, dois trabalhos", 23, Color("#f1f6f8"))
	header_box.add_child(_title_label)
	_instruction_label = _label("Objetivo da fase", 13, Color("#b4c6d3"))
	_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_box.add_child(_instruction_label)
	_stats_label = _label("TICK 000  •  EDITANDO", 13, Color("#eff5f6"))
	header_box.add_child(_stats_label)

	_objectives = _panel(_root, "Objectives", Rect2(1148, 18, 270, 170))
	_objective_label = _label("OBJETIVOS", 14, Color("#f1f6f8"))
	_objective_label.position = Vector2(16, 14)
	_objective_label.size = Vector2(238, 142)
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objectives.add_child(_objective_label)

	_toolbar = _panel(_root, "Toolbar", Rect2(20, 730, 1398, 150))
	var tools := FlowContainer.new()
	tools.position = Vector2(14, 10)
	tools.size = Vector2(1368, 92)
	tools.add_theme_constant_override("separation", 8)
	_toolbar.add_child(tools)
	_conveyor_button = _button("Esteira (10)", 150)
	_conveyor_button.pressed.connect(func() -> void: tool_selected.emit("CONVEYOR"))
	tools.add_child(_conveyor_button)
	_processor_button = _button("Processador SHIFT (1)", 208)
	_processor_button.pressed.connect(func() -> void: tool_selected.emit("PROCESSOR"))
	tools.add_child(_processor_button)
	var select_button := _button("Selecionar", 118)
	select_button.pressed.connect(func() -> void: tool_selected.emit("SELECT"))
	tools.add_child(select_button)
	var rotate_button := _button("Girar  R", 105)
	rotate_button.pressed.connect(func() -> void: tool_selected.emit("ROTATE"))
	tools.add_child(rotate_button)
	_remove_button = _button("Remover", 100)
	_remove_button.disabled = true
	_remove_button.pressed.connect(func() -> void: remove_requested.emit())
	tools.add_child(_remove_button)
	_start_button = _button("Iniciar produção", 170)
	_start_button.pressed.connect(func() -> void: start_requested.emit())
	tools.add_child(_start_button)
	_step_button = _button("+1 tick", 100)
	_step_button.disabled = true
	_step_button.pressed.connect(func() -> void: step_requested.emit())
	tools.add_child(_step_button)
	var edit_button := _button("Editar fábrica", 148)
	edit_button.pressed.connect(func() -> void: edit_requested.emit())
	tools.add_child(edit_button)
	var reset_button := _button("Reiniciar", 100)
	reset_button.pressed.connect(func() -> void: reset_requested.emit())
	tools.add_child(reset_button)
	var help := _label("WASD mover câmera   •   Q/E girar visão   •   R girar peça   •   Scroll zoom   •   Esc cancelar", 13, Color("#b7cad5"))
	help.position = Vector2(17, 118)
	help.size = Vector2(1348, 22)
	_toolbar.add_child(help)

	_inspector = _panel(_root, "ProcessorInspector", Rect2(1125, 210, 293, 250))
	_inspector.visible = false
	var inspector_box := _vbox(_inspector)
	inspector_box.add_child(_label("REGRAS DO PROCESSADOR SHIFT", 14, Color("#7fe0cb")))
	inspector_box.add_child(_label("Quando entra Bloco azul", 13, Color("#d5e0e6")))
	_blue_rule = _option(["Cortar > Placa cortada", "Prensar > Bloco prensado"])
	inspector_box.add_child(_blue_rule)
	inspector_box.add_child(_label("Quando entra Bloco âmbar", 13, Color("#d5e0e6")))
	_amber_rule = _option(["Prensar > Bloco prensado", "Cortar > Placa cortada"])
	inspector_box.add_child(_amber_rule)
	var save_rules := _button("Salvar regras", 240)
	save_rules.pressed.connect(_save_rules)
	inspector_box.add_child(save_rules)

	_toast_label = _label("", 18, Color("#ffd4d4"))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-240, 176)
	_toast_label.size = Vector2(480, 52)
	_toast_label.add_theme_stylebox_override("normal", _style(Color("#692e3b")))
	_toast_label.visible = false
	_root.add_child(_toast_label)

	_status_label = _label("Editando a fábrica", 1, Color("#d2e0e8"))
	_status_label.visible = false
	_root.add_child(_status_label)

	_result_panel = _panel(_root, "Results", Rect2(390, 275, 660, 340))
	_result_panel.visible = false
	_result_label = _label("FASE CONCLUÍDA", 24, Color("#f3f7f7"))
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_label.add_theme_font_size_override("font_size", 23)
	_result_panel.add_child(_result_label)
	_root.resized.connect(_layout_ui)
	_layout_ui()

func _layout_ui() -> void:
	if not is_instance_valid(_root): return
	var viewport_size := _root.size
	var width := viewport_size.x
	var height := viewport_size.y
	_header.position = Vector2(18, 16)
	_header.size = Vector2(minf(555, width - 310), 195)
	var header_box := _header.get_child(0) as VBoxContainer
	if header_box:
		header_box.position = Vector2(14, 10)
		header_box.size = Vector2(_header.size.x - 28, _header.size.y - 20)
	_objectives.position = Vector2(width - 286, 16)
	_objectives.size = Vector2(268, 168)
	_toolbar.position = Vector2(18, height - 168)
	_toolbar.size = Vector2(width - 36, 150)
	var tools := _toolbar.get_child(0) as FlowContainer
	if tools:
		tools.size = Vector2(_toolbar.size.x - 28, 92)
	var help := _toolbar.get_child(1) as Label
	if help:
		help.position = Vector2(16, 118)
		help.size = Vector2(_toolbar.size.x - 30, 22)
	_inspector.position = Vector2(width - 306, 204)
	_inspector.size = Vector2(288, 260)
	_result_panel.position = Vector2((width - 660) * 0.5, (height - 340) * 0.5)

func _refresh_inventory() -> void:
	if not is_instance_valid(_conveyor_button): return
	_conveyor_button.text = ("Conveyor (%d)" if _english else "Esteira (%d)") % int(_inventory.get("CONVEYOR", 0))
	_processor_button.text = ("SHIFT Processor (%d)" if _english else "Processador SHIFT (%d)") % int(_inventory.get("PROCESSOR", 0))
	_conveyor_button.disabled = int(_inventory.get("CONVEYOR", 0)) <= 0
	_processor_button.disabled = int(_inventory.get("PROCESSOR", 0)) <= 0

func _save_rules() -> void:
	var blue_then := "CUT" if _blue_rule.selected == 0 else "PRESS"
	var amber_then := "PRESS" if _amber_rule.selected == 0 else "CUT"
	rules_requested.emit([
		{"when": "BLUE_BLANK", "then": blue_then},
		{"when": "AMBER_BLANK", "then": amber_then},
	])

func _rule_index(rules: Array, input_type: String) -> int:
	for rule: Dictionary in rules:
		if str(rule.get("when", "")) == input_type:
			if input_type == "BLUE_BLANK": return 0 if str(rule.get("then", "")) == "CUT" else 1
			return 0 if str(rule.get("then", "")) == "PRESS" else 1
	return 0

func _goals_result(goals: Array) -> String:
	var names: Array[String] = []
	for progress: Dictionary in goals:
		names.append("%d/%d %s" % [int(progress.delivered), int(progress.goal.quantity), _item_name(str(progress.goal.itemType))])
	return "   •   ".join(names)

func _item_name(item_type: String) -> String:
	return ItemCatalogScript.display_name(item_type, _english)

func _mode_name(mode: String) -> String:
	var values: Dictionary = {"EDITING": "EDITANDO", "RUNNING": "PRODUZINDO", "PAUSED": "PAUSADO", "RESULT": "CONCLUÍDO"}
	var en_values: Dictionary = {"EDITING": "EDITING", "RUNNING": "RUNNING", "PAUSED": "PAUSED", "RESULT": "COMPLETE"}
	return str((en_values if _english else values).get(mode, mode))

func _panel(parent: Control, node_name: String, rect: Rect2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _style(Color("#141f2b", 0.94)))
	parent.add_child(panel)
	return panel

func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#496273")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _vbox(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	parent.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return box

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 42)
	button.add_theme_stylebox_override("normal", _style(Color("#253b4c")))
	button.add_theme_stylebox_override("hover", _style(Color("#31566b")))
	button.add_theme_stylebox_override("pressed", _style(Color("#246857")))
	button.add_theme_color_override("font_color", Color("#f2f6f8"))
	button.add_theme_font_size_override("font_size", 13)
	return button

func _option(values: Array[String]) -> OptionButton:
	var option := OptionButton.new()
	for value: String in values:
		option.add_item(value)
	option.custom_minimum_size = Vector2(245, 36)
	return option

func objective_text(goals: Array) -> void:
	if goals.is_empty():
		_objective_label.text = "OBJETIVOS\n3 Placas cortadas\n3 Blocos prensados" if not _english else "GOALS\n3 Cut plates\n3 Pressed blocks"

func set_language(english: bool) -> void:
	_english = english
	_language_button.text = "PT-BR" if english else "EN"
	initialize(_level, _inventory, english)
	if not _last_state.is_empty():
		update_state(_last_state)

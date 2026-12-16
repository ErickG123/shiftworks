extends CanvasLayer

const Tokens = preload("res://ui/design_tokens.gd")
const ThemeFactory = preload("res://ui/industrial_theme.gd")
const Scoring = preload("res://domain/scoring.gd")
const ItemCatalog = preload("res://domain/item_catalog.gd")
const StarFilled = preload("res://ui/star-filled.svg")
const StarEmpty = preload("res://ui/star-empty.svg")

signal tool_selected(tool_type: String)
signal start_requested
signal step_requested
signal reset_requested
signal edit_requested
signal remove_requested
signal rules_requested(rules: Array)
signal play_requested
signal menu_requested

var _level: Dictionary = {}
var _inventory: Dictionary = {}
var _english := false
var _last_state: Dictionary = {}
var _root: Control
var _header: Panel
var _objectives: PanelContainer
var _toolbar: Panel
var _inspector: PanelContainer
var _result_panel: PanelContainer
var _result_scrim: ColorRect
var _menu_panel: Panel
var _restart_panel: PanelContainer
var _title_label: Label
var _instruction_label: Label
var _status_label: Label
var _objective_label: Label
var _stats_label: Label
var _result_label: Label
var _result_goal_label: Label
var _result_stats_label: Label
var _stars_row: HBoxContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _conveyor_button: Button
var _processor_button: Button
var _select_button: Button
var _remove_button: Button
var _start_button: Button
var _step_button: Button
var _edit_button: Button
var _reset_button: Button
var _language_button: Button
var _blue_rule: OptionButton
var _amber_rule: OptionButton

func _ready() -> void:
	_build_ui()

func initialize(level: Dictionary, inventory: Dictionary, english: bool = false) -> void:
	_level = level
	_inventory = inventory.duplicate(true)
	_english = english
	_title_label.text = "%s  /  %s" % [str(level.get("id", "L02")), str(level.get("title", "One Machine, Two Jobs" if english else "Uma máquina, dois trabalhos"))]
	_instruction_label.text = "One factory. Two recipes." if english else "Uma fábrica. Duas receitas."
	_refresh_inventory()
	if not _last_state.is_empty():
		update_state(_last_state)
	_update_language()

func update_inventory(inventory: Dictionary) -> void:
	_inventory = inventory.duplicate(true)
	_refresh_inventory()

func update_state(state: Dictionary) -> void:
	_last_state = state
	var mode := str(state.get("mode", "EDITING"))
	var metrics: Dictionary = state.get("metrics", {})
	var goals: Array = state.get("goals", [])
	var objective_lines: Array[String] = []
	for progress: Dictionary in goals:
		var goal: Dictionary = progress.goal
		objective_lines.append("%s    %d / %d" % [_item_name(str(goal.itemType)), int(progress.delivered), int(goal.quantity)])
	_objective_label.text = ("OBJECTIVES\n%s" if _english else "OBJETIVOS\n%s") % "\n".join(objective_lines)
	_status_label.text = _mode_name(mode)
	_stats_label.text = ("Tick %03d   |   %d moved   |   %d rejects   |   %d shifts" if _english else "Tick %03d   |   %d movidos   |   %d rejeitados   |   %d shifts") % [int(state.get("tick", 0)), int(metrics.get("itemsMoved", 0)), int(metrics.get("rejectedCount", 0)), int(metrics.get("modeShiftCount", 0))]
	var editing := mode == "EDITING"
	_conveyor_button.disabled = not editing or int(_inventory.get("CONVEYOR", 0)) <= 0
	_processor_button.disabled = not editing or int(_inventory.get("PROCESSOR", 0)) <= 0
	_select_button.disabled = not editing
	_remove_button.disabled = not editing
	_step_button.disabled = mode != "PAUSED"
	_start_button.disabled = mode == "RESULT"
	_start_button.text = ("Pausar" if not _english else "Pause") if mode == "RUNNING" else ("Retomar" if not _english else "Resume") if mode == "PAUSED" else ("Produzir" if not _english else "Start")
	_edit_button.disabled = mode == "EDITING" or mode == "RUNNING"
	_toolbar.visible = mode != "RESULT"
	if mode == "RESULT":
		_show_results(state, goals, metrics)
	else:
		_result_scrim.visible = false
		_result_panel.visible = false
		_inspector.visible = _inspector.visible and mode == "EDITING"

func show_processor(component: Dictionary) -> void:
	_inspector.visible = not component.is_empty() and str(component.get("type", "")) == "PROCESSOR" and str(_last_state.get("mode", "EDITING")) != "RESULT"
	_remove_button.disabled = not component.is_empty() and bool(component.get("isFixed", false))
	if _inspector.visible:
		var rules: Array = component.get("rules", [])
		_blue_rule.select(_rule_index(rules, "BLUE_BLANK"))
		_amber_rule.select(_rule_index(rules, "AMBER_BLANK"))

func show_error(code: String) -> void:
	var messages: Dictionary = {
		"inventory_empty": "Sem peças disponíveis" if not _english else "No pieces available",
		"cell_occupied": "Essa célula está ocupada" if not _english else "That cell is occupied",
		"outside_grid": "Escolha uma célula do tabuleiro" if not _english else "Choose a board cell",
		"invalid_processor_rules": "Configure AZUL para CORTAR e ÂMBAR para PRENSAR" if not _english else "Set BLUE to CUT and AMBER to PRESS",
		"line_disconnected": "Ligue a origem à doca com uma rota contínua" if not _english else "Connect source to dock with a continuous route",
		"source_or_dock_disconnected": "Origem e doca precisam estar alinhadas" if not _english else "Align the source and dock",
		"processor_required": "Posicione o Processador SHIFT na rota" if not _english else "Place the SHIFT Processor on the route",
		"processor_missing": "Configure as duas regras do Processador" if not _english else "Configure both Processor rules",
		"not_a_processor": "Selecione o Processador SHIFT" if not _english else "Select the SHIFT Processor",
		"nothing_selected": "Selecione uma peça para remover" if not _english else "Select a piece to remove",
		"fixed_component": "Origem e doca são fixas" if not _english else "Source and dock are fixed",
		"tool_unavailable": "Equipamento indisponível nesta fase" if not _english else "Equipment unavailable in this level",
	}
	_toast_label.text = str(messages.get(code, code))
	_toast_panel.visible = true
	get_tree().create_timer(2.4).timeout.connect(func() -> void: if is_instance_valid(_toast_panel): _toast_panel.visible = false)

func announce(message: String) -> void:
	_status_label.text = message

func set_menu_visible(visible: bool) -> void:
	_menu_panel.visible = visible
	_header.visible = not visible
	_objectives.visible = not visible
	_toolbar.visible = not visible
	_inspector.visible = false if visible else _inspector.visible
	if visible:
		(_menu_panel.get_child(0).get_child(3) as Button).grab_focus()
	else:
		_conveyor_button.grab_focus()

func set_language(english: bool) -> void:
	_english = english
	_update_language()
	initialize(_level, _inventory, english)

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "IndustrialHUD"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = ThemeFactory.create()
	add_child(_root)

	_header = Panel.new()
	_header.name = "Header"
	_header.add_theme_stylebox_override("panel", _panel_style(Tokens.PANEL))
	_root.add_child(_header)
	var header_box := VBoxContainer.new()
	header_box.name = "HeaderContent"
	header_box.add_theme_constant_override("separation", 3)
	_header.add_child(header_box)
	var header_top := HBoxContainer.new()
	header_top.add_theme_constant_override("separation", 8)
	header_box.add_child(header_top)
	var brand := _label("SHIFTWORKS", 12, Tokens.TURQUOISE)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_top.add_child(brand)
	_language_button = _button("Mudar idioma", 112)
	_language_button.pressed.connect(func() -> void: set_language(not _english))
	header_top.add_child(_language_button)
	var menu_button := _button("Menu", 70)
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	header_top.add_child(menu_button)
	_title_label = _label("L02 - Uma máquina, dois trabalhos", 20, Tokens.TEXT)
	header_box.add_child(_title_label)
	_instruction_label = _label("Uma fábrica. Duas receitas.", 12, Tokens.TEXT_MUTED)
	header_box.add_child(_instruction_label)
	_status_label = _label("EDITANDO", 12, Tokens.SUCCESS)
	header_box.add_child(_status_label)
	_stats_label = _label("Tick 000   |   0 movidos   |   0 rejeitados", 12, Tokens.TEXT_MUTED)
	header_box.add_child(_stats_label)

	_objectives = _panel(_root, "Objectives")
	_objective_label = _label("OBJETIVOS", 14, Tokens.TEXT)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objectives.add_child(_objective_label)

	_toolbar = Panel.new()
	_toolbar.name = "FactoryControls"
	_toolbar.add_theme_stylebox_override("panel", _panel_style(Tokens.PANEL))
	_root.add_child(_toolbar)
	var tool_row := HBoxContainer.new()
	tool_row.name = "BuildTools"
	tool_row.position = Vector2(12, 8)
	tool_row.add_theme_constant_override("separation", 7)
	_toolbar.add_child(tool_row)
	_conveyor_button = _button("Esteira (10)", 122)
	_conveyor_button.tooltip_text = "Esteira: transporta uma peça por tick. Atalho de rotação: R."
	_conveyor_button.pressed.connect(func() -> void: tool_selected.emit("CONVEYOR"))
	tool_row.add_child(_conveyor_button)
	_processor_button = _button("Processor SHIFT (1)", 170)
	_processor_button.tooltip_text = "Processor SHIFT: corta BLUE_BLANK e prensa AMBER_BLANK conforme as regras."
	_processor_button.pressed.connect(func() -> void: tool_selected.emit("PROCESSOR"))
	tool_row.add_child(_processor_button)
	_select_button = _button("Selecionar", 98)
	_select_button.pressed.connect(func() -> void: tool_selected.emit("SELECT"))
	tool_row.add_child(_select_button)
	var rotate_button := _button("Girar peça  R", 102)
	rotate_button.tooltip_text = "R também gira o equipamento selecionado."
	rotate_button.pressed.connect(func() -> void: tool_selected.emit("ROTATE"))
	tool_row.add_child(rotate_button)
	_remove_button = _button("Remover", 84)
	_remove_button.disabled = true
	_remove_button.pressed.connect(func() -> void: remove_requested.emit())
	tool_row.add_child(_remove_button)
	var action_row := HBoxContainer.new()
	action_row.name = "SimulationControls"
	action_row.position = Vector2(12, 54)
	action_row.add_theme_constant_override("separation", 7)
	_toolbar.add_child(action_row)
	_start_button = _button("Produzir", 134)
	_start_button.pressed.connect(func() -> void: start_requested.emit())
	action_row.add_child(_start_button)
	_step_button = _button("+1 tick", 82)
	_step_button.disabled = true
	_step_button.pressed.connect(func() -> void: step_requested.emit())
	action_row.add_child(_step_button)
	_edit_button = _button("Editar fábrica", 122)
	_edit_button.pressed.connect(func() -> void: edit_requested.emit())
	action_row.add_child(_edit_button)
	_reset_button = _button("Reiniciar", 88)
	_reset_button.pressed.connect(_show_restart_confirmation)
	action_row.add_child(_reset_button)

	_inspector = _panel(_root, "ProcessorInspector")
	_inspector.visible = false
	var inspector_box := VBoxContainer.new()
	inspector_box.add_theme_constant_override("separation", 7)
	_inspector.add_child(inspector_box)
	inspector_box.add_child(_label("PROCESSOR SHIFT", 14, Tokens.TURQUOISE))
	inspector_box.add_child(_label("Quando entra Bloco azul", 12, Tokens.TEXT_MUTED))
	_blue_rule = _option(["Cortar > Placa cortada", "Prensar > Bloco prensado"])
	inspector_box.add_child(_blue_rule)
	inspector_box.add_child(_label("Quando entra Bloco âmbar", 12, Tokens.TEXT_MUTED))
	_amber_rule = _option(["Prensar > Bloco prensado", "Cortar > Placa cortada"])
	inspector_box.add_child(_amber_rule)
	var save_rules := _button("Salvar regras", 238)
	save_rules.pressed.connect(_save_rules)
	inspector_box.add_child(save_rules)

	_result_scrim = ColorRect.new()
	_result_scrim.name = "ResultScrim"
	_result_scrim.color = Color(0.025, 0.055, 0.08, 0.42)
	_result_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_scrim.visible = false
	_root.add_child(_result_scrim)
	_result_panel = _panel(_root, "FactoryComplete")
	_result_panel.visible = false
	var result_box := VBoxContainer.new()
	result_box.name = "ResultContent"
	result_box.add_theme_constant_override("separation", 12)
	_result_panel.add_child(result_box)
	_result_label = _label("FÁBRICA CONCLUÍDA", 26, Tokens.TEXT)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(_result_label)
	_stars_row = HBoxContainer.new()
	_stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stars_row.add_theme_constant_override("separation", 12)
	result_box.add_child(_stars_row)
	_result_goal_label = _label("", 16, Tokens.SUCCESS)
	_result_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(_result_goal_label)
	_result_stats_label = _label("", 14, Tokens.TEXT_MUTED)
	_result_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(_result_stats_label)
	var result_actions := HBoxContainer.new()
	result_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	result_actions.add_theme_constant_override("separation", 10)
	result_box.add_child(result_actions)
	var replay_button := _button("Repetir fase", 148)
	replay_button.pressed.connect(func() -> void: reset_requested.emit())
	result_actions.add_child(replay_button)
	var result_menu_button := _button("Menu principal", 148)
	result_menu_button.pressed.connect(func() -> void: menu_requested.emit())
	result_actions.add_child(result_menu_button)

	_menu_panel = Panel.new()
	_menu_panel.name = "MainMenu"
	_menu_panel.add_theme_stylebox_override("panel", _panel_style(Tokens.PANEL))
	_root.add_child(_menu_panel)
	var menu_box := VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 12)
	menu_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_box.offset_left = 28
	menu_box.offset_top = 22
	menu_box.offset_right = -28
	menu_box.offset_bottom = -22
	_menu_panel.add_child(menu_box)
	var menu_title := _label("SHIFTWORKS", 34, Tokens.TEXT)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_box.add_child(menu_title)
	var menu_subtitle := _label("Automação industrial em miniatura", 16, Tokens.TURQUOISE)
	menu_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_box.add_child(menu_subtitle)
	var menu_note := _label("Esta versão inclui L02. A campanha completa ainda está em desenvolvimento.", 13, Tokens.TEXT_MUTED)
	menu_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(menu_note)
	var play_button := _button("Jogar L02", 190)
	play_button.pressed.connect(func() -> void: play_requested.emit())
	menu_box.add_child(play_button)
	_menu_panel.visible = true

	_restart_panel = _panel(_root, "ConfirmRestart")
	_restart_panel.visible = false
	var restart_box := VBoxContainer.new()
	restart_box.alignment = BoxContainer.ALIGNMENT_CENTER
	restart_box.add_theme_constant_override("separation", 12)
	restart_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	restart_box.offset_left = 24
	restart_box.offset_top = 20
	restart_box.offset_right = -24
	restart_box.offset_bottom = -20
	_restart_panel.add_child(restart_box)
	var restart_text := _label("Reiniciar a fase e perder esta tentativa?", 16, Tokens.TEXT)
	restart_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restart_box.add_child(restart_text)
	var restart_actions := HBoxContainer.new()
	restart_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	restart_actions.add_theme_constant_override("separation", 10)
	restart_box.add_child(restart_actions)
	var confirm_restart := _button("Reiniciar", 110)
	confirm_restart.pressed.connect(func() -> void: _restart_panel.visible = false; reset_requested.emit())
	restart_actions.add_child(confirm_restart)
	var cancel_restart := _button("Cancelar", 110)
	cancel_restart.pressed.connect(func() -> void: _restart_panel.visible = false)
	restart_actions.add_child(cancel_restart)

	_toast_panel = _panel(_root, "FeedbackToast")
	_toast_label = _label("", 14, Tokens.TEXT)
	_toast_panel.add_child(_toast_label)
	_toast_panel.visible = false
	_root.resized.connect(_layout_ui)
	_layout_ui()
	_update_language()

func _layout_ui() -> void:
	if not is_instance_valid(_root):
		return
	var width := _root.size.x
	var height := _root.size.y
	_header.position = Vector2(16, 14)
	_header.size = Vector2(minf(530, width - 310), 152)
	var header_box := _header.get_child(0) as VBoxContainer
	header_box.position = Vector2(12, 8)
	header_box.size = _header.size - Vector2(24, 16)
	_objectives.position = Vector2(width - 294, 14)
	_objectives.size = Vector2(278, 158)
	_toolbar.position = Vector2(16, height - 112)
	_toolbar.size = Vector2(width - 32, 100)
	var tool_row := _toolbar.get_node("BuildTools") as HBoxContainer
	tool_row.size = Vector2(_toolbar.size.x - 24, 40)
	var action_row := _toolbar.get_node("SimulationControls") as HBoxContainer
	action_row.size = Vector2(_toolbar.size.x - 24, 40)
	_inspector.position = Vector2(width - 310, 184)
	_inspector.size = Vector2(294, 260)
	_result_panel.size = Vector2(minf(620, width - 32), minf(380, height - 180))
	_result_panel.position = Vector2((width - _result_panel.size.x) * 0.5, (height - _result_panel.size.y) * 0.5)
	var result_box := _result_panel.get_child(0) as VBoxContainer
	result_box.position = Vector2(22, 18)
	result_box.size = _result_panel.size - Vector2(44, 36)
	_menu_panel.size = Vector2(minf(560, width - 32), 310)
	_menu_panel.position = Vector2((width - _menu_panel.size.x) * 0.5, (height - _menu_panel.size.y) * 0.5)
	var menu_box := _menu_panel.get_child(0) as VBoxContainer
	menu_box.offset_left = 28
	menu_box.offset_top = 22
	menu_box.offset_right = -28
	menu_box.offset_bottom = -22
	_restart_panel.size = Vector2(minf(520, width - 32), 180)
	_restart_panel.position = Vector2((width - _restart_panel.size.x) * 0.5, (height - _restart_panel.size.y) * 0.5)
	var restart_box := _restart_panel.get_child(0) as VBoxContainer
	restart_box.offset_left = 24
	restart_box.offset_top = 20
	restart_box.offset_right = -24
	restart_box.offset_bottom = -20
	_toast_panel.size = Vector2(minf(440, width - 32), 48)
	_toast_panel.position = Vector2((width - _toast_panel.size.x) * 0.5, 150)
	var toast_content := _toast_panel.get_child(0) as Label
	toast_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_content.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_content.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _show_results(state: Dictionary, goals: Array, metrics: Dictionary) -> void:
	var stars := Scoring.stars(_level, state)
	_result_label.text = "FASE CONCLUÍDA  /  %s" % str(_level.get("id", "L02")) if not _english else "FACTORY COMPLETE  /  %s" % str(_level.get("id", "L02"))
	_result_goal_label.text = _goals_result(goals)
	_result_stats_label.text = ("%d ticks     %d peças instaladas     %d rejeições     %d shifts" if not _english else "%d ticks     %d pieces installed     %d rejects     %d shifts") % [int(state.get("tick", 0)), int(metrics.get("piecesUsed", 0)), int(metrics.get("rejectedCount", 0)), int(metrics.get("modeShiftCount", 0))]
	for child: Node in _stars_row.get_children():
		child.queue_free()
	for index in range(3):
		var star := TextureRect.new()
		star.texture = StarFilled if index < stars else StarEmpty
		star.custom_minimum_size = Vector2(44, 44)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stars_row.add_child(star)
	_result_scrim.visible = true
	_result_panel.visible = true
	_toolbar.visible = false
	_inspector.visible = false
	(_result_panel.get_child(0).get_child(4).get_child(0) as Button).grab_focus()

func _show_restart_confirmation() -> void:
	_restart_panel.visible = true
	(_restart_panel.get_child(0).get_child(1).get_child(1) as Button).grab_focus()

func _refresh_inventory() -> void:
	if not is_instance_valid(_conveyor_button):
		return
	_conveyor_button.text = ("Conveyor (%d)" if _english else "Esteira (%d)") % int(_inventory.get("CONVEYOR", 0))
	_processor_button.text = ("SHIFT Processor (%d)" if _english else "Processor SHIFT (%d)") % int(_inventory.get("PROCESSOR", 0))
	_conveyor_button.disabled = int(_inventory.get("CONVEYOR", 0)) <= 0
	_processor_button.disabled = int(_inventory.get("PROCESSOR", 0)) <= 0

func _save_rules() -> void:
	var blue_then := "CUT" if _blue_rule.selected == 0 else "PRESS"
	var amber_then := "PRESS" if _amber_rule.selected == 0 else "CUT"
	rules_requested.emit([{"when": "BLUE_BLANK", "then": blue_then}, {"when": "AMBER_BLANK", "then": amber_then}])

func _rule_index(rules: Array, input_type: String) -> int:
	for rule: Dictionary in rules:
		if str(rule.get("when", "")) == input_type:
			if input_type == "BLUE_BLANK":
				return 0 if str(rule.get("then", "")) == "CUT" else 1
			return 0 if str(rule.get("then", "")) == "PRESS" else 1
	return 0

func _goals_result(goals: Array) -> String:
	var names: Array[String] = []
	for progress: Dictionary in goals:
		names.append("%s  %d/%d" % [_item_name(str(progress.goal.itemType)), int(progress.delivered), int(progress.goal.quantity)])
	return "     |     ".join(names)

func _item_name(item_type: String) -> String:
	return ItemCatalog.display_name(item_type, _english)

func _mode_name(mode: String) -> String:
	var values: Dictionary = {"EDITING": "EDITANDO", "RUNNING": "PRODUZINDO", "PAUSED": "PAUSADO", "RESULT": "CONCLUÍDO"}
	var en_values: Dictionary = {"EDITING": "EDITING", "RUNNING": "RUNNING", "PAUSED": "PAUSED", "RESULT": "COMPLETE"}
	return str((en_values if _english else values).get(mode, mode))

func _update_language() -> void:
	if not is_instance_valid(_language_button):
		return
	_language_button.text = "Switch to PT-BR" if _english else "Mudar para EN"
	_language_button.custom_minimum_size.x = 112

func _panel(parent: Control, node_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.add_theme_stylebox_override("panel", _panel_style(Tokens.PANEL))
	parent.add_child(panel)
	return panel

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.95)
	style.border_color = Tokens.BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(Tokens.RADIUS_PANEL)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, Tokens.BUTTON_HEIGHT)
	button.add_theme_font_size_override("font_size", 12)
	button.focus_mode = Control.FOCUS_ALL
	return button

func _option(values: Array[String]) -> OptionButton:
	var option := OptionButton.new()
	for value: String in values:
		option.add_item(value)
	option.custom_minimum_size = Vector2(248, 36)
	return option

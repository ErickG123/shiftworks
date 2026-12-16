extends Node3D

const LevelDataScript = preload("res://domain/level_data.gd")
const ShiftSimulation = preload("res://simulation/simulation_engine.gd")
const FactoryEditorScript = preload("res://editor/factory_editor.gd")
const BoardScene = preload("res://rendering/factory_board.tscn")
const CameraRigScene = preload("res://rendering/camera_rig.tscn")
const HudScript = preload("res://ui/gameplay_hud.gd")
const DesignTokens = preload("res://ui/design_tokens.gd")

const TICK_SECONDS := 0.25

var _level: Dictionary
var _editor: RefCounted
var _simulation_state: Dictionary = {}
var _board: Node3D
var _camera_rig: Node3D
var _camera: Camera3D
var _hud: CanvasLayer
var _accumulator := 0.0
var _english := false
var _main_menu := true
var _mouse_cell := Vector2i(-100, -100)

func _ready() -> void:
	print("Platform feature web=", OS.has_feature("web"), " name=", OS.get_name())
	_configure_lighting()
	var validation := LevelDataScript.load_canonical("res://data/canonical/l02.v1.json")
	if not validation.ok:
		push_error("Could not load canonical V1 L02 data: " + str(validation.error))
		return
	_level = validation.level
	_editor = FactoryEditorScript.new(_level)
	_board = BoardScene.instantiate()
	add_child(_board)
	_board.setup(_level, _editor.components)
	_camera_rig = CameraRigScene.instantiate()
	add_child(_camera_rig)
	_camera = _camera_rig.get_node("Camera3D") as Camera3D
	_hud = HudScript.new()
	add_child(_hud)
	_connect_ui()
	_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
	_hud.initialize(_level, _editor.inventory)
	_hud.update_state(_simulation_state)
	_hud.set_menu_visible(true)
	_announce_status("MENU")

func _configure_lighting() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = DesignTokens.GRAPHITE
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9db3c0")
	environment.ambient_light_energy = 0.4
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)
	var key_light := DirectionalLight3D.new()
	key_light.name = "FactoryKeyLight"
	key_light.rotation_degrees = Vector3(-48, -32, 0)
	key_light.light_color = Color("#ffe3ba")
	key_light.light_energy = 0.72
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 28.0
	add_child(key_light)
	var fill_light := OmniLight3D.new()
	fill_light.name = "FactoryFillLight"
	fill_light.position = Vector3(-3, 7, 4)
	fill_light.light_color = DesignTokens.TURQUOISE
	fill_light.light_energy = 0.2
	fill_light.omni_range = 20.0
	add_child(fill_light)
	var rim_light := OmniLight3D.new()
	rim_light.name = "FactoryRimLight"
	rim_light.position = Vector3(10, 6, -2)
	rim_light.light_color = DesignTokens.AMBER
	rim_light.light_energy = 0.18
	rim_light.omni_range = 18.0
	add_child(rim_light)

func _process(delta: float) -> void:
	if _main_menu or str(_simulation_state.get("mode", "")) != "RUNNING":
		_accumulator = 0.0
		return
	_accumulator += delta
	while _accumulator >= TICK_SECONDS and str(_simulation_state.mode) == "RUNNING":
		_accumulator -= TICK_SECONDS
		_advance_one_tick()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is OptionButton or focus is TextEdit:
		return
	if _main_menu:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_play_game()
		return
	if event.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E]:
		_camera_rig.handle_key(event.keycode)
		_update_ghost()
	elif event.keycode == KEY_R:
		if str(_simulation_state.get("mode", "EDITING")) == "EDITING":
			_editor.rotate_active()
			_redraw_editor()
	elif event.keycode == KEY_ESCAPE:
		_on_tool_selected("SELECT")
		_hud.show_processor({})
	elif event.keycode == KEY_SPACE:
		_toggle_simulation()
	elif event.keycode == KEY_F1:
		_english = not _english
		_hud.set_language(_english)
		_hud.update_state(_simulation_state)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera_rig.handle_wheel(event.button_index == MOUSE_BUTTON_WHEEL_UP)
			_update_ghost()
		elif event.button_index == MOUSE_BUTTON_LEFT and str(_simulation_state.get("mode", "")) == "EDITING":
			_handle_board_click(event.position)
	elif event is InputEventMouseMotion:
		_mouse_cell = _board.cell_from_screen(_camera, event.position)
		_update_ghost()

func _connect_ui() -> void:
	_hud.tool_selected.connect(_on_tool_selected)
	_hud.start_requested.connect(_toggle_simulation)
	_hud.step_requested.connect(_step_once)
	_hud.reset_requested.connect(_reset_simulation)
	_hud.edit_requested.connect(_edit_factory)
	_hud.remove_requested.connect(_remove_selected)
	_hud.rules_requested.connect(_save_processor_rules)
	_hud.play_requested.connect(_play_game)
	_hud.menu_requested.connect(_return_to_menu)

func _play_game() -> void:
	_main_menu = false
	_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
	_hud.set_menu_visible(false)
	_sync_views()

func _return_to_menu() -> void:
	_main_menu = true
	_accumulator = 0.0
	_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
	_hud.set_menu_visible(true)
	_announce_status("MENU")

func _handle_board_click(screen_position: Vector2) -> void:
	if _main_menu:
		return
	var cell: Vector2i = _board.cell_from_screen(_camera, screen_position)
	_mouse_cell = cell
	_board.set_selection(cell)
	if _editor.selected_tool != "":
		var result: Dictionary = _editor.place(cell)
		if not result.ok:
			_hud.show_error(str(result.error))
		else:
			var component: Dictionary = result.get("component", {})
			_hud.show_processor(component)
			_redraw_editor()
			_announce_status("Placed %s at %d,%d" % [str(component.type), cell.x, cell.y])
	else:
		var selected: Dictionary = _editor.select_cell(cell)
		var component: Dictionary = selected.get("component", {})
		_hud.show_processor(component)
		_board.update_factory(_editor.components, _simulation_state)
	_update_ghost()

func _on_tool_selected(tool_type: String) -> void:
	if tool_type == "ROTATE":
		_editor.rotate_active()
		_redraw_editor()
		return
	var result: Dictionary = _editor.choose_tool(tool_type)
	if not result.ok:
		_hud.show_error(str(result.error))
		return
	_hud.show_processor({})
	_update_ghost()

func _update_ghost() -> void:
	if not is_instance_valid(_board) or not is_instance_valid(_editor):
		return
	if _main_menu:
		_board.set_ghost("", "E", Vector2i(-1, -1), false)
		return
	var valid: bool = _mouse_cell.x >= 0 and _mouse_cell.y >= 0 and _mouse_cell.x < int(_level.width) and _mouse_cell.y < int(_level.height)
	if valid and _editor.selected_tool != "":
		valid = _editor._component_at(_mouse_cell) == -1 and int(_editor.inventory.get(_editor.selected_tool, 0)) > 0
	_board.set_ghost(str(_editor.selected_tool), str(_editor.ghost_direction), _mouse_cell, valid)

func _redraw_editor() -> void:
	_board.rebuild_components(_editor.components)
	_board.update_factory(_editor.components, _simulation_state)
	_hud.update_inventory(_editor.inventory)
	_hud.show_processor(_editor.get_selected_component())
	_update_ghost()

func _toggle_simulation() -> void:
	var mode := str(_simulation_state.get("mode", "EDITING"))
	if mode == "RUNNING":
		_simulation_state = ShiftSimulation.pause(_simulation_state).state
		_accumulator = 0.0
	elif mode == "PAUSED":
		_simulation_state = ShiftSimulation.resume(_simulation_state).state
	elif mode == "EDITING":
		var valid: Dictionary = _editor.validate_factory()
		if not valid.ok:
			_hud.show_error(str(valid.error))
			_announce_status(str(valid.error))
			return
		_simulation_state = ShiftSimulation.start(ShiftSimulation.create_state(_level, _editor.components)).state
	else:
		return
	_sync_views()

func _step_once() -> void:
	if str(_simulation_state.get("mode", "")) != "PAUSED":
		return
	var resumed: Dictionary = ShiftSimulation.resume(_simulation_state).state
	_simulation_state = ShiftSimulation.pause(ShiftSimulation.step(resumed).state).state
	if str(_simulation_state.mode) == "RESULT":
		_simulation_state.mode = "RESULT"
	_sync_views()

func _advance_one_tick() -> void:
	var result: Dictionary = ShiftSimulation.step(_simulation_state)
	_simulation_state = result.state
	_sync_views()

func _edit_factory() -> void:
	_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
	_accumulator = 0.0
	_sync_views()

func _reset_simulation() -> void:
	_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
	_accumulator = 0.0
	_sync_views()

func _remove_selected() -> void:
	var result: Dictionary = _editor.remove_selected()
	if not result.ok:
		_hud.show_error(str(result.error))
	else:
		_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
		_redraw_editor()
		_sync_views()

func _save_processor_rules(rules: Array) -> void:
	var result: Dictionary = _editor.configure_processor(_editor.selected_component_id, rules)
	if not result.ok:
		_hud.show_error(str(result.error))
		return
	_simulation_state = ShiftSimulation.create_state(_level, _editor.components)
	_board.rebuild_components(_editor.components)
	_hud.show_processor(_editor.get_processor())
	_sync_views()
	_hud.announce("Processor rules saved")

func _sync_views() -> void:
	_board.update_factory(_editor.components, _simulation_state)
	_hud.update_inventory(_editor.inventory)
	_hud.update_state(_simulation_state)
	_announce_status()

func _announce_status(custom: String = "") -> void:
	if OS.get_name() != "Web":
		return
	var status := custom
	if status.is_empty() and _main_menu:
		status = "MENU"
	if status.is_empty():
		status = "%s, tick %d. %d of 3 cut plates and %d of 3 pressed blocks delivered." % [str(_simulation_state.get("mode", "EDITING")), int(_simulation_state.get("tick", 0)), int(_simulation_state.get("goals", [])[0].get("delivered", 0)) if _simulation_state.get("goals", []).size() > 0 else 0, int(_simulation_state.get("goals", [])[1].get("delivered", 0)) if _simulation_state.get("goals", []).size() > 1 else 0]
	var js := "(() => { let n = document.getElementById('shiftworks-godot-status'); if (!n) { n = document.createElement('div'); n.id = 'shiftworks-godot-status'; n.setAttribute('role', 'status'); n.setAttribute('aria-live', 'polite'); n.style.position = 'fixed'; n.style.width = '1px'; n.style.height = '1px'; n.style.overflow = 'hidden'; n.style.clipPath = 'inset(50%)'; document.body.appendChild(n); } n.textContent = " + JSON.stringify(status) + "; })();"
	JavaScriptBridge.eval(js)

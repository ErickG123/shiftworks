extends Node3D

const ItemCatalogScript = preload("res://domain/item_catalog.gd")

@export var component_view_scene: PackedScene
@export var level_width := 8
@export var level_height := 8

var component_views: Dictionary = {}
var item_views: Dictionary = {}
var component_root: Node3D
var item_root: Node3D
var tile_root: Node3D
var selection: MeshInstance3D
var ghost: Node3D
var grid_instance: MultiMeshInstance3D
var platform_material: StandardMaterial3D
var _components: Array = []

func _ready() -> void:
	tile_root = Node3D.new()
	tile_root.name = "Tiles"
	add_child(tile_root)
	component_root = Node3D.new()
	component_root.name = "Components"
	add_child(component_root)
	item_root = Node3D.new()
	item_root.name = "Items"
	add_child(item_root)
	_build_floor()
	_build_selection()

func setup(level: Dictionary, components: Array) -> void:
	level_width = int(level.width)
	level_height = int(level.height)
	_build_floor()
	rebuild_components(components)

func rebuild_components(components: Array) -> void:
	_components = components.duplicate(true)
	for child: Node in component_root.get_children(): child.queue_free()
	component_views.clear()
	if ghost:
		ghost.queue_free()
		ghost = null
	for component: Dictionary in _components:
		var view := _make_component_view(component, false)
		component_root.add_child(view)
		view.position = _cell_world(component.position)
		component_views[str(component.id)] = view

func update_factory(components: Array, state: Dictionary = {}) -> void:
	if _components != components:
		rebuild_components(components)
	var running := str(state.get("mode", "EDITING")) == "RUNNING"
	if grid_instance and grid_instance.material_override is StandardMaterial3D:
		(grid_instance.material_override as StandardMaterial3D).albedo_color = Color("#293a47") if running else Color("#527285")
	update_machine_states(state)
	update_items(state)

func update_machine_states(state: Dictionary) -> void:
	if state.is_empty(): return
	for runtime: Dictionary in state.get("processors", []):
		var view: Node = component_views.get(str(runtime.componentId))
		if view and view.has_method("set_machine_state"):
			view.set_machine_state(runtime)
	var goals: Array = state.get("goals", [])
	for component: Dictionary in _components:
		if str(component.type) != "OUTPUT":
			continue
		var delivered := 0
		var target := 0
		for progress: Dictionary in goals:
			if str(progress.goal.outputId) == str(component.id):
				delivered += int(progress.delivered)
				target += int(progress.goal.quantity)
		var output_view: Node = component_views.get(str(component.id))
		if output_view and output_view.has_method("set_output_progress"):
			output_view.set_output_progress(delivered, target)

func update_items(state: Dictionary) -> void:
	var active: Dictionary = {}
	for slot: Dictionary in state.get("slots", []):
		if slot.item is Dictionary:
			var item: Dictionary = slot.item
			var view: MeshInstance3D = item_views.get(str(item.id))
			if not view:
				view = _make_item_view(item)
				item_root.add_child(view)
				item_views[str(item.id)] = view
			var component_position := Vector3.ZERO
			for component: Dictionary in _components:
				if str(component.id) == str(slot.componentId):
					component_position = _cell_world(component.position) + Vector3(0, 0.57, 0)
					break
			view.position = view.position.lerp(component_position, 0.8) if view.position != Vector3.ZERO else component_position
			var color := ItemCatalogScript.color(str(item.type))
			var material := view.material_override as StandardMaterial3D
			if material: material.albedo_color = color
			active[str(item.id)] = true
	for item_id: String in item_views.keys():
		if not active.has(item_id):
			(item_views[item_id] as Node).queue_free()
			item_views.erase(item_id)

func set_selection(cell: Vector2i) -> void:
	selection.visible = cell.x >= 0 and cell.y >= 0 and cell.x < level_width and cell.y < level_height
	if selection.visible:
		selection.position = Vector3(float(cell.x) + 0.5, 0.075, float(cell.y) + 0.5)

func set_ghost(component_type: String, direction: String, cell: Vector2i, valid: bool) -> void:
	if component_type == "":
		if ghost:
			ghost.queue_free()
			ghost = null
		return
	var rebuild_ghost := not ghost or str(ghost.get_meta("type", "")) != component_type or str(ghost.get_meta("direction", "")) != direction
	if rebuild_ghost:
		if ghost: ghost.queue_free()
		ghost = _make_component_view({"type": component_type, "direction": direction}, true)
		ghost.set_meta("type", component_type)
		ghost.set_meta("direction", direction)
		add_child(ghost)
	ghost.position = Vector3(float(cell.x) + 0.5, 0.08, float(cell.y) + 0.5)
	ghost.set_preview_valid(valid)

func cell_from_screen(camera: Camera3D, screen_position: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_position)
	var ray := camera.project_ray_normal(screen_position)
	var plane := Plane(Vector3.UP, 0.0)
	var intersection: Variant = plane.intersects_ray(origin, ray)
	if intersection == null:
		return Vector2i(-100, -100)
	var point: Vector3 = intersection
	return Vector2i(floori(point.x), floori(point.z))

func _build_floor() -> void:
	if not is_instance_valid(tile_root): return
	for child: Node in tile_root.get_children(): child.queue_free()
	var backdrop := MeshInstance3D.new()
	var backdrop_mesh := PlaneMesh.new()
	backdrop_mesh.size = Vector2(18, 18)
	backdrop.mesh = backdrop_mesh
	backdrop.position = Vector3(float(level_width) / 2.0, -0.62, float(level_height) / 2.0)
	var backdrop_material := StandardMaterial3D.new()
	backdrop_material.albedo_color = Color("#111b25")
	backdrop_material.roughness = 0.96
	backdrop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backdrop_material.disable_receive_shadows = true
	backdrop.material_override = backdrop_material
	tile_root.add_child(backdrop)
	var platform := MeshInstance3D.new()
	var platform_mesh := BoxMesh.new()
	platform_mesh.size = Vector3(float(level_width) + 0.34, 0.34, float(level_height) + 0.34)
	platform.mesh = platform_mesh
	platform.position = Vector3(float(level_width) / 2.0, -0.22, float(level_height) / 2.0)
	platform_material = StandardMaterial3D.new()
	platform_material.albedo_color = Color("#314555")
	platform_material.roughness = 0.62
	platform_material.metallic = 0.22
	platform.material_override = platform_material
	tile_root.add_child(platform)
	_add_platform_trim()
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(level_width + 0.8, level_height + 0.8)
	ground.mesh = ground_mesh
	ground.position = Vector3(float(level_width) / 2.0, -0.11, float(level_height) / 2.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#101b27")
	ground_material.roughness = 0.92
	ground.material_override = ground_material
	tile_root.add_child(ground)
	_build_instanced_tiles()
	_build_instanced_grid_lines()
	_add_corner_beacons()

func _add_platform_trim() -> void:
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color("#60cabb")
	trim_material.emission = Color("#22796f")
	trim_material.emission_energy_multiplier = 0.35
	trim_material.metallic = 0.35
	trim_material.roughness = 0.42
	for edge in range(4):
		var trim := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(float(level_width) + 0.16, 0.045, 0.055) if edge < 2 else Vector3(0.055, 0.045, float(level_height) + 0.16)
		trim.mesh = mesh
		trim.position = Vector3(float(level_width) / 2.0, -0.28, 0.08 if edge == 0 else float(level_height) - 0.08 if edge == 1 else 0.08 if edge == 2 else float(level_width) - 0.08)
		if edge >= 2:
			trim.position.x = -0.08 if edge == 2 else float(level_width) + 0.08
		trim.material_override = trim_material
		tile_root.add_child(trim)

func _add_corner_beacons() -> void:
	for corner: Vector2 in [Vector2(-0.2, -0.2), Vector2(float(level_width) + 0.2, -0.2), Vector2(-0.2, float(level_height) + 0.2), Vector2(float(level_width) + 0.2, float(level_height) + 0.2)]:
		var beacon := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.09
		mesh.bottom_radius = 0.12
		mesh.height = 0.28
		mesh.radial_segments = 8
		beacon.mesh = mesh
		beacon.position = Vector3(corner.x, 0.08, corner.y)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#45bcae")
		material.emission = Color("#1d766d")
		material.emission_energy_multiplier = 0.45
		beacon.material_override = material
		tile_root.add_child(beacon)

func _build_instanced_tiles() -> void:
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(0.98, 0.08, 0.98)
	for parity in range(2):
		var cells: Array[Vector3] = []
		for y in range(level_height):
			for x in range(level_width):
				if (x + y) % 2 == parity:
					cells.append(Vector3(float(x) + 0.5, -0.025, float(y) + 0.5))
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = tile_mesh
		multimesh.instance_count = cells.size()
		for index in range(cells.size()):
			multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, cells[index]))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#243747") if parity == 0 else Color("#203342")
		material.roughness = 0.88
		instance.material_override = material
		tile_root.add_child(instance)

func _build_instanced_grid_lines() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.96, 0.012, 0.012)
	var transforms: Array[Transform3D] = []
	for y in range(level_height):
		for x in range(level_width + 1):
			transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(float(x), 0.02, float(y) + 0.5)))
	for x in range(level_width):
		for y in range(level_height + 1):
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(float(x) + 0.5, 0.02, float(y))))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#456073")
	instance.material_override = material
	grid_instance = instance
	tile_root.add_child(instance)

func _build_selection() -> void:
	selection = MeshInstance3D.new()
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(0.88, 0.88)
	selection.mesh = plane_mesh
	selection.visible = false
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.85, 0.68, 0.22)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	selection.material_override = material
	add_child(selection)

func _make_component_view(component: Dictionary, preview: bool) -> Node3D:
	var view: Node3D = component_view_scene.instantiate() if component_view_scene else Node3D.new()
	if view.has_method("configure"):
		view.configure(component, preview)
	return view

func _make_item_view(item: Dictionary) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var type := str(item.type)
	var mesh: Mesh
	match type:
		"BLUE_BLANK":
			var blank := BoxMesh.new()
			blank.size = Vector3(0.3, 0.2, 0.3)
			mesh = blank
		"AMBER_BLANK":
			var ingot := CylinderMesh.new()
			ingot.top_radius = 0.12
			ingot.bottom_radius = 0.2
			ingot.height = 0.24
			ingot.radial_segments = 6
			mesh = ingot
		"CUT_PLATE":
			var plate := BoxMesh.new()
			plate.size = Vector3(0.42, 0.09, 0.31)
			mesh = plate
		"PRESSED_BLOCK":
			var block := BoxMesh.new()
			block.size = Vector3(0.28, 0.26, 0.28)
			mesh = block
		_:
			var fallback := BoxMesh.new()
			fallback.size = Vector3(0.32, 0.18, 0.32)
			mesh = fallback
	view.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = ItemCatalogScript.color(type)
	material.roughness = 0.48
	material.metallic = 0.28 if type in ["CUT_PLATE", "PRESSED_BLOCK"] else 0.05
	view.material_override = material
	return view

func _cell_world(position: Dictionary) -> Vector3:
	return Vector3(float(position.x) + 0.5, 0.08, float(position.y) + 0.5)

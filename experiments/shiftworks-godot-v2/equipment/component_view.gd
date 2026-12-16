extends Node3D

var component_type := ""
var direction := "E"
var processor_mode := "CUT"
var processor_phase := "IDLE"
var is_preview := false
var _moving_parts: Array[Node3D] = []
var _output_lights: Array[MeshInstance3D] = []
var _clock := 0.0

func configure(component: Dictionary, preview: bool = false) -> void:
	component_type = str(component.type)
	direction = str(component.get("direction", "E"))
	is_preview = preview
	for child: Node in get_children():
		child.queue_free()
	_moving_parts.clear()
	_output_lights.clear()
	match component_type:
		"SOURCE": _build_source()
		"OUTPUT": _build_output()
		"PROCESSOR": _build_processor()
		"CONVEYOR": _build_conveyor()
	_rotate_to_direction()
	set_preview(preview)

func set_machine_state(runtime: Dictionary) -> void:
	if component_type != "PROCESSOR":
		return
	processor_mode = str(runtime.get("mode", "CUT"))
	processor_phase = str(runtime.get("phase", "IDLE"))
	var signal_mesh: MeshInstance3D = get_node_or_null("Signal")
	if signal_mesh:
		var material := signal_mesh.get_surface_override_material(0) as StandardMaterial3D
		if material:
			var target := Color("#42b7ff") if processor_mode == "CUT" else Color("#ffae45")
			material.albedo_color = target
			material.emission = target
			material.emission_energy_multiplier = 0.35 if processor_phase == "IDLE" else 1.5
	var cutter: Node3D = get_node_or_null("CuttingHead")
	var press: Node3D = get_node_or_null("PressHead")
	if cutter:
		cutter.visible = processor_mode == "CUT"
	if press:
		press.visible = processor_mode == "PRESS"

func set_output_progress(delivered: int, target: int) -> void:
	for index in range(_output_lights.size()):
		var light := _output_lights[index]
		var material := light.material_override as StandardMaterial3D
		var active := index < mini(delivered, target)
		if material:
			material.albedo_color = Color("#67e2a8") if active else Color("#384b55")
			material.emission = Color("#35c889") if active else Color("#101820")
			material.emission_energy_multiplier = 0.9 if active else 0.0

func set_preview(preview: bool) -> void:
	is_preview = preview
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var material := mesh_node.get_surface_override_material(0) as StandardMaterial3D
		if material:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if preview else BaseMaterial3D.TRANSPARENCY_DISABLED
			if preview:
				material.albedo_color.a = 0.5

func set_preview_valid(valid: bool) -> void:
	if not is_preview:
		return
	var color := Color("#66edb0") if valid else Color("#f06468")
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var material := (node as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
		if material:
			material.albedo_color = color
			material.albedo_color.a = 0.5

func _process(delta: float) -> void:
	_clock += delta
	if component_type == "CONVEYOR":
		for part: Node3D in _moving_parts:
			part.rotate_x(delta * 2.8)
	if component_type == "PROCESSOR" and not _moving_parts.is_empty():
		var active := processor_phase in ["SHIFTING", "PROCESSING"]
		for index in range(_moving_parts.size()):
			var head := _moving_parts[index]
			var desired := 0.62 + (sin(_clock * 10.0 + float(index)) * 0.08 if active else sin(_clock * 1.8 + float(index)) * 0.025)
			head.position.y = lerpf(head.position.y, desired, minf(delta * 8.0, 1.0))

func _build_source() -> void:
	_add_box("SourceFoundation", Vector3(0.94, 0.16, 0.9), Vector3(0.5, 0.12, 0.5), Color("#344957"), true)
	_add_box("DischargePort", Vector3(0.36, 0.16, 0.34), Vector3(0.5, 0.25, 0.5), Color("#182935"), true)
	_add_cylinder("Hopper", 0.36, 0.2, 0.48, Vector3(0.5, 0.52, 0.5), Color("#3e667a"), true)
	_add_cylinder("HopperRim", 0.38, 0.38, 0.07, Vector3(0.5, 0.76, 0.5), Color("#9fb3be"), true)
	_add_cylinder("Beacon", 0.08, 0.11, 0.16, Vector3(0.5, 0.88, 0.5), Color("#5cd6dd"), true)
	_add_box("SourceLabel", Vector3(0.28, 0.07, 0.05), Vector3(0.5, 0.49, 0.24), Color("#67d5ca"), true)
	_add_arrow()

func _build_output() -> void:
	_add_box("DockBase", Vector3(0.94, 0.18, 0.9), Vector3(0.5, 0.12, 0.5), Color("#344957"), true)
	_add_box("DockBelt", Vector3(0.72, 0.09, 0.62), Vector3(0.5, 0.25, 0.5), Color("#586e78"), true)
	_add_box("DockReceiver", Vector3(0.34, 0.12, 0.48), Vector3(0.5, 0.34, 0.5), Color("#8fa98b"), true)
	for index in range(3):
		var light := _add_box("DockProgress%d" % index, Vector3(0.12, 0.07, 0.07), Vector3(0.32 + float(index) * 0.18, 0.42, 0.16), Color("#384b55"), true)
		_output_lights.append(light)
	for x in [0.12, 0.88]:
		_add_box("DockGuard", Vector3(0.08, 0.34, 0.08), Vector3(x, 0.34, 0.82), Color("#9aabaf"), true)
	_add_arrow()

func _build_conveyor() -> void:
	_add_box("BeltBase", Vector3(0.9, 0.15, 0.86), Vector3(0.5, 0.13, 0.5), Color("#405466"), true)
	for index in range(5):
		var roller := _add_cylinder("Roller%d" % index, 0.095, 0.095, 0.72, Vector3(0.5, 0.24, 0.16 + float(index) * 0.17), Color("#99aebc"), true)
		roller.rotation.z = deg_to_rad(90.0)
		_moving_parts.append(roller)
	_add_arrow()

func _build_processor() -> void:
	_add_box("Body", Vector3(0.94, 0.42, 0.86), Vector3(0.5, 0.31, 0.5), Color("#465566"), true)
	_add_box("Base", Vector3(0.76, 0.13, 0.68), Vector3(0.5, 0.13, 0.5), Color("#8796a2"), true)
	_add_box("SideGuardL", Vector3(0.08, 0.32, 0.72), Vector3(0.12, 0.44, 0.5), Color("#283944"), true)
	_add_box("SideGuardR", Vector3(0.08, 0.32, 0.72), Vector3(0.88, 0.44, 0.5), Color("#283944"), true)
	var press := _add_box("PressHead", Vector3(0.46, 0.2, 0.44), Vector3(0.5, 0.62, 0.5), Color("#d29b4f"), true)
	var head := _add_box("CuttingHead", Vector3(0.48, 0.12, 0.44), Vector3(0.5, 0.62, 0.5), Color("#c5d5dc"), true)
	press.visible = false
	_moving_parts.append(head)
	_moving_parts.append(press)
	_add_box("Signal", Vector3(0.56, 0.07, 0.09), Vector3(0.5, 0.39, 0.055), Color("#42b7ff"), true)
	_add_cylinder("Dial", 0.11, 0.11, 0.08, Vector3(0.79, 0.42, 0.5), Color("#ced9e2"), true)

func _add_arrow() -> void:
	_add_box("ArrowShaft", Vector3(0.34, 0.06, 0.09), Vector3(0.5, 0.34, 0.5), Color("#e8f0f6"), true)
	var tip := _add_cylinder("ArrowTip", 0.0, 0.16, 0.25, Vector3(0.69, 0.35, 0.5), Color("#e8f0f6"), true)
	tip.rotation.z = deg_to_rad(-90.0)

func _add_box(node_name: String, size: Vector3, at: Vector3, color: Color, rough: bool) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	mesh_node.position = at
	mesh_node.material_override = _material(color, rough)
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_node)
	return mesh_node

func _add_cylinder(node_name: String, top: float, bottom: float, height: float, at: Vector3, color: Color, rough: bool) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 12
	mesh_node.mesh = cylinder
	mesh_node.position = at
	mesh_node.material_override = _material(color, rough)
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_node)
	return mesh_node

func _material(color: Color, rough: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72 if rough else 0.35
	return material

func _rotate_to_direction() -> void:
	var yaw := 0.0
	match direction:
		"E": yaw = 0.0
		"S": yaw = -90.0
		"W": yaw = 180.0
		"N": yaw = 90.0
	rotation.y = deg_to_rad(yaw)

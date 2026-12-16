extends Node3D

@export var camera: Camera3D
var target := Vector3(4.0, 0.0, 4.0)
var yaw_step := 0
var camera_distance := 11.0
var camera_height := 11.5

func _ready() -> void:
	if not camera:
		camera = get_node_or_null("Camera3D") as Camera3D
	if camera:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		get_viewport().size_changed.connect(_update_framing)
		_update_framing()
	_update_pose()

func _update_framing() -> void:
	if not camera:
		return
	var viewport_height := float(get_viewport().get_visible_rect().size.y)
	var content_height := maxf(340.0, viewport_height - 245.0)
	camera.size = clampf(10.8 * 730.0 / content_height, 10.8, 24.0)

func handle_key(keycode: int) -> bool:
	var angle := deg_to_rad(float(yaw_step) * 90.0)
	var right := Vector3.RIGHT.rotated(Vector3.UP, angle)
	var forward := Vector3(0, 0, -1).rotated(Vector3.UP, angle)
	var move := Vector3.ZERO
	match keycode:
		KEY_W: move += forward
		KEY_S: move -= forward
		KEY_A: move -= right
		KEY_D: move += right
		KEY_Q: yaw_step = posmod(yaw_step - 1, 4)
		KEY_E: yaw_step = posmod(yaw_step + 1, 4)
		_: return false
	if move != Vector3.ZERO:
		target += move.normalized() * 0.8
	target.x = clampf(target.x, 1.0, 7.0)
	target.z = clampf(target.z, 1.0, 7.0)
	_update_pose()
	return true

func handle_wheel(up: bool) -> void:
	if not camera: return
	camera.size = clampf(camera.size + (-0.8 if up else 0.8), 7.0, 16.0)

func _update_pose() -> void:
	if not camera: return
	var angle := deg_to_rad(45.0 + float(yaw_step) * 90.0)
	var offset := Vector3(cos(angle) * camera_distance, camera_height, sin(angle) * camera_distance)
	camera.position = target + offset
	camera.look_at(target, Vector3.UP)

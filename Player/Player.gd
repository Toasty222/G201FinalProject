extends CharacterBody3D
class_name Player

# OpenAI Codex: Report changes in aim and intentional scans to the scene coordinator.
signal scan_available(available: bool)
signal scan_requested(rock: Rock)

@export var jump_strength: float = 5.0
@export var movement_speed: float = 6.0
@export var mouse_sensitivity: float = 0.004
@export var camera_fov: float = 75.0

var exploring: bool = true
var can_scan: bool = false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var ray_cast: RayCast3D = $Head/RayCast
@onready var headlamp: SpotLight3D = $Head/Camera/Headlamp


func _ready() -> void:
	set_exploring(true)
	camera.fov = camera_fov
	ray_cast.target_position = Vector3(0, 0, -3)
	ray_cast.enabled = true
	ray_cast.add_exception(self)


func set_exploring(enabled: bool) -> void:
	exploring = enabled
	set_process_unhandled_input(enabled)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Vector2.ZERO
	if exploring:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_strength
		input_dir = Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * movement_speed
	velocity.z = direction.z * movement_speed
	move_and_slide()
	var available: bool = exploring and ray_cast.get_collider() is Rock
	if available != can_scan:
		can_scan = available
		scan_available.emit(can_scan)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit_game"):
		get_tree().quit()
	elif event.is_action_pressed("flashlight"):
		headlamp.visible = not headlamp.visible
	elif event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-70), deg_to_rad(70))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		ray_cast.force_raycast_update()
		var rock := ray_cast.get_collider() as Rock
		if rock:
			scan_requested.emit(rock)
			get_viewport().set_input_as_handled()

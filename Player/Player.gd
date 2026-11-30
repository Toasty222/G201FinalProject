extends CharacterBody3D
class_name Player

#enum State {
	#GROUNDED = 0,
	#FALLING = 1,
	#JUMPING = 2
#}

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var ray_cast: RayCast3D = $Head/RayCast

@export var jump_strength = 5
@export var movement_speed = 6.0
@export var mouse_sensitivity = 0.004
@export var camera_fov = 75.0 # degrees

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ray_cast.target_position = Vector3(0, 0, -3)
	ray_cast.enabled = true
	ray_cast.add_exception(self)

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_strength

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
	else:
		velocity.x = move_toward(velocity.x, 0, movement_speed)
		velocity.z = move_toward(velocity.z, 0, movement_speed)

	move_and_slide()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-70), deg_to_rad(70))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		ray_cast.force_raycast_update()
		if not ray_cast.is_colliding():
			print("Ray cast: no hit")
			return

		var collider := ray_cast.get_collider()
		if collider is Node:
			print("Ray cast hit: ", collider.name, " | rock: ", collider.is_in_group("rocks"))
		else:
			print("Ray cast hit: ", collider)

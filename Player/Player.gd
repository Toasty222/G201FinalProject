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
@onready var headlamp: SpotLight3D = $Head/Camera/Headlamp
# OpenAI Codex: Rock menu references and scroll state.
@onready var rock_menu: PanelContainer = $RockMenuLayer/RockMenu
@onready var information: RichTextLabel = $RockMenuLayer/RockMenu/VBoxContainer/Information
@onready var proceed_prompt: Label = $RockMenuLayer/RockMenu/VBoxContainer/ProceedPrompt
@onready var scan_prompt: Label = $HudLayer/ScanPrompt

var info_scroll: VScrollBar

@export var jump_strength = 5
@export var movement_speed = 6.0
@export var mouse_sensitivity = 0.004
@export var camera_fov = 75.0 # degrees

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# OpenAI Codex: Configure the interaction ray and initialize the menu.
	ray_cast.target_position = Vector3(0, 0, -3)
	ray_cast.enabled = true
	ray_cast.add_exception(self)
	rock_menu.hide()
	proceed_prompt.hide()
	scan_prompt.hide()
	info_scroll = information.get_v_scroll_bar()
	info_scroll.value_changed.connect(_on_info_scroll_changed)
	info_scroll.changed.connect(_update_proceed_prompt)

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	# OpenAI Codex: Added the menu guard to the existing jump check.
	if not rock_menu.visible and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_strength

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	# OpenAI Codex: Added the menu guard to the existing movement input.
	var input_dir := Vector2.ZERO if rock_menu.visible else Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
	else:
		velocity.x = move_toward(velocity.x, 0, movement_speed)
		velocity.z = move_toward(velocity.z, 0, movement_speed)

	move_and_slide()

	# Show the scan_prompt when the player is looking at a rock.
	var hit := ray_cast.get_collider() as Node
	scan_prompt.visible = not rock_menu.visible and hit != null and hit.is_in_group("rocks")

func _input(event: InputEvent) -> void:
	# OpenAI Codex: Handle menu dismissal before normal player input.
	# Edit by Toasty: Changed ui_cancel in event.is_action_pressed to exit.
	# Edit by Toasty: Moved event.pressed annd proceed_prompt visible inside the elif.
	if rock_menu.visible:
		if event.is_action_pressed("exit"):
			_close_rock_menu()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and proceed_prompt.visible:
				_close_rock_menu()
		return
	# Allow the player to toggle their headlamp while not in the rock_menu
	elif not rock_menu.visible:
		# OpenAI Codex: Toggle the headlamp during normal play.
		if Input.is_action_pressed("flashlight"):
			headlamp.visible = not headlamp.visible
			return

	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-70), deg_to_rad(70))
	# OpenAI Codex: Check the ray on left-click and open the menu for rocks.
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		ray_cast.force_raycast_update()
		if not ray_cast.is_colliding():
			print("Ray cast: no hit")
			return

		var collider := ray_cast.get_collider()
		if collider is Node:
			print("Ray cast hit: ", collider.name, " | rock: ", collider.is_in_group("rocks"))
			if collider.is_in_group("rocks"):
				_open_rock_menu()
		else:
			print("Ray cast hit: ", collider)

# OpenAI Codex: Open the rock menu and reset its scroll position.
func _open_rock_menu() -> void:
	rock_menu.show()
	proceed_prompt.hide()
	info_scroll.value = 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	call_deferred("_update_proceed_prompt")

# OpenAI Codex: Close the rock menu and recapture the mouse.
func _close_rock_menu() -> void:
	rock_menu.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# OpenAI Codex: Refresh the prompt when the information scrolls.
func _on_info_scroll_changed(_value: float) -> void:
	_update_proceed_prompt()

# OpenAI Codex: Show the prompt once the end of the text is visible.
func _update_proceed_prompt() -> void:
	proceed_prompt.visible = rock_menu.visible and info_scroll.value >= info_scroll.max_value - info_scroll.page - 1.0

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
# OpenAI Codex: References for the headlamp, rock menu, and scan prompt.
@onready var headlamp: SpotLight3D = $Head/Camera/Headlamp
@onready var rock_menu: PanelContainer = $RockMenuLayer/RockMenu
@onready var information: RichTextLabel = $RockMenuLayer/RockMenu/VBoxContainer/Information
@onready var proceed_prompt: Label = $RockMenuLayer/RockMenu/VBoxContainer/ProceedPrompt
@onready var scan_prompt: Label = $HudLayer/ScanPrompt

var info_scroll: VScrollBar
# OpenAI Codex: Store the descriptions from rock_list.txt by rock ID.
var rock_text: Dictionary = {}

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
	# OpenAI Codex: Read the rock descriptions once when the player starts.
	_load_rock_text()

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	# OpenAI Codex: Ignore jump input while the rock menu is open.
	if not rock_menu.visible:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_strength

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	# OpenAI Codex: Ignore movement input while the rock menu is open.
	var input_dir := Vector2.ZERO
	if not rock_menu.visible:
		input_dir = Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
	else:
		velocity.x = move_toward(velocity.x, 0, movement_speed)
		velocity.z = move_toward(velocity.z, 0, movement_speed)

	move_and_slide()

	# OpenAI Codex: Show the scan prompt while looking at a rock.
	var hit := ray_cast.get_collider() as Node
	if not rock_menu.visible and hit != null and hit.is_in_group("rocks"):
		scan_prompt.show()
	else:
		scan_prompt.hide()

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
	if event.is_action_pressed("quit_game"):
		get_tree().quit()

	# OpenAI Codex: Toggle the headlamp once for each flashlight key press.
	if event.is_action_pressed("flashlight"):
		headlamp.visible = not headlamp.visible
		return

	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-70), deg_to_rad(70))
	# OpenAI Codex: Check the ray on left-click and open the menu for rocks.
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			ray_cast.force_raycast_update()
			if not ray_cast.is_colliding():
				print("Ray cast: no hit")
				return

			var collider := ray_cast.get_collider()
			if collider is Node:
				#print("Ray cast hit: ", collider.name, " | rock: ", collider.is_in_group("rocks"))
				if collider.is_in_group("rocks"):
					# OpenAI Codex: Show the description for the scanned rock ID.
					var rock := collider as Rock
					if rock != null:
						information.text = str(rock_text.get(rock.rock_id, "No information for this rock yet."))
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
	if rock_menu.visible and info_scroll.value >= info_scroll.max_value - info_scroll.page - 1.0:
		proceed_prompt.show()
	else:
		proceed_prompt.hide()

# OpenAI Codex: Load rock IDs and descriptions from rock_list.txt.
func _load_rock_text() -> void:
	var file := FileAccess.open("res://Rock/rock_list.txt", FileAccess.READ)
	if file == null:
		push_error("Could not read rock_list.txt")
		return

	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue

		var fields := line.split(";", true, 1)
		if fields.size() != 2:
			continue

		var rock_id := fields[0].strip_edges()
		var description := fields[1].strip_edges()
		if rock_id.is_empty() or description.is_empty():
			continue

		rock_text[rock_id] = description.replace("\\n", "\n")

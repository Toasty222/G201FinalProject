extends CharacterBody3D
class_name Player

# OpenAI Codex: Keep the three stages of the field sketch in one place.
enum State {
	EXPLORING = 0,
	SCANNING = 1,
	ANALYZING = 2
}

const SAMPLE_VIEW = preload("res://Player/SampleView.gd")
const QUIZ_BLANK_MARKER: String = "____"

@export var jump_strength: float = 5.0
@export var movement_speed: float = 6.0
@export var mouse_sensitivity: float = 0.004
@export var camera_fov: float = 75.0

var current_state: State = State.EXPLORING
var sample_view := SAMPLE_VIEW.new()
var selected_rock: Rock
var reviewing: bool = false
var info_scroll: VScrollBar
# OpenAI Codex: Store the descriptions from rock_list.txt by rock ID.
var rock_text: Dictionary = {}
# OpenAI Codex: Store authored questions and the current rock's quiz state.
var rock_questions: Dictionary = {}
var current_questions: Array = []
var current_question_index: int = 0
var answer_inputs: Array[LineEdit] = []

@onready var hud: CanvasLayer = $HudLayer
@onready var menu_layer: CanvasLayer = $RockMenuLayer
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var ray_cast: RayCast3D = $Head/RayCast
# OpenAI Codex: References for the headlamp, rock menu, and scan prompt.
@onready var headlamp: SpotLight3D = $Head/Camera/Headlamp
@onready var rock_menu: PanelContainer = $RockMenuLayer/RockMenu
@onready var information: RichTextLabel = $RockMenuLayer/RockMenu/VBoxContainer/Information
@onready var proceed_prompt: Label = $RockMenuLayer/RockMenu/VBoxContainer/ProceedPrompt
@onready var scan_prompt: Label = $HudLayer/ScanPrompt
# OpenAI Codex: References for the fill-in-the-blanks menu.
@onready var quiz_menu: PanelContainer = $RockMenuLayer/QuizMenu
@onready var topic_label: Label = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/TopicLabel
@onready var question_prompt: Label = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/PromptLabel
@onready var answer_fields: VBoxContainer = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/AnswerFields
@onready var feedback_label: Label = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/FeedbackLabel
@onready var check_button: Button = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/CheckButton
@onready var next_button: Button = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/NextButton
@onready var close_button: Button = $RockMenuLayer/QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/CloseButton


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.fov = camera_fov
	ray_cast.target_position = Vector3(0, 0, -3)
	ray_cast.enabled = true
	ray_cast.add_exception(self)
	_load_rock_text()
	_load_rock_questions()
	_prepare_hud()
	_prepare_menus()


# OpenAI Codex: Center the sight on the interaction ray and identify the field site.
func _prepare_hud() -> void:
	var sight := Label.new()
	sight.text = "+"
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sight.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_child(sight)
	sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var location := Label.new()
	location.position = Vector2(16, 12)
	location.text = "Mt. Inverse Abyss  /  Desolation\nWASD  Move     Mouse  Look     F  Headlamp"
	hud.add_child(location)
	scan_prompt.hide()
	for label: Label in [location, sight, scan_prompt]:
		label.add_theme_constant_override("outline_size", 5)


func _prepare_menus() -> void:
	rock_menu.hide()
	quiz_menu.hide()
	# OpenAI Codex: Reserve the same bottom strip for the scan and analysis prompts.
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("191e26")
	panel.content_margin_left = 18
	panel.content_margin_right = 18
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	rock_menu.add_theme_stylebox_override("panel", panel)
	quiz_menu.add_theme_stylebox_override("panel", panel)
	rock_menu.offset_top = -300
	quiz_menu.offset_top = rock_menu.offset_top
	menu_layer.add_child(sample_view)
	menu_layer.move_child(sample_view, 0)
	sample_view.hide()
	information.bbcode_enabled = true
	info_scroll = information.get_v_scroll_bar()
	info_scroll.value_changed.connect(_on_info_scroll_changed)
	info_scroll.changed.connect(_update_proceed_prompt)
	check_button.pressed.connect(_check_answers)
	next_button.pressed.connect(_next_question)
	close_button.pressed.connect(_return_to_field)
	var review := Button.new()
	review.text = "Review scan"
	review.pressed.connect(_review_scan)
	close_button.get_parent().add_child(review)
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Vector2.ZERO
	if current_state == State.EXPLORING:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_strength
		input_dir = Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * movement_speed
	velocity.z = direction.z * movement_speed
	move_and_slide()
	scan_prompt.visible = current_state == State.EXPLORING and ray_cast.get_collider() is Rock


# OpenAI Codex: Consume the action that changes stages before it reaches the new panel.
func _input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if current_state != State.EXPLORING:
		# Edit by Toasty: Use the project's exit action to close either panel.
		if event.is_action_pressed("exit"):
			_return_to_field()
		elif current_state == State.SCANNING:
			if not _at_end_of_scan() or not (click or event.is_action_pressed("proceed")):
				return
			_open_quiz()
		elif event.is_action_pressed("proceed"):
			if next_button.disabled:
				_check_answers()
			else:
				_next_question()
		else:
			return
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("quit_game"):
		get_tree().quit()
	elif event.is_action_pressed("flashlight"):
		headlamp.visible = not headlamp.visible
	elif event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-70), deg_to_rad(70))
	elif click:
		ray_cast.force_raycast_update()
		var rock := ray_cast.get_collider() as Rock
		if rock:
			_scan(rock)
			get_viewport().set_input_as_handled()


func _scan(rock: Rock) -> void:
	selected_rock = rock
	current_questions = rock_questions.get(rock.rock_id, [])
	current_question_index = 0
	reviewing = false
	hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var description: String = rock_text.get(rock.rock_id, "No information for this rock yet.")
	information.text = "[b]%s   /   Lab specimen[/b]\n%s" % [rock.rock_id.capitalize(), description.replace("\n", "\n\n")]
	_open_rock_menu()


func _review_scan() -> void:
	reviewing = true
	_open_rock_menu()


func _open_rock_menu() -> void:
	current_state = State.SCANNING
	quiz_menu.hide()
	rock_menu.show()
	sample_view.display(selected_rock, rock_menu, false)
	info_scroll.value = 0
	call_deferred("_update_proceed_prompt")


func _open_quiz() -> void:
	current_state = State.ANALYZING
	rock_menu.hide()
	quiz_menu.show()
	sample_view.display(selected_rock, quiz_menu, true)
	if not reviewing:
		_show_question()
	elif not answer_inputs.is_empty():
		answer_inputs[0].grab_focus()


func _return_to_field() -> void:
	rock_menu.hide()
	quiz_menu.hide()
	sample_view.hide()
	hud.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	current_state = State.EXPLORING


# OpenAI Codex: Build the prompt and answer boxes for the current question.
func _show_question() -> void:
	for child in answer_fields.get_children():
		answer_fields.remove_child(child)
		child.queue_free()
	answer_inputs.clear()
	feedback_label.text = ""
	next_button.disabled = true
	question_prompt.show()

	if current_questions.is_empty():
		topic_label.text = "Rock questions"
		question_prompt.text = "No questions have been added for this rock yet."
		check_button.hide()
		next_button.hide()
		return

	var question: Dictionary = current_questions[current_question_index]
	var blanks: Array = question.get("blanks", [])
	var prompt := str(question.get("prompt", ""))
	topic_label.text = "%s   /   %s   (%d of %d)" % [
		selected_rock.rock_id.capitalize(), question.get("topic", "Question"),
		current_question_index + 1, current_questions.size()
	]
	question_prompt.text = prompt
	check_button.show()
	next_button.show()
	if current_question_index == current_questions.size() - 1:
		next_button.text = "Finish"
	else:
		next_button.text = "Next question"

	if prompt.contains(QUIZ_BLANK_MARKER):
		question_prompt.hide()
		_add_inline_blanks(prompt, blanks)
	else:
		# OpenAI Codex: Keep labeled fields for older prompts without markers.
		for index in range(blanks.size()):
			var blank: Dictionary = blanks[index]
			var row := HBoxContainer.new()
			var label := Label.new()
			label.text = str(blank.get("label", "Blank %d" % (index + 1)))
			row.add_child(label)
			answer_fields.add_child(row)
			_add_answer_input(row, blank).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if not answer_inputs.is_empty():
		answer_inputs[0].grab_focus()


# OpenAI Codex: Wrap prompt words and clickable blanks together as the panel resizes.
func _add_inline_blanks(prompt: String, blanks: Array) -> void:
	var blank_index: int = 0
	for line in prompt.split("\n"):
		var flow := HFlowContainer.new()
		answer_fields.add_child(flow)
		var parts := line.replace("\t", " ").split(QUIZ_BLANK_MARKER)
		for part_index in range(parts.size()):
			for word in parts[part_index].split(" ", false):
				var word_label := Label.new()
				word_label.text = word
				flow.add_child(word_label)
			if part_index < parts.size() - 1:
				var input := _add_answer_input(flow, blanks[blank_index])
				input.custom_minimum_size.x = 144
				input.placeholder_text = QUIZ_BLANK_MARKER
				blank_index += 1


# OpenAI Codex: Store the typed inputs in the same order as their answer keys.
func _add_answer_input(parent: Container, blank: Dictionary) -> LineEdit:
	var input := LineEdit.new()
	input.accessibility_name = str(blank.get("label", "Blank %d" % (answer_inputs.size() + 1)))
	input.text_changed.connect(_on_answer_changed)
	parent.add_child(input)
	answer_inputs.append(input)
	return input


# OpenAI Codex: Require another check if an answer changes after validation.
func _on_answer_changed(_new_text: String) -> void:
	feedback_label.text = ""
	next_button.disabled = true


# OpenAI Codex: Compare each response with every accepted answer for that blank.
func _check_answers() -> void:
	if current_questions.is_empty():
		return
	var question: Dictionary = current_questions[current_question_index]
	var blanks: Array = question.get("blanks", [])
	var correct_count: int = 0

	for index in range(answer_inputs.size()):
		var blank: Dictionary = blanks[index]
		var case_sensitive: bool = blank.get("case_sensitive", false)
		var entered_answer := _normalize_answer(answer_inputs[index].text, case_sensitive)
		if entered_answer.is_empty():
			continue

		var accepted_answers: Array = blank.get("answers", [])
		for accepted_answer in accepted_answers:
			if entered_answer == _normalize_answer(str(accepted_answer), case_sensitive):
				correct_count += 1
				break

	if correct_count == answer_inputs.size():
		feedback_label.text = "All answers are correct. Click %s to continue." % next_button.text
		next_button.disabled = false
	else:
		feedback_label.text = "%d of %d answers are correct. Try again or review the scan." % [correct_count, answer_inputs.size()]
		next_button.disabled = true


# OpenAI Codex: Ignore extra spaces; optionally preserve formula capitalization.
func _normalize_answer(answer: String, case_sensitive: bool = false) -> String:
	var normalized := answer.replace("\t", " ").replace("\n", " ").strip_edges()
	if not case_sensitive:
		normalized = normalized.to_lower()
	var words := normalized.split(" ", false)
	return " ".join(words)


# OpenAI Codex: Continue through this rock's questions after correct answers.
func _next_question() -> void:
	if next_button.disabled:
		return
	current_question_index += 1
	if current_question_index >= current_questions.size():
		_return_to_field()
		return
	_show_question()


# OpenAI Codex: Refresh the prompt when the information scrolls.
func _on_info_scroll_changed(_value: float) -> void:
	_update_proceed_prompt()


# OpenAI Codex: Keep the footer height fixed so showing the prompt cannot move the last line.
func _at_end_of_scan() -> bool:
	return info_scroll.value >= info_scroll.max_value - info_scroll.page - 1.0


func _update_proceed_prompt() -> void:
	if not rock_menu.visible:
		return
	if not _at_end_of_scan():
		proceed_prompt.text = "Scroll down to continue"
	elif reviewing:
		proceed_prompt.text = "Click or Enter to resume analysis"
	else:
		proceed_prompt.text = "Click or Enter to split sample and analyze"
	proceed_prompt.text += "     /     Esc to explore"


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


# OpenAI Codex: Read question sets by rock ID and skip incomplete answer keys.
func _load_rock_questions() -> void:
	var file := FileAccess.open("res://Rock/rock_questions.json", FileAccess.READ)
	if file == null:
		push_error("Could not read rock_questions.json")
		return

	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	if error != OK:
		push_error("Invalid rock_questions.json at line %d: %s" % [parser.get_error_line(), parser.get_error_message()])
		return
	if not parser.data is Dictionary:
		push_error("rock_questions.json must contain an object keyed by rock ID")
		return

	for rock_id in parser.data.keys():
		var question_list: Variant = parser.data[rock_id]
		if not question_list is Array:
			push_warning("Questions for %s must be an array" % rock_id)
			continue

		var valid_questions: Array = []
		for question in question_list:
			if not question is Dictionary:
				push_warning("Skipping an invalid question for %s" % rock_id)
				continue
			var prompt: String = str(question.get("prompt", "")).strip_edges()
			var blanks: Variant = question.get("blanks", null)
			# OpenAI Codex: Leave empty template prompts out of the quiz until authored.
			if prompt.is_empty():
				continue
			if not blanks is Array or blanks.is_empty():
				push_warning("Skipping an incomplete question for %s" % rock_id)
				continue
			var marker_count := prompt.count(QUIZ_BLANK_MARKER)
			if marker_count > 0 and marker_count != blanks.size():
				push_warning("Skipping a question for %s: each ____ marker needs one blanks entry" % rock_id)
				continue

			var valid_blanks: bool = true
			for blank in blanks:
				if not blank is Dictionary:
					valid_blanks = false
					break
				var accepted_answers: Variant = blank.get("answers", null)
				if not accepted_answers is Array or accepted_answers.is_empty():
					valid_blanks = false
					break
				var has_answer: bool = false
				for accepted_answer in accepted_answers:
					if not str(accepted_answer).strip_edges().is_empty():
						has_answer = true
						break
				if not has_answer:
					valid_blanks = false
					break
			if not valid_blanks:
				push_warning("Skipping a question without valid answers for %s" % rock_id)
				continue

			valid_questions.append(question)

		rock_questions[str(rock_id)] = valid_questions

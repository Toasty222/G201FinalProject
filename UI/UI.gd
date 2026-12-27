extends CanvasLayer
class_name FieldUI

# OpenAI Codex: Let Main resume exploration when either inspection panel closes.
signal inspection_closed

enum State {
	EXPLORING = 0,
	SCANNING = 1,
	ANALYZING = 2
}

const SAMPLE_VIEW = preload("res://UI/SampleView.gd")
const ROCK_DATABASE = preload("res://RockData/RockDatabase.gd")
const QUIZ_BLANK_MARKER: String = ROCK_DATABASE.QUIZ_BLANK_MARKER

var current_state: State = State.EXPLORING
var sample_view := SAMPLE_VIEW.new()
var selected_rock: Rock
var reviewing: bool = false
var info_scroll: VScrollBar
var current_questions: Array = []
var current_question_index: int = 0
var answer_inputs: Array[LineEdit] = []

@onready var hud: Control = $Hud
@onready var sight: Label = $Hud/Sight
@onready var location: Label = $Hud/Location
@onready var rock_menu: PanelContainer = $RockMenu
@onready var information: RichTextLabel = $RockMenu/VBoxContainer/Information
@onready var proceed_prompt: Label = $RockMenu/VBoxContainer/ProceedPrompt
@onready var scan_prompt: Label = $Hud/ScanPrompt
# OpenAI Codex: References for the fill-in-the-blanks menu.
@onready var quiz_menu: PanelContainer = $QuizMenu
@onready var topic_label: Label = $QuizMenu/ScrollContainer/VBoxContainer/TopicLabel
@onready var question_prompt: Label = $QuizMenu/ScrollContainer/VBoxContainer/PromptLabel
@onready var answer_fields: VBoxContainer = $QuizMenu/ScrollContainer/VBoxContainer/AnswerFields
@onready var feedback_label: Label = $QuizMenu/ScrollContainer/VBoxContainer/FeedbackLabel
@onready var check_button: Button = $QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/CheckButton
@onready var next_button: Button = $QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/NextButton
@onready var close_button: Button = $QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/CloseButton
@onready var review_button: Button = $QuizMenu/ScrollContainer/VBoxContainer/ButtonRow/ReviewButton


func _ready() -> void:
	_prepare_hud()
	_prepare_menus()


func show_scan_prompt(available: bool) -> void:
	scan_prompt.visible = available


# OpenAI Codex: Leave field clicks available to the player's unhandled input.
func _prepare_hud() -> void:
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sight.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	location.position = Vector2(16, 12)
	scan_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	scan_prompt.offset_top = -123
	scan_prompt.offset_bottom = -100
	scan_prompt.hide()
	for label: Label in [location, sight, scan_prompt]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	rock_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	quiz_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	proceed_prompt.add_theme_color_override("font_color", Color.YELLOW)
	proceed_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rock_menu.offset_top = -300
	quiz_menu.offset_top = rock_menu.offset_top
	add_child(sample_view)
	move_child(sample_view, 0)
	sample_view.hide()
	information.bbcode_enabled = true
	info_scroll = information.get_v_scroll_bar()
	info_scroll.value_changed.connect(_on_info_scroll_changed)
	info_scroll.changed.connect(_update_proceed_prompt)
	check_button.pressed.connect(_check_answers)
	next_button.pressed.connect(_next_question)
	close_button.pressed.connect(_return_to_field)
	review_button.pressed.connect(_review_scan)
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# OpenAI Codex: Handle menu shortcuts before text fields or gameplay receive them.
func _input(event: InputEvent) -> void:
	if current_state == State.EXPLORING:
		return
	if event.is_action_pressed("exit"):
		_return_to_field()
	elif current_state == State.SCANNING:
		var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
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


func show_scan(rock: Rock, description: String, questions: Array) -> void:
	selected_rock = rock
	current_questions = questions
	current_question_index = 0
	reviewing = false
	hud.hide()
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
	current_state = State.EXPLORING
	inspection_closed.emit()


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

extends RefCounted
class_name RockDatabase

# OpenAI Codex: Join the specimen table and authored questions by rock ID.
const QUIZ_BLANK_MARKER: String = "____"
const SPECIMENS: String = "res://RockData/rock_list.csv"
const QUESTIONS: String = "res://RockData/rock_questions.json"

var descriptions: Dictionary[String, String] = {}
var colors: Dictionary[String, Color] = {}
var questions: Dictionary[String, Array] = {}


func _init() -> void:
	_load_specimens()
	_load_rock_questions()
	for rock_id: String in descriptions:
		if not questions.has(rock_id) or questions[rock_id].is_empty():
			push_warning("No valid questions for %s" % rock_id)


func _load_specimens() -> void:
	var file := FileAccess.open(SPECIMENS, FileAccess.READ)
	if file == null:
		push_error("Could not read " + SPECIMENS)
		return
	if file.get_csv_line() != PackedStringArray(["rock_id", "color", "description"]):
		push_error("Expected rock_id,color,description in " + SPECIMENS)
		return

	while file.get_position() < file.get_length():
		var fields := file.get_csv_line()
		if fields.size() == 1 and fields[0].strip_edges().is_empty():
			continue
		if fields.size() != 3:
			push_warning("Skipping a malformed record in " + SPECIMENS)
			continue
		var rock_id := fields[0].strip_edges()
		var description := fields[2].strip_edges()
		if rock_id.is_empty() or description.is_empty() or descriptions.has(rock_id):
			push_warning("Skipping empty or duplicate specimen record for " + rock_id)
			continue
		descriptions[rock_id] = description
		colors[rock_id] = Color.from_string(fields[1].strip_edges(), Color.GRAY)


# OpenAI Codex: Read question sets by rock ID and skip incomplete answer keys.
func _load_rock_questions() -> void:
	var file := FileAccess.open(QUESTIONS, FileAccess.READ)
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
		if not descriptions.has(rock_id):
			push_warning("No specimen for question set %s" % rock_id)
			continue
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

		questions[str(rock_id)] = valid_questions

extends Node
class_name Main

# OpenAI Codex: Reuse the rock scene for every rock in rock_list.txt.
const ROCK_SCENE: PackedScene = preload("res://Rock/Rock.tscn")

# OpenAI Codex: Spawn each rock ID once in a four-column grid.
func _ready() -> void:
	var file := FileAccess.open("res://Rock/rock_list.txt", FileAccess.READ)
	if file == null:
		push_error("Could not read rock_list.txt")
		return

	var rock_ids: Array[String] = []
	while file.get_position() < file.get_length():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue

		var rock_id := line.split(";", true, 1)[0].strip_edges()
		if rock_id.is_empty() or rock_ids.has(rock_id):
			continue
		rock_ids.append(rock_id)

	for index in range(rock_ids.size()):
		var rock := ROCK_SCENE.instantiate() as Rock
		rock.rock_id = rock_ids[index]
		rock.name = rock.rock_id

		var column := index % 4
		var row := int(index / 4)
		rock.position = Vector3(-3.0 + column * 2.0, 0.7, -3.0 + row * 2.0)

		# OpenAI Codex: Give this instance its own color material.
		var mesh := rock.get_node("MeshInstance3D") as MeshInstance3D
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.from_hsv(float(index) / float(rock_ids.size()), 0.75, 0.9)
		mesh.set_surface_override_material(0, material)

		add_child(rock)

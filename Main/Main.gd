extends Node
class_name Main

# OpenAI Codex: A drained basalt channel with a roof opening and ledges at an old flow level.
const ROCK_DATABASE = preload("res://RockData/RockDatabase.gd")
const FIELD_UI = preload("res://UI/UI.gd")
const ROCK_SCENE: PackedScene = preload("res://Rock/Rock.tscn")
const BASALT: Color = Color("414451")
const FLOOR: Color = Color("696673")
const ROOF: Color = Color("565769")
const LEDGE: Color = Color("65544e")
const SPACING: float = 3.0

var database := ROCK_DATABASE.new()

@onready var ui: FIELD_UI = $UI
@onready var tube: StaticBody3D = $StaticBody
@onready var floor_mesh: MeshInstance3D = $StaticBody/MeshInstance
@onready var floor_collision: CollisionShape3D = $StaticBody/CollisionShape
@onready var player: Player = $Player


func _ready() -> void:
	# OpenAI Codex: Coordinate the player, geology data and interface here.
	player.scan_available.connect(ui.show_scan_prompt)
	player.scan_requested.connect(_inspect_rock)
	ui.inspection_closed.connect(_resume_exploration)
	var samples: Array[String] = database.descriptions.keys()
	var length: float = 6.0 + ceilf(samples.size() / 2.0) * SPACING
	_build_tube(length)
	player.position.y = 1.0
	for index: int in range(samples.size()):
		_place_sample(samples[index], index)


func _inspect_rock(rock: Rock) -> void:
	player.set_exploring(false)
	ui.show_scan(rock, database.descriptions[rock.rock_id], database.questions.get(rock.rock_id, []))


func _resume_exploration() -> void:
	player.set_exploring(true)


func _build_tube(length: float) -> void:
	var center: float = 4.0 - length / 2.0
	floor_mesh.transform = Transform3D.IDENTITY
	_set_slab(floor_mesh, floor_collision, Vector3(0, -0.1, center), Vector3(7, 0.2, length), FLOOR)
	for side: float in [-1.0, 1.0]:
		_add_slab(Vector3(3.5 * side, 1.4, center), Vector3(0.4, 3, length), BASALT)
		_add_slab(Vector3(3.1 * side, 0.7, center), Vector3(0.6, 0.24, length), LEDGE)
		_add_slab(Vector3(2.5 * side, 3.5, center), Vector3(2.8, 0.4, length), ROOF, -40.0 * side)
		_add_slab(Vector3(0, 2.25, center + side * length / 2.0), Vector3(7, 4.5, 0.4), BASALT)

	# OpenAI Codex: Leave a skylight above the middle of the channel.
	var span: float = (length - 3.0) / 2.0
	for side: float in [-1.0, 1.0]:
		var roof_z: float = center + side * (span + 3.0) / 2.0
		_add_slab(Vector3(0, 4.36, roof_z), Vector3(3.1, 0.4, span), BASALT)

	var environment: Environment = $WorldEnvironment.environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("a5d4ee")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("bdcbe0")
	environment.ambient_light_energy = 0.42
	var sun: DirectionalLight3D = $DirectionalLight
	sun.rotation_degrees.x = -78.0
	sun.shadow_enabled = true
	sun.light_energy = 1.4


func _add_slab(at: Vector3, size: Vector3, color: Color, angle: float = 0.0) -> void:
	var mesh := MeshInstance3D.new()
	var collision := CollisionShape3D.new()
	tube.add_child(mesh)
	tube.add_child(collision)
	mesh.rotation_degrees.z = angle
	_set_slab(mesh, collision, at, size, color)


func _set_slab(mesh: MeshInstance3D, collision: CollisionShape3D, at: Vector3, size: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material = material
	mesh.mesh = box
	mesh.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.transform = mesh.transform


# OpenAI Codex: Start facing a scan target and leave an open path between the paired samples.
func _place_sample(rock_id: String, index: int) -> void:
	var rock := ROCK_SCENE.instantiate() as Rock
	rock.rock_id = rock_id
	rock.sample_color = database.colors[rock_id]
	rock.name = rock_id
	if index == 0:
		rock.position = Vector3(1, 0.5, -1.25)
		player.head.rotation_degrees.x = -21.8
	else:
		var side: float = -1.0 if index % 2 == 1 else 1.0
		var row: int = ceili(index / 2.0)
		rock.position = Vector3(1.65 * side, 0.5, -1.25 - row * SPACING)
	add_child(rock)

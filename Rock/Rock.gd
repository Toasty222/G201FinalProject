extends RigidBody3D
class_name Rock

# OpenAI Codex: Main supplies the identity and color before the specimen enters the scene.
@export var rock_id: String = "basalt"
var sample_color: Color = Color.GRAY

@onready var mesh: MeshInstance3D = $MeshInstance3D


func _ready() -> void:
	freeze = true
	var material := StandardMaterial3D.new()
	material.albedo_color = sample_color
	mesh.set_surface_override_material(0, material)

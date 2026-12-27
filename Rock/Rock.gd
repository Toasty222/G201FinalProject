extends RigidBody3D
class_name Rock

# OpenAI Codex: Approximate the lab tray colors while keeping the prototype's box hitboxes.
const COLORS: Dictionary = {
	"basalt": Color("535460"),
	"vesicled_basalt": Color("767580"),
	"granite": Color("dc9f88"),
	"andesite": Color("8b8d91"),
	"volcanic_breccia": Color("bf8773"),
	"tuff": Color("efd9cc"),
	"diorite": Color("b6b1a2"),
	"scoria": Color("a44330"),
	"granodiorite": Color("999eaa"),
	"rhyolite": Color("e1b5a0"),
	"obsidian": Color("242134"),
	"porphyritic_andesite": Color("807c77"),
	"pumice": Color("f7edd7"),
}

@export var rock_id: String = "basalt"

@onready var mesh: MeshInstance3D = $MeshInstance3D


func _ready() -> void:
	freeze = true
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS.get(rock_id, Color.GRAY)
	mesh.set_surface_override_material(0, material)

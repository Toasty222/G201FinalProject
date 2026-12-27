extends SubViewportContainer
class_name SampleView

# OpenAI Codex: Show the scanned block above the notes, then separate its halves for analysis.
# Keep the sample in its own viewport so inspecting it never moves the player or the collider.
var view := SubViewport.new()
var left := MeshInstance3D.new()
var right := MeshInstance3D.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.own_world_3d = true
	add_child(view)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.2
	camera.position = Vector3(0, 1.2, 3)
	view.add_child(camera)
	camera.look_at(Vector3.ZERO)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -25, 0)
	light.light_energy = 1.5
	view.add_child(light)
	view.add_child(left)
	view.add_child(right)


func display(rock: Rock, panel: PanelContainer, split: bool) -> void:
	offset_bottom = -panel.size.y
	left.mesh = rock.mesh.mesh
	left.material_override = rock.mesh.get_surface_override_material(0)
	right.mesh = left.mesh
	right.material_override = left.material_override
	right.visible = split
	left.scale.x = 0.5 if split else 1.0
	right.scale.x = 0.5
	left.position.x = -0.58 if split else 0.0
	right.position.x = 0.58
	left.rotation_degrees.y = -28
	right.rotation_degrees.y = 28
	show()

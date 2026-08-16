@tool
extends StaticBody3D

@export_range(0, 15, 1) var model_type: int:
	set(value):
		model_type = value
		_update_model()

func _update_model():
	var mesh = get_node_or_null("FramedMeshInstance")
	if mesh:
		mesh.current_frame = model_type

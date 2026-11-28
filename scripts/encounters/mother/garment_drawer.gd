class_name GarmentDrawer
extends Control

func _draw() -> void:
	var p: Node = get_parent()
	if p and p.has_method("draw_garment"):
		p.draw_garment(self)

class_name DirArrow
extends Control
# Hedefi gösteren dönen ok.

var angle := 0.0   # radyan, + sol


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 38.0, Color(0, 0, 0, 0.45))
	var rot := -angle
	var pts := PackedVector2Array([Vector2(0, -28), Vector2(20, 20), Vector2(0, 10), Vector2(-20, 20)])
	for i in pts.size():
		pts[i] = c + pts[i].rotated(rot)
	draw_colored_polygon(pts, Color(1.0, 0.85, 0.2))

class_name TouchControls
extends Control
# Çoklu dokunma destekli ekran butonları + klavye (test için).

var touches: Dictionary = {}   # dokunma indeksi -> buton adı


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _rects() -> Dictionary:
	var w := size.x
	var h := size.y
	return {
		"left": Rect2(30, h - 190, 160, 160),
		"right": Rect2(210, h - 190, 160, 160),
		"brake": Rect2(w - 390, h - 170, 170, 140),
		"gas": Rect2(w - 200, h - 200, 170, 170),
	}


func _hit(p: Vector2) -> String:
	var r := _rects()
	for k in r:
		if (r[k] as Rect2).has_point(p):
			return k
	return ""


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var b := _hit(event.position)
			if b != "":
				touches[event.index] = b
		else:
			touches.erase(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var b2 := _hit(event.position)
		if b2 == "":
			touches.erase(event.index)
		else:
			touches[event.index] = b2
		queue_redraw()


func _is_down(btn: String) -> bool:
	return touches.values().has(btn)


func get_throttle() -> float:
	var t := 0.0
	if _is_down("gas") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		t += 1.0
	if _is_down("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		t -= 1.0
	return t


func get_steer() -> float:
	var s := 0.0
	if _is_down("right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		s += 1.0
	if _is_down("left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		s -= 1.0
	return s


func _draw() -> void:
	var r := _rects()
	for k in r:
		var rect: Rect2 = r[k]
		var down := _is_down(k)
		var col := Color(1, 1, 1, 0.45 if down else 0.2)
		draw_rect(rect, col, true, -1.0)
		draw_rect(rect, Color(1, 1, 1, 0.6), false, 3.0)
		var c := rect.get_center()
		var tri := PackedVector2Array()
		match k:
			"left":
				tri = PackedVector2Array([c + Vector2(-30, 0), c + Vector2(25, -35), c + Vector2(25, 35)])
			"right":
				tri = PackedVector2Array([c + Vector2(30, 0), c + Vector2(-25, -35), c + Vector2(-25, 35)])
			"gas":
				tri = PackedVector2Array([c + Vector2(0, -40), c + Vector2(40, 30), c + Vector2(-40, 30)])
			"brake":
				tri = PackedVector2Array([c + Vector2(0, 35), c + Vector2(40, -25), c + Vector2(-40, -25)])
		draw_colored_polygon(tri, Color(1, 1, 1, 0.85))
	var f := ThemeDB.fallback_font
	draw_string(f, (r["gas"] as Rect2).position + Vector2(0, -8), "GAZ", HORIZONTAL_ALIGNMENT_CENTER, 170, 24, Color.WHITE)
	draw_string(f, (r["brake"] as Rect2).position + Vector2(0, -8), "FREN", HORIZONTAL_ALIGNMENT_CENTER, 170, 24, Color.WHITE)

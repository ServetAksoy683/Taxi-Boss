class_name TaxiCar
extends CharacterBody3D
# Basit arcade araba. Ön yön -Z.

var speed := 0.0
var max_speed := 22.0
var accel := 9.0
var turn_rate := 1.9
var throttle := 0.0   # -1 (fren/geri) .. 1 (gaz)
var steer := 0.0      # -1 sol .. 1 sağ

var _body_mat: StandardMaterial3D


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.2, 4.2)
	cs.shape = bs
	cs.position = Vector3(0, 0.6, 0)
	add_child(cs)
	_build_visual()


func _mat(c: Color, emissive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if emissive:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.5
	return m


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	return mi


func _build_visual() -> void:
	_body_mat = _mat(Color(1.0, 0.78, 0.1))
	_add_box(Vector3(1.9, 0.7, 4.1), Vector3(0, 0.7, 0), _body_mat)
	_add_box(Vector3(1.6, 0.6, 2.0), Vector3(0, 1.3, 0.3), _mat(Color(0.55, 0.75, 0.9)))
	_add_box(Vector3(0.7, 0.25, 0.35), Vector3(0, 1.75, 0.3), _mat(Color(1, 1, 0.8), true))
	_add_box(Vector3(0.4, 0.2, 0.1), Vector3(-0.65, 0.8, -2.06), _mat(Color(1, 1, 0.9), true))
	_add_box(Vector3(0.4, 0.2, 0.1), Vector3(0.65, 0.8, -2.06), _mat(Color(1, 1, 0.9), true))
	_add_box(Vector3(0.4, 0.2, 0.1), Vector3(-0.65, 0.8, 2.06), _mat(Color(1, 0.1, 0.1), true))
	_add_box(Vector3(0.4, 0.2, 0.1), Vector3(0.65, 0.8, 2.06), _mat(Color(1, 0.1, 0.1), true))
	var wheel_mat := _mat(Color(0.08, 0.08, 0.08))
	for x in [-0.95, 0.95]:
		for z in [-1.3, 1.3]:
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.38
			cm.bottom_radius = 0.38
			cm.height = 0.3
			w.mesh = cm
			w.material_override = wheel_mat
			w.rotation_degrees = Vector3(0, 0, 90)
			w.position = Vector3(x, 0.38, z)
			add_child(w)


func set_color(c: Color) -> void:
	if _body_mat:
		_body_mat.albedo_color = c


func speed_kmh() -> float:
	return absf(speed) * 3.6


func _physics_process(delta: float) -> void:
	if throttle > 0.01:
		speed += accel * delta * throttle
	elif throttle < -0.01:
		if speed > 0.5:
			speed -= accel * 1.8 * delta
		else:
			speed -= accel * 0.5 * delta
	else:
		speed = move_toward(speed, 0.0, 4.0 * delta)
	speed = clampf(speed, -max_speed * 0.3, max_speed)

	var dir_sign := 0.0
	if speed > 0.1:
		dir_sign = 1.0
	elif speed < -0.1:
		dir_sign = -1.0
	var grip := clampf(absf(speed) / 6.0, 0.0, 1.0) * dir_sign
	var high_speed_damp := 1.0 - 0.45 * clampf(absf(speed) / max_speed, 0.0, 1.0)
	rotate_y(-steer * turn_rate * high_speed_damp * grip * delta)

	var fwd := -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 30.0 * delta
	move_and_slide()

	for k in get_slide_collision_count():
		var c := get_slide_collision(k)
		if absf(c.get_normal().y) < 0.5:
			speed *= 0.5
			break

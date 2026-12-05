extends Node3D
# Ana sahne: şehir, araba, kamera, çağrı/yolcu görev döngüsü.

enum S { IDLE, CALL, TO_PICKUP, ON_TRIP }

var city: City
var car: TaxiCar
var cam: Camera3D
var hud: Hud

var state: int = S.IDLE
var idle_timer := 3.0
var call_timer := 0.0
var pickup_pos := Vector3.ZERO
var dest_pos := Vector3.ZERO
var pickup_name := ""
var dest_name := ""
var trip_time := 0.0
var trip_limit := 0.0
var trip_dist := 0.0
var marker: Node3D


func _ready() -> void:
	randomize()
	_setup_environment()

	city = City.new()
	add_child(city)
	city.build()

	car = TaxiCar.new()
	add_child(car)
	car.position = Vector3(0, 0.1, 0)
	car.rotation.y = PI * 0.5   # +X yönüne baksın (yol boyunca)

	cam = Camera3D.new()
	cam.far = 700.0
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	_snap_camera()

	hud = Hud.new()
	add_child(hud)
	hud.call_accepted.connect(_on_accept)
	hud.call_declined.connect(_on_decline)

	Game.changed.connect(_apply_car_stats)
	Game.leveled_up.connect(func(l: int): hud.toast("SEVİYE ATLADIN! Seviye %d" % l))
	_apply_car_stats()

	if Game.offline_gain > 0:
		hud.toast("Şoförler sen yokken ₺%d kazandı!" % Game.offline_gain)
		Game.offline_gain = 0


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.5, 0.85)
	sky_mat.sky_horizon_color = Color(0.7, 0.82, 0.92)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	add_child(sun)


func _apply_car_stats() -> void:
	car.max_speed = Game.car_speed()
	car.accel = Game.car_accel()
	car.set_color(Game.car_color())


func _snap_camera() -> void:
	cam.global_position = _cam_target()
	cam.look_at(car.global_position + Vector3.UP * 1.5, Vector3.UP)


func _cam_target() -> Vector3:
	return car.global_position + car.global_transform.basis.z * 9.0 + Vector3.UP * 4.5


func _physics_process(_delta: float) -> void:
	car.throttle = hud.controls.get_throttle()
	car.steer = hud.controls.get_steer()


func _process(delta: float) -> void:
	cam.global_position = cam.global_position.lerp(_cam_target(), clampf(6.0 * delta, 0.0, 1.0))
	cam.look_at(car.global_position + Vector3.UP * 1.5, Vector3.UP)
	hud.set_speed(car.speed_kmh())

	match state:
		S.IDLE:
			hud.set_mission("Çağrı bekleniyor...")
			hud.set_target(false)
			idle_timer -= delta
			if idle_timer <= 0.0:
				_make_call()
		S.CALL:
			hud.set_mission("Yeni çağrı geldi!")
			hud.set_target(false)
			call_timer -= delta
			if call_timer <= 0.0:
				_on_decline()
		S.TO_PICKUP:
			var d := _flat_dist(car.global_position, pickup_pos)
			hud.set_mission("Yolcuyu al: %s" % pickup_name)
			_point_arrow(pickup_pos, d)
			if d < 7.0:
				if absf(car.speed) < 10.0:
					_start_trip()
				else:
					hud.set_mission("Yavaşla! Yolcu biniyor...")
		S.ON_TRIP:
			trip_time += delta
			var d2 := _flat_dist(car.global_position, dest_pos)
			var left := maxf(0.0, trip_limit - trip_time)
			hud.set_mission("Hedef: %s   Süre: %d sn" % [dest_name, int(left)])
			_point_arrow(dest_pos, d2)
			if d2 < 7.0:
				if absf(car.speed) < 10.0:
					_finish_trip()
				else:
					hud.set_mission("Yavaşla! Yolcu iniyor...")


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _point_arrow(target: Vector3, dist: float) -> void:
	var to := target - car.global_position
	to.y = 0.0
	var f := -car.global_transform.basis.z
	f.y = 0.0
	var a := f.signed_angle_to(to, Vector3.UP)
	hud.set_target(true, a, dist)


func _make_call() -> void:
	var p := city.random_road_point()
	for i in 20:
		p = city.random_road_point()
		var d := _flat_dist(car.global_position, p)
		if d > 40.0 and d < 260.0:
			break
	pickup_pos = p
	var q := city.random_road_point()
	for i in 20:
		q = city.random_road_point()
		var d2 := _flat_dist(pickup_pos, q)
		if d2 > 100.0 and d2 < 400.0:
			break
	dest_pos = q
	pickup_name = city.random_place_name()
	dest_name = city.random_place_name()
	while dest_name == pickup_name:
		dest_name = city.random_place_name()
	trip_dist = _flat_dist(pickup_pos, dest_pos)
	var est := _fare_for(trip_dist, true)
	hud.show_call("Çağrı: %s → %s\nMesafe: %d m   Tahmini: ₺%d" % [pickup_name, dest_name, int(trip_dist), est])
	call_timer = 25.0
	state = S.CALL


func _fare_for(dist: float, bonus: bool) -> int:
	var f := (8.0 + dist * 0.6) * Game.fare_mult() * (1.0 + 0.05 * (Game.level - 1))
	if bonus:
		f *= 1.5
	return int(f)


func _on_accept() -> void:
	if state != S.CALL:
		return
	hud.hide_call()
	_spawn_marker(pickup_pos, Color(0.2, 1.0, 0.3))
	state = S.TO_PICKUP


func _on_decline() -> void:
	hud.hide_call()
	state = S.IDLE
	idle_timer = 2.5


func _start_trip() -> void:
	_spawn_marker(dest_pos, Color(1.0, 0.45, 0.1))
	trip_time = 0.0
	trip_limit = trip_dist / 9.0 + 20.0
	state = S.ON_TRIP
	hud.toast("Yolcu bindi! Hedefe git.")


func _finish_trip() -> void:
	var fast := trip_time <= trip_limit
	var fare := _fare_for(trip_dist, fast)
	Game.add_money(fare)
	Game.add_xp(10 + int(trip_dist / 20.0))
	_clear_marker()
	hud.toast("Yolcu bırakıldı!  +₺%d%s" % [fare, "  (hızlı bonus!)" if fast else ""])
	state = S.IDLE
	idle_timer = 3.0
	Game.save_game()


func _spawn_marker(pos: Vector3, col: Color) -> void:
	_clear_marker()
	marker = Node3D.new()
	marker.position = Vector3(pos.x, 0.0, pos.z)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.0
	cm.bottom_radius = 3.0
	cm.height = 40.0
	mi.mesh = cm
	mi.position = Vector3(0, 20.0, 0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	marker.add_child(mi)
	add_child(marker)


func _clear_marker() -> void:
	if marker and is_instance_valid(marker):
		marker.queue_free()
	marker = null

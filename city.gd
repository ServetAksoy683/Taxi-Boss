class_name City
extends Node3D
# Özgün, kod ile üretilen şehir: ızgara yollar, bloklar, parklar, kule.

const BLOCK := 40.0
const ROAD := 14.0
const PITCH := BLOCK + ROAD
const HALF := 4

const PLACES := [
	"Karpuz Kafe", "Liman Meydanı", "Güneş Hastanesi", "Çınar Parkı",
	"Merkez İstasyon", "Kule Plaza", "Mavi Sahil", "Eski Çarşı",
	"Bilim Müzesi", "Lale Otel", "Yıldız AVM", "Ay Stadyumu",
]

const BUILDING_COLORS := [
	Color(0.62, 0.64, 0.68), Color(0.72, 0.62, 0.52), Color(0.50, 0.58, 0.66),
	Color(0.78, 0.74, 0.66), Color(0.45, 0.48, 0.52), Color(0.66, 0.52, 0.50),
]


func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _visual_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	return mi


func _solid_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)


func build() -> void:
	_ground()
	_roads()
	_blocks()


func _ground() -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(0, -1.0, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1200, 2, 1200)
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1200, 2, 1200)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.28, 0.48, 0.28))
	body.add_child(mi)
	add_child(body)


func _roads() -> void:
	var length := 2.0 * HALF * PITCH + ROAD
	var asphalt := _mat(Color(0.17, 0.17, 0.19))
	var line := _mat(Color(0.9, 0.9, 0.9))
	for i in range(-HALF, HALF + 1):
		_visual_box(Vector3(length, 0.06, ROAD), Vector3(0, 0.03, i * PITCH), asphalt)
		_visual_box(Vector3(ROAD, 0.06, length), Vector3(i * PITCH, 0.03, 0), asphalt)
	# Orta çizgiler (kesik kesik) - tek MultiMesh ile
	var n := int(length / 8.0)
	var dash := BoxMesh.new()
	dash.size = Vector3(3.0, 0.02, 0.3)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dash
	mm.instance_count = n * (2 * HALF + 1) * 2
	var idx := 0
	var rot90 := Basis(Vector3.UP, PI * 0.5)
	for i in range(-HALF, HALF + 1):
		for k in n:
			var t := -length * 0.5 + k * 8.0 + 2.0
			mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, Vector3(t, 0.07, i * PITCH)))
			idx += 1
			mm.set_instance_transform(idx, Transform3D(rot90, Vector3(i * PITCH, 0.07, t)))
			idx += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = line
	add_child(mmi)


func _blocks() -> void:
	var sidewalk := _mat(Color(0.6, 0.6, 0.6))
	var grass := _mat(Color(0.3, 0.6, 0.3))
	var bmats: Array = []
	for bc in BUILDING_COLORS:
		bmats.append(_mat(bc))
	for bx in range(-HALF, HALF):
		for bz in range(-HALF, HALF):
			var c := Vector3((bx + 0.5) * PITCH, 0, (bz + 0.5) * PITCH)
			if bx == 0 and bz == 0:
				_visual_box(Vector3(BLOCK, 0.12, BLOCK), c + Vector3(0, 0.06, 0), sidewalk)
				_tower(c)
				continue
			if randf() < 0.15:
				_visual_box(Vector3(BLOCK, 0.12, BLOCK), c + Vector3(0, 0.06, 0), grass)
				_park(c)
				continue
			_visual_box(Vector3(BLOCK, 0.12, BLOCK), c + Vector3(0, 0.06, 0), sidewalk)
			var dist := c.length() / (HALF * PITCH)
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					if randf() < 0.9:
						var w := randf_range(11.0, 16.0)
						var d := randf_range(11.0, 16.0)
						var h := randf_range(8.0, 22.0) + (1.0 - dist) * randf_range(0.0, 30.0)
						var pos := c + Vector3(sx * 10.0, h * 0.5, sz * 10.0)
						_solid_box(Vector3(w, h, d), pos, bmats[randi() % bmats.size()])


func _tower(c: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = c + Vector3(0, 45.0, 0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 8.0
	shape.height = 90.0
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.0
	cm.bottom_radius = 8.0
	cm.height = 90.0
	mi.mesh = cm
	var m := _mat(Color(0.3, 0.55, 0.8), 0.3)
	m.emission_enabled = true
	m.emission = Color(0.1, 0.25, 0.4)
	mi.material_override = m
	body.add_child(mi)
	add_child(body)


func _park(c: Vector3) -> void:
	var trunk_mat := _mat(Color(0.4, 0.25, 0.12))
	var leaf_mat := _mat(Color(0.15, 0.5, 0.2))
	for k in 6:
		var p := c + Vector3(randf_range(-16, 16), 0, randf_range(-16, 16))
		var body := StaticBody3D.new()
		body.position = p + Vector3(0, 1.5, 0)
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.5
		shape.height = 3.0
		cs.shape = shape
		body.add_child(cs)
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.4
		tm.bottom_radius = 0.5
		tm.height = 3.0
		trunk.mesh = tm
		trunk.material_override = trunk_mat
		body.add_child(trunk)
		var leaves := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 2.5
		sm.height = 5.0
		leaves.mesh = sm
		leaves.position = Vector3(0, 3.2, 0)
		leaves.material_override = leaf_mat
		body.add_child(leaves)
		add_child(body)


func random_road_point() -> Vector3:
	var i := randi_range(-HALF, HALF)
	var t := randf_range(-(HALF - 0.5), HALF - 0.5) * PITCH
	if randf() < 0.5:
		return Vector3(t, 0.0, i * PITCH)
	return Vector3(i * PITCH, 0.0, t)


func random_place_name() -> String:
	return PLACES[randi() % PLACES.size()]

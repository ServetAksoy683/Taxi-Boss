extends Node
# Oyun durumu: para, seviye, geliştirmeler, araçlar, şirket ve kayıt.

signal changed
signal leveled_up(new_level: int)

const SAVE_PATH := "user://save.json"
const MAX_UPGRADE := 10
const MAX_DRIVERS := 20
const OFFLINE_CAP_SEC := 8.0 * 3600.0

# Özgün araç listesi (isim, fiyat, açılma seviyesi, hız, ivme, renk)
const CARS := [
	{"name": "Mini Taksi", "price": 0, "level": 1, "speed": 22.0, "accel": 9.0, "color": Color(1.0, 0.78, 0.1)},
	{"name": "Şehir Sedan", "price": 1500, "level": 3, "speed": 27.0, "accel": 11.0, "color": Color(0.2, 0.6, 1.0)},
	{"name": "Spor Coupe", "price": 6000, "level": 5, "speed": 34.0, "accel": 14.0, "color": Color(0.9, 0.2, 0.3)},
	{"name": "Turbo GT", "price": 20000, "level": 8, "speed": 42.0, "accel": 17.0, "color": Color(0.5, 0.9, 0.4)},
]

var money: int = 0
var xp: int = 0
var level: int = 1
var engine_lv: int = 0
var tires_lv: int = 0
var fare_lv: int = 0
var drivers: int = 0
var owned_cars: Array = [0]
var current_car: int = 0
var offline_gain: int = 0

var _income_acc := 0.0


func _ready() -> void:
	load_game()
	var t := Timer.new()
	t.wait_time = 8.0
	t.autostart = true
	t.timeout.connect(save_game)
	add_child(t)


func _process(delta: float) -> void:
	if drivers > 0:
		_income_acc += income_per_sec() * delta
		if _income_acc >= 1.0:
			var whole := int(_income_acc)
			_income_acc -= whole
			money += whole


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


# ---------- hesaplamalar ----------
func xp_needed(lv: int = -1) -> int:
	if lv < 0:
		lv = level
	return int(50.0 * pow(1.5, lv - 1))


func income_per_sec() -> float:
	return drivers * 2.0 * (1.0 + 0.1 * (level - 1))


func fare_mult() -> float:
	return 1.0 + 0.1 * fare_lv


func car_speed() -> float:
	return CARS[current_car]["speed"] * (1.0 + 0.04 * engine_lv)


func car_accel() -> float:
	return CARS[current_car]["accel"] * (1.0 + 0.05 * tires_lv)


func car_color() -> Color:
	return CARS[current_car]["color"]


func upgrade_level(kind: String) -> int:
	match kind:
		"engine": return engine_lv
		"tires": return tires_lv
		"fare": return fare_lv
	return 0


func upgrade_cost(kind: String) -> int:
	return int(100.0 * pow(1.6, upgrade_level(kind)))


func driver_cost() -> int:
	return int(500.0 * pow(1.8, drivers))


# ---------- işlemler ----------
func add_money(n: int) -> void:
	money += n


func add_xp(n: int) -> void:
	xp += n
	var up := false
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		up = true
		leveled_up.emit(level)
	if up:
		changed.emit()


func buy_upgrade(kind: String) -> bool:
	if upgrade_level(kind) >= MAX_UPGRADE:
		return false
	var cost := upgrade_cost(kind)
	if money < cost:
		return false
	money -= cost
	match kind:
		"engine": engine_lv += 1
		"tires": tires_lv += 1
		"fare": fare_lv += 1
	changed.emit()
	save_game()
	return true


func buy_car(idx: int) -> bool:
	if idx in owned_cars:
		return false
	var c: Dictionary = CARS[idx]
	if level < int(c["level"]) or money < int(c["price"]):
		return false
	money -= int(c["price"])
	owned_cars.append(idx)
	current_car = idx
	changed.emit()
	save_game()
	return true


func select_car(idx: int) -> void:
	if idx in owned_cars:
		current_car = idx
		changed.emit()
		save_game()


func hire_driver() -> bool:
	if drivers >= MAX_DRIVERS:
		return false
	var cost := driver_cost()
	if money < cost:
		return false
	money -= cost
	drivers += 1
	changed.emit()
	save_game()
	return true


# ---------- kayıt ----------
func save_game() -> void:
	var d := {
		"money": money, "xp": xp, "level": level,
		"engine_lv": engine_lv, "tires_lv": tires_lv, "fare_lv": fare_lv,
		"drivers": drivers, "owned_cars": owned_cars, "current_car": current_car,
		"last_time": Time.get_unix_time_from_system(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	money = int(d.get("money", 0))
	xp = int(d.get("xp", 0))
	level = max(1, int(d.get("level", 1)))
	engine_lv = int(d.get("engine_lv", 0))
	tires_lv = int(d.get("tires_lv", 0))
	fare_lv = int(d.get("fare_lv", 0))
	drivers = int(d.get("drivers", 0))
	owned_cars = []
	for v in d.get("owned_cars", [0]):
		owned_cars.append(int(v))
	if owned_cars.is_empty():
		owned_cars = [0]
	current_car = clampi(int(d.get("current_car", 0)), 0, CARS.size() - 1)
	var last := float(d.get("last_time", 0.0))
	if last > 0.0 and drivers > 0:
		var elapsed := clampf(Time.get_unix_time_from_system() - last, 0.0, OFFLINE_CAP_SEC)
		offline_gain = int(elapsed * income_per_sec() * 0.5)
		money += offline_gain

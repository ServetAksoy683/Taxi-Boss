class_name Hud
extends CanvasLayer
# Tüm arayüz kodla kurulur: para/seviye, görev, çağrı paneli, garaj.

signal call_accepted
signal call_declined

var controls: TouchControls
var arrow: DirArrow
var money_label: Label
var level_label: Label
var xp_bar: ProgressBar
var mission_label: Label
var speed_label: Label
var dist_label: Label
var toast_label: Label
var call_panel: PanelContainer
var call_label: Label
var garage_panel: PanelContainer
var garage_list: VBoxContainer
var _toast_tween: Tween


func _ready() -> void:
	layer = 10
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

	controls = TouchControls.new()
	ui.add_child(controls)

	# Sol üst: para, seviye, xp
	var info := VBoxContainer.new()
	info.position = Vector2(20, 14)
	ui.add_child(info)
	money_label = _label("", 34)
	info.add_child(money_label)
	level_label = _label("", 24)
	info.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(260, 18)
	xp_bar.show_percentage = false
	info.add_child(xp_bar)

	# Orta üst: görev yazısı
	mission_label = _label("", 26)
	mission_label.position = Vector2(340, 14)
	mission_label.size = Vector2(600, 70)
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.add_child(mission_label)

	# Yön oku + mesafe
	arrow = DirArrow.new()
	arrow.position = Vector2(600, 92)
	arrow.size = Vector2(80, 80)
	arrow.visible = false
	ui.add_child(arrow)
	dist_label = _label("", 22)
	dist_label.position = Vector2(540, 176)
	dist_label.size = Vector2(200, 30)
	dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(dist_label)

	# Hız
	speed_label = _label("0 km/s", 30)
	speed_label.position = Vector2(540, 650)
	speed_label.size = Vector2(200, 40)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(speed_label)

	# Garaj butonu
	var garage_btn := Button.new()
	garage_btn.text = "GARAJ"
	garage_btn.position = Vector2(1090, 14)
	garage_btn.custom_minimum_size = Vector2(170, 64)
	garage_btn.add_theme_font_size_override("font_size", 28)
	garage_btn.pressed.connect(_open_garage)
	ui.add_child(garage_btn)

	# Çağrı paneli
	call_panel = PanelContainer.new()
	call_panel.position = Vector2(30, 190)
	call_panel.visible = false
	ui.add_child(call_panel)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	call_panel.add_child(cv)
	call_label = _label("", 24)
	call_label.custom_minimum_size = Vector2(420, 0)
	call_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(call_label)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 12)
	cv.add_child(ch)
	var acc := Button.new()
	acc.text = "KABUL"
	acc.custom_minimum_size = Vector2(190, 64)
	acc.add_theme_font_size_override("font_size", 28)
	acc.pressed.connect(func(): call_accepted.emit())
	ch.add_child(acc)
	var dec := Button.new()
	dec.text = "REDDET"
	dec.custom_minimum_size = Vector2(190, 64)
	dec.add_theme_font_size_override("font_size", 28)
	dec.pressed.connect(func(): call_declined.emit())
	ch.add_child(dec)

	# Bildirim
	toast_label = _label("", 30)
	toast_label.position = Vector2(240, 250)
	toast_label.size = Vector2(800, 80)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.modulate.a = 0.0
	ui.add_child(toast_label)

	# Garaj paneli
	garage_panel = PanelContainer.new()
	garage_panel.position = Vector2(140, 30)
	garage_panel.custom_minimum_size = Vector2(1000, 660)
	garage_panel.visible = false
	ui.add_child(garage_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 10)
	garage_panel.add_child(gv)
	gv.add_child(_label("GARAJ & ŞİRKET", 34))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 520)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gv.add_child(sc)
	garage_list = VBoxContainer.new()
	garage_list.add_theme_constant_override("separation", 8)
	garage_list.custom_minimum_size = Vector2(920, 0)
	sc.add_child(garage_list)
	var close := Button.new()
	close.text = "KAPAT"
	close.custom_minimum_size = Vector2(0, 64)
	close.add_theme_font_size_override("font_size", 28)
	close.pressed.connect(func(): garage_panel.visible = false)
	gv.add_child(close)

	Game.changed.connect(_refresh_garage)


func _label(t: String, fs: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _process(_delta: float) -> void:
	money_label.text = "₺ %d" % Game.money
	level_label.text = "Seviye %d   (XP %d/%d)" % [Game.level, Game.xp, Game.xp_needed()]
	xp_bar.max_value = Game.xp_needed()
	xp_bar.value = Game.xp


func set_speed(kmh: float) -> void:
	speed_label.text = "%d km/s" % int(kmh)


func set_mission(t: String) -> void:
	mission_label.text = t


func set_target(on: bool, angle: float = 0.0, dist: float = 0.0) -> void:
	arrow.visible = on
	dist_label.visible = on
	if on:
		arrow.angle = angle
		arrow.queue_redraw()
		dist_label.text = "%d m" % int(dist)


func show_call(text: String) -> void:
	call_label.text = text
	call_panel.visible = true


func hide_call() -> void:
	call_panel.visible = false


func toast(t: String) -> void:
	toast_label.text = t
	toast_label.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)


func _open_garage() -> void:
	_refresh_garage()
	garage_panel.visible = true


func _section(t: String) -> void:
	garage_list.add_child(_label(t, 30))


func _row(text: String, btn_text: String, enabled: bool, cb: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := _label(text, 24)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := Button.new()
	b.text = btn_text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(280, 56)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	h.add_child(b)
	garage_list.add_child(h)


func _refresh_garage() -> void:
	if garage_list == null:
		return
	for c in garage_list.get_children():
		c.queue_free()
	_section("GELİŞTİRMELER")
	var ups := [["engine", "Motor (hız)"], ["tires", "Lastik (ivme)"], ["fare", "Ücret çarpanı"]]
	for u in ups:
		var kind: String = u[0]
		var lv := Game.upgrade_level(kind)
		var maxed := lv >= Game.MAX_UPGRADE
		var cost := Game.upgrade_cost(kind)
		_row("%s   Sv %d/%d" % [u[1], lv, Game.MAX_UPGRADE],
			"MAKS" if maxed else "Yükselt ₺%d" % cost,
			(not maxed) and Game.money >= cost,
			func(): Game.buy_upgrade(kind))
	_section("ARAÇLAR")
	for i in Game.CARS.size():
		var car: Dictionary = Game.CARS[i]
		var idx := i
		if i in Game.owned_cars:
			var sel := Game.current_car == i
			_row(str(car["name"]), "Seçili" if sel else "Seç", not sel, func(): Game.select_car(idx))
		else:
			var locked := Game.level < int(car["level"])
			var txt := "Seviye %d gerekli" % int(car["level"]) if locked else "Satın al ₺%d" % int(car["price"])
			_row(str(car["name"]), txt, (not locked) and Game.money >= int(car["price"]),
				func(): Game.buy_car(idx))
	_section("ŞİRKET")
	var full := Game.drivers >= Game.MAX_DRIVERS
	var dcost := Game.driver_cost()
	_row("Şoförler: %d   (+₺%.1f/sn)" % [Game.drivers, Game.income_per_sec()],
		"MAKS" if full else "Şoför tut ₺%d" % dcost,
		(not full) and Game.money >= dcost,
		func(): Game.hire_driver())

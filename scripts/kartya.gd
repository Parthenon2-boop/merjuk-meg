class_name Kartya
extends Control
## A kérdéskártya: sötét keret, türkiz fejsáv a kérdéssel („HÁNY PIZZA HOSSZÚ ____?”),
## fehér lap nyolc sorszámozott sorral, bal oldalt türkiz csík és háromszögek, lent a dimenzió ikonja.

signal valasztva(k: int)

const TURKIZ := Color("2f9c84")
const TURKIZ_S := Color("1f7564")
const KERET := Color("1c2321")
const LAP := Color("fbfbf8")
const MENTA := Color("dcefe7")
const FEJ_M := 104.0           # a türkiz fejsáv magassága

var kartya := 0
var volt: Array = []          # már feltett kérdések (áthúzva)
var jelolt := -1              # a kiválasztott (kiemelve)
var kattinthato := false
var _folotte := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): _folotte = -1; queue_redraw())


## a fehér lap: a fejsáv alatt, körben keskeny sötét kerettel, alul hely az ikonnak
func _lap() -> Rect2:
	return Rect2(Vector2(14, FEJ_M + 6), Vector2(size.x - 28, size.y - FEJ_M - 54))


func _sor_m() -> float:
	return (_lap().size.y - 12) / 8.0


func _sor(k: int) -> Rect2:
	var l := _lap()
	return Rect2(Vector2(l.position.x, l.position.y + 6 + k * _sor_m()), Vector2(l.size.x, _sor_m()))


func _sor_alatt(p: Vector2) -> int:
	for k in 8:
		if _sor(k).has_point(p):
			return k
	return -1


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var k := _sor_alatt(e.position) if kattinthato else -1
		if k in volt:
			k = -1
		if k != _folotte:
			_folotte = k
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if k >= 0 else Control.CURSOR_ARROW
			queue_redraw()
	elif kattinthato and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var k := _sor_alatt(e.position)
		if k >= 0 and not k in volt:
			accept_event()
			valasztva.emit(k)


func _draw() -> void:
	Rajz.betuk()
	var r := Rect2(Vector2.ZERO, size)
	var sm := _sor_m()
	# árnyék és sötét keret
	var sb := StyleBoxFlat.new()
	sb.bg_color = KERET
	sb.set_corner_radius_all(20)
	sb.border_color = Color(TURKIZ, 0.55)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(4, 8)
	draw_style_box(sb, r)
	# türkiz fejsáv, két sorban: „HÁNY SZEMÉLYAUTÓ” / „NEHÉZ ____?”
	var fej := StyleBoxFlat.new()
	fej.bg_color = TURKIZ
	fej.corner_radius_top_left = 20
	fej.corner_radius_top_right = 20
	draw_style_box(fej, Rect2(0, 0, size.x, FEJ_M))
	draw_rect(Rect2(0, FEJ_M - 6, size.x, 6), TURKIZ_S)
	var ny := Nyelv.aktualis
	var c: Dictionary = Szabaly.adat()["kartyak"][kartya]
	var e: Dictionary = Szabaly.adat()["egysegek"][c["e"]]
	var sor1: String
	var sor2: String
	if ny == "hu":
		sor1 = ("Hány " + str(e["hu"])).to_upper()
		sor2 = (str(Szabaly.DIM_HU[c["d"]]) + " ____?").to_upper()
	else:
		sor1 = ("How many " + str(e["en"])).to_upper()
		sor2 = (str(Szabaly.DIM_EN[c["d"]]) + " is ____?").to_upper()
	var m := 28
	while m > 15 and maxf(Rajz.fekete_betu.get_string_size(sor1, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x,
			Rajz.fekete_betu.get_string_size(sor2, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x) > size.x - 36:
		m -= 1
	Rajz.korvonalas(self, Vector2(18, FEJ_M * 0.5 - 6), sor1, m, Color.WHITE, size.x - 36, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu, 0)
	Rajz.korvonalas(self, Vector2(18, FEJ_M * 0.5 - 6 + m * 1.15), sor2, m, Color(1, 1, 1, 0.92), size.x - 36, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu, 0)
	# a fehér lap lekerekítve
	var l := _lap()
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = LAP
	lsb.set_corner_radius_all(12)
	draw_style_box(lsb, l)
	# sorok
	for k in 8:
		var sr := _sor(k)
		var elhasznalt: bool = k in volt
		if k % 2 == 1:
			draw_rect(Rect2(sr.position.x + 6, sr.position.y + 1, sr.size.x - 12, sm - 2), Color(MENTA, 0.55))
		if k == jelolt:
			draw_rect(Rect2(sr.position.x + 6, sr.position.y + 1, sr.size.x - 12, sm - 2), Color(TURKIZ, 0.25))
		elif k == _folotte:
			draw_rect(Rect2(sr.position.x + 6, sr.position.y + 1, sr.size.x - 12, sm - 2), Color(TURKIZ, 0.14))
		# háromszög a sorszámmal
		var cy := sr.position.y + sm / 2
		var x0 := sr.position.x + 8
		var fel := minf(14.0, sm * 0.42)
		var tri := PackedVector2Array([Vector2(x0, cy - fel), Vector2(x0 + fel * 1.9, cy), Vector2(x0, cy + fel)])
		draw_colored_polygon(tri, TURKIZ if not elhasznalt else Color(TURKIZ, 0.35))
		Rajz.szoveg(self, Vector2(x0 + 1, cy + 5), str(k + 1), 13, Color.WHITE, fel * 1.1, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu)
		var nev := Szabaly.alany_nev(kartya, k, ny)
		var hely := sr.size.x - fel * 1.9 - 30
		var tm := 19
		while tm > 12 and Rajz.vastag_betu.get_string_size(nev, HORIZONTAL_ALIGNMENT_LEFT, -1, tm).x > hely:
			tm -= 1
		var szin := Color("1d2422") if not elhasznalt else Color(0.4, 0.42, 0.42, 0.6)
		var tx := x0 + fel * 1.9 + 10
		Rajz.szoveg(self, Vector2(tx, cy + tm * 0.36), nev, tm, szin, hely, HORIZONTAL_ALIGNMENT_LEFT, Rajz.vastag_betu)
		if elhasznalt:
			var w := minf(Rajz.vastag_betu.get_string_size(nev, HORIZONTAL_ALIGNMENT_LEFT, -1, tm).x, hely)
			draw_line(Vector2(tx - 2, cy), Vector2(tx + 4 + w, cy), Color(0.5, 0.2, 0.2, 0.8), 2.0)
	# lent: a dimenzió ikonja türkiz négyzetben, mellette a kártyaszám
	var ir := Rect2(Vector2(16, size.y - 42), Vector2(30, 30))
	var isb := StyleBoxFlat.new()
	isb.bg_color = TURKIZ
	isb.set_corner_radius_all(6)
	draw_style_box(isb, ir)
	_ikon(str(c["d"]), ir.get_center())
	Rajz.szoveg(self, Vector2(56, size.y - 21), "MÉRJÜK MEG!", 13, Color(1, 1, 1, 0.35), -1, HORIZONTAL_ALIGNMENT_LEFT, Rajz.fekete_betu)
	Rajz.szoveg(self, Vector2(size.x - 70, size.y - 21), "#%d" % (kartya + 1), 14, Color(1, 1, 1, 0.45), 54,
		HORIZONTAL_ALIGNMENT_RIGHT, Rajz.vastag_betu)


func _ikon(d: String, k: Vector2) -> void:
	var f := Color.WHITE
	match d:
		"s":  # súly
			draw_arc(k + Vector2(0, -8), 5, PI, TAU, 12, f, 2.5)
			draw_colored_polygon(PackedVector2Array([k + Vector2(-8, -5), k + Vector2(8, -5), k + Vector2(12, 11), k + Vector2(-12, 11)]), f)
		"m":  # magasság: függőleges nyíl
			draw_line(k + Vector2(0, -12), k + Vector2(0, 12), f, 3.0)
			draw_colored_polygon(PackedVector2Array([k + Vector2(-6, -7), k + Vector2(0, -14), k + Vector2(6, -7)]), f)
			draw_colored_polygon(PackedVector2Array([k + Vector2(-6, 7), k + Vector2(0, 14), k + Vector2(6, 7)]), f)
		_:    # hosszúság: vonalzó
			draw_rect(Rect2(k + Vector2(-13, -5), Vector2(26, 10)), f)
			for i in 5:
				draw_line(k + Vector2(-10 + i * 5, -5), k + Vector2(-10 + i * 5, -1 if i % 2 else 1), TURKIZ, 1.5)

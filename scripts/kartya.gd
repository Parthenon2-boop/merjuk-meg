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
const SOR_M := 33.0

var kartya := 0
var volt: Array = []          # már feltett kérdések (áthúzva)
var jelolt := -1              # a kiválasztott (kiemelve)
var kattinthato := false
var _folotte := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): _folotte = -1; queue_redraw())


func _lap() -> Rect2:
	return Rect2(Vector2(84, 92), Vector2(size.x - 110, size.y - 118))


func _sor(k: int) -> Rect2:
	var l := _lap()
	return Rect2(Vector2(l.position.x - 30, l.position.y + 8 + k * SOR_M), Vector2(l.size.x + 26, SOR_M))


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
	# árnyék és sötét keret
	var sb := StyleBoxFlat.new()
	sb.bg_color = KERET
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(4, 6)
	draw_style_box(sb, r)
	# türkiz fejsáv
	var fej := StyleBoxFlat.new()
	fej.bg_color = TURKIZ
	fej.corner_radius_top_left = 22
	fej.corner_radius_top_right = 22
	draw_style_box(fej, Rect2(0, 0, size.x, 84))
	var ny := Nyelv.aktualis
	var cim := Szabaly.kartya_fej(kartya, ny).trim_suffix("…").to_upper() + " ____?"
	var m := 30
	while m > 18 and Rajz.fekete_betu.get_string_size(cim, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x > size.x - 52:
		m -= 1
	Rajz.korvonalas(self, Vector2(26, 42 + m * 0.36), cim, m, Color.WHITE, size.x - 40, HORIZONTAL_ALIGNMENT_LEFT,
		Rajz.fekete_betu, 0)
	# a lap: menta szegély a bal oldalon, fehér belső
	var l := _lap()
	draw_rect(Rect2(l.position.x - 36, l.position.y - 8, l.size.x + 44, l.size.y + 8), MENTA)
	draw_rect(l, LAP)
	draw_line(Vector2(l.position.x - 10, l.position.y), Vector2(l.position.x - 10, l.end.y), TURKIZ, 3.0)
	# sorok
	for k in 8:
		var sr := _sor(k)
		var elhasznalt: bool = k in volt
		if k == jelolt:
			draw_rect(Rect2(l.position.x, sr.position.y + 2, l.size.x, SOR_M - 4), Color(TURKIZ, 0.22))
		elif k == _folotte:
			draw_rect(Rect2(l.position.x, sr.position.y + 2, l.size.x, SOR_M - 4), Color(TURKIZ, 0.12))
		# háromszög a sorszámmal
		var cy := sr.position.y + SOR_M / 2
		var x0 := sr.position.x
		var tri := PackedVector2Array([Vector2(x0, cy - 15), Vector2(x0 + 30, cy), Vector2(x0, cy + 15)])
		draw_colored_polygon(tri, TURKIZ if not elhasznalt else Color(TURKIZ, 0.35))
		Rajz.szoveg(self, Vector2(x0 + 2, cy + 6), str(k + 1), 15, Color.WHITE, 14, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu)
		var nev := Szabaly.alany_nev(kartya, k, ny)
		var tm := 21
		while tm > 14 and Rajz.vastag_betu.get_string_size(nev, HORIZONTAL_ALIGNMENT_LEFT, -1, tm).x > l.size.x - 30:
			tm -= 1
		var szin := Color("1d2422") if not elhasznalt else Color(0.4, 0.42, 0.42, 0.6)
		Rajz.szoveg(self, Vector2(x0 + 42, cy + tm * 0.36), nev, tm, szin, l.size.x - 20, HORIZONTAL_ALIGNMENT_LEFT, Rajz.vastag_betu)
		if elhasznalt:
			var w := Rajz.vastag_betu.get_string_size(nev, HORIZONTAL_ALIGNMENT_LEFT, -1, tm).x
			draw_line(Vector2(x0 + 40, cy), Vector2(x0 + 46 + w, cy), Color(0.5, 0.2, 0.2, 0.8), 2.0)
	# dimenzió ikonja a bal alsó sarokban, türkiz négyzetben
	var c: Dictionary = Szabaly.adat()["kartyak"][kartya]
	var ir := Rect2(Vector2(9, size.y - 72), Vector2(34, 34))
	draw_rect(ir, TURKIZ)
	_ikon(str(c["d"]), ir.get_center())
	# kártyaszám
	Rajz.szoveg(self, Vector2(size.x - 70, size.y - 8), str(kartya + 1), 14, Color(1, 1, 1, 0.45), 52,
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

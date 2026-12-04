class_name Tabla
extends Control
## Egy versenyző letörölhető táblája: lefordítva (?) vagy a tippel; rajta a jelölők.

signal valasztva(index: int)

const MERET := Vector2(158, 132)

var index := 0             # a tábla gazdája
var nev := ""
var tipp := -1.0           # < 0: le van fordítva
var kesz := false          # lefordítva, de már felírta
var jelolok: Array = []    # akik ide tették a jelölőjüket
var nyert := false
var kijelolheto := false
var tizedes := ","
var _folotte := false
var _t := 0.0
var _fordit := 1.0         # 0..1: a felfordítás animációja (vízszintes összenyomás)


func _init() -> void:
	custom_minimum_size = MERET
	size = MERET
	pivot_offset = MERET / 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _folotte = true; queue_redraw())
	mouse_exited.connect(func(): _folotte = false; queue_redraw())


func _process(delta: float) -> void:
	if kijelolheto or nyert:
		_t += delta
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if kijelolheto and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		valasztva.emit(index)


func frissit() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if kijelolheto else Control.CURSOR_ARROW
	queue_redraw()


## a tábla megfordul: összemegy, a másik oldala jön elő
func felfordit(ido: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(x): _fordit = x; queue_redraw(), 1.0, 0.0, ido / 2)
	await tw.finished
	tw = create_tween()
	tw.tween_method(func(x): _fordit = x; queue_redraw(), 0.0, 1.0, ido / 2)
	await tw.finished


func _draw() -> void:
	Rajz.betuk()
	var sz := Rajz.szin(index)
	var w := size.x * maxf(_fordit, 0.04)
	var r := Rect2(Vector2((size.x - w) / 2, 0), Vector2(w, size.y - 22))
	# fény a nyertes és a választható tábla körül
	if nyert:
		Rajz.neon(self, r.grow(4), Rajz.ZOLD.lerp(Color.WHITE, 0.2 + 0.2 * sin(_t * 6.0)), 3, 12)
	elif kijelolheto:
		Rajz.neon(self, r.grow(4), Rajz.NEON_K if not _folotte else Color.WHITE, 2 if not _folotte else 4, 12)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.border_color = Color("2a2840")
	sb.set_border_width_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	var latszik := tipp >= 0.0
	sb.bg_color = Rajz.TABLA if latszik else Color("2b2160")
	draw_style_box(sb, r)
	if _fordit > 0.3:
		if latszik:
			var s := Szabaly.szam(tipp, tizedes)
			var m := 44 if s.length() <= 4 else (34 if s.length() <= 6 else (26 if s.length() <= 9 else 20))
			Rajz.szoveg(self, Vector2(r.position.x, r.position.y + r.size.y / 2 + m * 0.36), s, m, Rajz.TINTA, r.size.x,
				HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu)
			# filc-csík a sarokban
			draw_rect(Rect2(r.end.x - 34, r.end.y - 14, 28, 6), Color(sz, 0.9))
		else:
			Rajz.szoveg(self, Vector2(r.position.x, r.position.y + r.size.y / 2 + 20), "✔" if kesz else "?", 52,
				Rajz.ZOLD if kesz else Color(1, 1, 1, 0.25), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu)
	# a gazda neve a tábla alatt
	Rajz.szoveg(self, Vector2(0, size.y - 4), nev, 15, sz.lightened(0.25), size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.vastag_betu)
	# jelölők a tábla tetején
	for k in jelolok.size():
		var x := 20.0 + k * 22.0
		Rajz.jelolo(self, Vector2(x, 6), 13, int(jelolok[k]))

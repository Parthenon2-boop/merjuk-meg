class_name Pult
extends Control
## Egy versenyző pultja a stúdióban: kabala, név, pontszám, állapot (felolvasó, kész, gondolkodik).

const MERET := Vector2(150, 112)

var index := 0
var nev := ""
var pont := 0
var felolvaso := false
var kesz := false
var soron := false
var en := false
var gep := false
var kint := false
var _t := 0.0


func _init() -> void:
	custom_minimum_size = MERET
	size = MERET
	pivot_offset = MERET / 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if soron or felolvaso:
		queue_redraw()


func _draw() -> void:
	Rajz.betuk()
	var sz := Rajz.szin(index)
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.18, 0.94)
	sb.set_corner_radius_all(12)
	sb.border_color = sz if (soron or en) else Color(sz, 0.45)
	sb.set_border_width_all(3 if en else 2)
	sb.shadow_color = Color(sz, 0.25 + (0.25 * sin(_t * 5.0) if soron else 0.0))
	sb.shadow_size = 10 if soron else 4
	draw_style_box(sb, r)
	# színes fejsáv
	draw_rect(Rect2(10, 0, size.x - 20, 4), sz)
	Rajz.jelolo(self, Vector2(34, 40), 25, index, kint)
	var nev_m := 17 if nev.length() <= 9 else 14
	Rajz.szoveg(self, Vector2(64, 30), nev, nev_m, Rajz.SZOVEG if not kint else Rajz.HALVANY, size.x - 70,
		HORIZONTAL_ALIGNMENT_LEFT, Rajz.vastag_betu)
	if gep:
		Rajz.szoveg(self, Vector2(64, 48), Nyelv.t("gep_rov"), 12, Rajz.HALVANY, size.x - 70)
	# pontszám: nagy, arany „kijelző”
	var kr := Rect2(64, 54, size.x - 72, 34)
	draw_rect(kr, Color(0, 0, 0, 0.55))
	draw_rect(kr, Color(Rajz.ARANY, 0.35), false, 1.0)
	Rajz.korvonalas(self, kr.position + Vector2(0, 28), str(pont), 28, Rajz.ARANY, kr.size.x,
		HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu, 4, Color(0.3, 0.15, 0, 0.9))
	# állapot
	var allapot := ""
	var aszin := Rajz.HALVANY
	if felolvaso:
		allapot = Nyelv.t("felolvaso")
		aszin = Rajz.NEON_R.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 4.0))
	elif kesz:
		allapot = "✔"
		aszin = Rajz.ZOLD
	elif soron:
		allapot = "…" + ".".repeat(int(_t * 2.0) % 3)
		aszin = Rajz.NEON_K
	if allapot != "":
		Rajz.szoveg(self, Vector2(6, 105), allapot, 13, aszin, size.x - 12, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu)

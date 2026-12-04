class_name Rajz
extends RefCounted
## Színek, betűk, képek – kvízműsor-stílus: sötét stúdió, neon kék és rózsaszín, arany számok.

const HATTER := Color("120d2e")
const PANEL := Color(0.09, 0.07, 0.22, 0.92)
const PANEL_KERET := Color("4a3fa8")
const NEON_K := Color("39d5ff")      # kék neon
const NEON_R := Color("ff3f9e")      # rózsaszín neon
const ARANY := Color("ffd34d")
const ZOLD := Color("5dff9a")
const PIROS := Color("ff6a5a")
const SZOVEG := Color("f2efff")
const HALVANY := Color("a9a3d6")
const TABLA := Color("fbfbf6")       # letörölhető tábla
const TINTA := Color("1c1a33")
# a versenyzők színei (pult, jelölő)
const SZINEK := [Color("ff3f9e"), Color("39d5ff"), Color("ffd34d"), Color("5dff9a"),
	Color("b47cff"), Color("ff8a3d"), Color("3dffe0"), Color("ff5a5a")]

static var szoveg_betu: Font
static var vastag_betu: Font
static var fekete_betu: Font
static var _kepek := {}


static func betuk() -> void:
	if szoveg_betu:
		return
	szoveg_betu = _valtozat(600)
	vastag_betu = _valtozat(800)
	fekete_betu = _valtozat(900)


## a latin-ext (ő, ű) külön fájlban van: annak is ugyanaz a vastagsága kell
static func _valtozat(suly: int) -> Font:
	var f := load("res://fonts/Nunito-latin.woff2") as FontFile
	if f == null:
		return ThemeDB.fallback_font
	var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = {tag: suly}
	var ext := load("res://fonts/Nunito-latin-ext.woff2") as FontFile
	if ext:
		var ve := FontVariation.new()
		ve.base_font = ext
		ve.variation_opentype = {tag: suly}
		v.fallbacks = [ve]
	return v


static func kep(nev: String) -> Texture2D:
	if _kepek.has(nev):
		return _kepek[nev]
	var t: Texture2D = null
	for kit in ["webp", "png", "jpg"]:
		var ut := "res://art/%s.%s" % [nev, kit]
		if ResourceLoader.exists(ut):
			t = load(ut)
			break
	_kepek[nev] = t
	return t


static func szin(i: int) -> Color:
	return SZINEK[i % SZINEK.size()]


static func szoveg(c: CanvasItem, hol: Vector2, s: String, meret: int, szin: Color, szel := -1.0,
		igazit := HORIZONTAL_ALIGNMENT_LEFT, betu: Font = null) -> void:
	var f := betu if betu else szoveg_betu
	c.draw_string(f, hol, s, igazit, szel, meret, szin)


static func korvonalas(c: CanvasItem, hol: Vector2, s: String, meret: int, szin: Color, szel := -1.0,
		igazit := HORIZONTAL_ALIGNMENT_LEFT, betu: Font = null, korv := 6, kszin := Color(0, 0, 0, 0.8)) -> void:
	var f := betu if betu else fekete_betu
	c.draw_string_outline(f, hol, s, igazit, szel, meret, korv, kszin)
	c.draw_string(f, hol, s, igazit, szel, meret, szin)


## a versenyző jelölője: a kabalaállat képe kör alakban, színes kerettel
static func jelolo(c: CanvasItem, kozep: Vector2, r: float, i: int, halvany := false) -> void:
	var sz := szin(i)
	c.draw_circle(kozep, r + 3, Color(0, 0, 0, 0.5))
	c.draw_circle(kozep, r, sz.darkened(0.55) if halvany else sz.darkened(0.25))
	var t := kep("jelolo/%d" % (i % 8))
	if t:
		var m := Color(1, 1, 1, 0.45) if halvany else Color.WHITE
		c.draw_texture_rect(t, Rect2(kozep - Vector2(r, r) * 0.92, Vector2(r, r) * 1.84), false, m)
	else:
		szoveg(c, kozep + Vector2(-r, r * 0.4), str(i + 1), int(r * 1.1), Color.WHITE, r * 2, HORIZONTAL_ALIGNMENT_CENTER, fekete_betu)
	c.draw_arc(kozep, r, 0, TAU, 40, sz.lightened(0.2), 3.0, true)


## neon keret: több réteg egyre halványabb vonallal
static func neon(c: CanvasItem, r: Rect2, szin: Color, vastag := 3.0, sarok := 14.0) -> void:
	for k in 4:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = Color(szin, 0.18 if k < 3 else 0.95)
		sb.set_border_width_all(int(vastag + (3 - k) * 3) if k < 3 else int(vastag))
		sb.set_corner_radius_all(int(sarok + (3 - k) * 2))
		c.draw_style_box(sb, r.grow((3 - k) * 2.0))

extends Control
## MÉRJÜK MEG! – menük, stúdió, kérdések, animációk, online szoba.

var VERZIO: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))  # a kiadáskor a címkéből (vX.Y.Z) íródik be
const GEP_NEVEK := ["Bori", "Zsolt", "Kata", "Levente", "Panni", "Gergő", "Dóri", "Máté"]
const CSET_DB := 8

var mod := ""                 # "helyi", "gazda", "vendeg"
var a: Dictionary = {}
var helyek: Array = []        # {tipus: ember/gep/tavoli/kiesett, nev, azon, kulcs}
var en := -1                  # online: az én helyem
var nezo := -1                # akinek a titkait mutatjuk (-1: senkiét)
var jatek_fut := false

var _kepernyo: Control
var _anim := false
var _latott := 0
var _gep_ido := 0.0
var _vege_mutatva := false
var _fedo: Control = null
var _gazda_csend := 0.0
var _latott_gazda := {}
var _el_t := 0.0
var _kuldott_lepes := -1
var _auto := false             # próbafuttatás: a saját lépéseimet is a gép teszi meg
var _ujra_frissit := false
var _fedo_gomb: Button = null
var _mutat := {}               # ami a kijelzőn/táblákon éppen látszik (a felfedés animációja alatt a régi kérdés)
var _lat_pont: Array = []      # a pultokon látszó pontszámok (a felfedéskor nőnek)
var _tipp_szoveg := ""
var _vendeg_var := -1
var _szunet_fedo: Control = null   # a nyitott szünetmenü (a második Esc ezt zárja be)
var _fomenuben := false
var _tipp_elonezet: Label = null

# a stúdió elemei
var _pultok: Array = []
var _kijelzo: Control
var _kozep: Control
var _tabla_nodek := {}
var _tipp_mezo: LineEdit
var _naplo: RichTextLabel
var _akcio: VBoxContainer
var _ido: Label
var _cset_kinek: OptionButton


func _ready() -> void:
	Rajz.betuk()
	theme = _tema()
	Halo.uzenet.connect(_halo_uzenet)
	Halo.allapot_valtozott.connect(_halo_allapot)
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false   # Androidon a vissza gomb ne lépjen ki azonnal (ld. _notification)
	if bool(Adat.beall["teljes"]) and not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var args := OS.get_cmdline_user_args()
	for p in args:
		if p.begins_with("--kep="):
			_kepernyokep(p.trim_prefix("--kep="), args)
			return
		if p == "--proba-helyi":
			_helyi_proba()
			return
		if p.begins_with("--proba-gazda="):
			_halo_proba(p.trim_prefix("--proba-gazda="), true)
			return
		if p.begins_with("--proba-vendeg="):
			_halo_proba(p.trim_prefix("--proba-vendeg="), false)
			return
	_fomenu()


# ── Kinézet ────────────────────────────────────────────────

func _stilus(szin: Color, keret: Color, sarok := 8, vastag := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = szin
	s.border_color = keret
	s.set_border_width_all(vastag)
	s.set_corner_radius_all(sarok)
	s.set_content_margin_all(8)
	return s


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = Rajz.szoveg_betu
	t.default_font_size = 20
	for o in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", o, _stilus(Color("5a2ca8"), Color("9b7bff"), 12))
		t.set_stylebox("hover", o, _stilus(Color("7a3fe0"), Rajz.NEON_K, 12))
		t.set_stylebox("pressed", o, _stilus(Color("3e1e78"), Rajz.NEON_K, 12))
		t.set_stylebox("disabled", o, _stilus(Color(0.2, 0.18, 0.35, 0.8), Color(0.4, 0.38, 0.6), 12))
		t.set_stylebox("focus", o, StyleBoxEmpty.new())
		t.set_color("font_color", o, Color.WHITE)
		t.set_color("font_hover_color", o, Color.WHITE)
		t.set_color("font_pressed_color", o, Rajz.NEON_K)
		t.set_color("font_disabled_color", o, Color(0.75, 0.72, 0.9))
		t.set_font("font", o, Rajz.vastag_betu)
		t.set_font_size("font_size", o, 19)
	t.set_stylebox("panel", "PanelContainer", _stilus(Rajz.PANEL, Rajz.PANEL_KERET, 16))
	t.set_stylebox("normal", "LineEdit", _stilus(Color("fbfbf6"), Rajz.NEON_K, 10))
	t.set_stylebox("focus", "LineEdit", _stilus(Color("ffffff"), Rajz.NEON_R, 10))
	t.set_color("font_color", "LineEdit", Rajz.TINTA)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.3, 0.3, 0.45, 0.5))
	t.set_color("caret_color", "LineEdit", Rajz.TINTA)
	t.set_color("font_color", "Label", Rajz.SZOVEG)
	t.set_color("default_color", "RichTextLabel", Rajz.SZOVEG)
	for o in ["CheckBox"]:
		t.set_color("font_color", o, Rajz.SZOVEG)
		t.set_color("font_hover_color", o, Rajz.NEON_K)
		t.set_color("font_pressed_color", o, Rajz.SZOVEG)
	t.set_font("normal_font", "RichTextLabel", Rajz.szoveg_betu)
	t.set_font("italics_font", "RichTextLabel", Rajz.szoveg_betu)
	t.set_font("bold_font", "RichTextLabel", Rajz.fekete_betu)
	t.set_font_size("normal_font_size", "RichTextLabel", 17)
	t.set_font_size("bold_font_size", "RichTextLabel", 17)
	t.set_font_size("italics_font_size", "RichTextLabel", 17)
	t.set_stylebox("panel", "PopupMenu", _stilus(Color("1e1650"), Rajz.PANEL_KERET, 10))
	t.set_color("font_color", "PopupMenu", Rajz.SZOVEG)
	t.set_color("font_hover_color", "PopupMenu", Rajz.NEON_K)
	t.set_stylebox("hover", "PopupMenu", _stilus(Color("3a2a90"), Color("3a2a90"), 6, 0))
	return t


func _uj_kepernyo(hatter := true) -> Control:
	if _kepernyo:
		_kepernyo.queue_free()
	if is_instance_valid(_fedo):
		_fedo.queue_free()
	_fedo = null
	if is_instance_valid(_szunet_fedo):
		_szunet_fedo.queue_free()
	_szunet_fedo = null
	_fomenuben = false
	_kepernyo = Control.new()
	_kepernyo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_kepernyo)
	if hatter:
		var h := TextureRect.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.texture = Rajz.kep("hatter")
		h.modulate = Color(0.8, 0.8, 0.9)
		_kepernyo.add_child(h)
		if h.texture == null:
			var cr := ColorRect.new()
			cr.set_anchors_preset(Control.PRESET_FULL_RECT)
			cr.color = Rajz.HATTER
			_kepernyo.add_child(cr)
	return _kepernyo


func _panel(szulo: Control, szel := 480.0) -> VBoxContainer:
	var kozep := CenterContainer.new()
	kozep.set_anchors_preset(Control.PRESET_FULL_RECT)
	szulo.add_child(kozep)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = szel
	kozep.add_child(p)
	var m := MarginContainer.new()
	for o in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + o, 18)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v


func _cimke(szulo: Node, s: String, meret := 20, kozepre := true, cim := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", meret)
	if cim:
		l.add_theme_font_override("font", Rajz.fekete_betu)
		l.add_theme_color_override("font_color", Rajz.NEON_K)
	if kozepre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	szulo.add_child(l)
	return l


func _gomb(szulo: Node, s: String, mit: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.pressed.connect(func():
		Hang.szol("kattint")
		mit.call())
	szulo.add_child(b)
	return b


func _sor(szulo: Node, felirat: String, elem: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	szulo.add_child(h)
	var l := _cimke(h, felirat, 19, false)
	l.custom_minimum_size.x = 170
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	elem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(elem)


func _valaszto(elemek: Array, kiv: int) -> OptionButton:
	var o := OptionButton.new()
	for e in elemek:
		o.add_item(str(e))
	o.select(kiv)
	return o


func _csuszka(ertek: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = ertek
	s.custom_minimum_size.x = 200
	return s


static func _ido_szoveg(mp: float) -> String:
	var m := int(mp) / 60
	return "%d:%02d" % [m, int(mp) % 60]


# ── Menük ──────────────────────────────────────────────────

func _fomenu(hiba := "") -> void:
	Halo.bezar()
	jatek_fut = false
	mod = ""
	var k := _uj_kepernyo()
	var v := _panel(k, 460)
	var cim := _cimke(v, Nyelv.t("cim").to_upper(), 50, true, true)
	cim.add_theme_color_override("font_color", Color.WHITE)
	cim.add_theme_constant_override("outline_size", 14)
	cim.add_theme_color_override("font_outline_color", Rajz.NEON_R.darkened(0.2))
	_cimke(v, Nyelv.t("alcim"), 18).add_theme_color_override("font_color", Rajz.NEON_K)
	_fomenuben = true
	if Szabaly.adat_hiba():
		hiba = Nyelv.t("adat_hiba")
	if hiba != "":
		_cimke(v, hiba, 18).add_theme_color_override("font_color", Rajz.PIROS)
	var sz := _gomb(v, Nyelv.t("szabaly"), _szabaly_menu)
	sz.add_theme_stylebox_override("normal", _stilus(Color("b8226e"), Rajz.NEON_R, 12))
	if not Szabaly.adat_hiba():
		if not Adat.mentett_jatek().is_empty():
			_gomb(v, Nyelv.t("folytat"), _folytat)
		_gomb(v, Nyelv.t("uj_jatek"), _uj_jatek_menu)
		var nb := _gomb(v, Nyelv.t("napi"), _napi_menu)
		nb.add_theme_stylebox_override("normal", _stilus(Color("1f6f8a"), Rajz.NEON_K, 12))
		_gomb(v, Nyelv.t("online"), _online_menu)
	_gomb(v, Nyelv.t("stat"), _stat_menu)
	_gomb(v, Nyelv.t("beall"), _beall_menu)
	if not OS.has_feature("web"):
		_gomb(v, Nyelv.t("kilep"), func(): get_tree().quit())
	_cimke(v, "v" + VERZIO, 13).modulate = Color(1, 1, 1, 0.5)


func _szabaly_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 900)
	_cimke(v, Nyelv.t("szabaly"), 32, true, true)
	v.add_child(_szabaly_doboz(520))
	_gomb(v, Nyelv.t("vissza"), vissza if vissza.is_valid() else _fomenu)


func _szabaly_doboz(mag: float) -> ScrollContainer:
	var g := ScrollContainer.new()
	g.custom_minimum_size = Vector2(860, mag)
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size.x = 840
	r.text = Nyelv.t("szabaly_szoveg")
	g.add_child(r)
	return g


func _uj_jatek_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 860)
	_cimke(v, Nyelv.t("uj_jatek"), 30, true, true)
	_cimke(v, Nyelv.t("uj_magyaraz"), 16)
	var racs := GridContainer.new()
	racs.columns = 2
	racs.add_theme_constant_override("h_separation", 24)
	racs.add_theme_constant_override("v_separation", 6)
	v.add_child(racs)
	var sorok: Array = []
	for i in Szabaly.MAX_JATEKOS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		racs.add_child(h)
		_cimke(h, "%d." % (i + 1), 18, false).custom_minimum_size.x = 30
		var tip := _valaszto([Nyelv.t("ember"), Nyelv.t("gep"), Nyelv.t("ures")], 0 if i == 0 else (1 if i < 4 else 2))
		tip.custom_minimum_size.x = 140
		h.add_child(tip)
		var n := LineEdit.new()
		n.max_length = 14
		n.text = Adat.nev() if i == 0 else GEP_NEVEK[i]
		n.custom_minimum_size.x = 210
		h.add_child(n)
		sorok.append([tip, n])
	var info := _cimke(v, "", 16)
	var indit := Button.new()
	var ellenoriz := func():
		var db := 0
		var ember := 0
		for s in sorok:
			if s[0].selected != 2:
				db += 1
			if s[0].selected == 0:
				ember += 1
		indit.disabled = db < Szabaly.MIN_JATEKOS or ember == 0
		if db >= Szabaly.MIN_JATEKOS:
			var kor := 2 if db <= 5 else 1
			info.text = Nyelv.t("letszam") % [db, kor, db * kor * Szabaly.KERDES_FORDULONKENT]
		else:
			info.text = Nyelv.t("keves")
	for s in sorok:
		s[0].item_selected.connect(func(_x): ellenoriz.call())
	ellenoriz.call()
	indit.text = Nyelv.t("indit")
	indit.pressed.connect(func():
		helyek = []
		for s in sorok:
			if s[0].selected == 2:
				continue
			var nev: String = s[1].text.strip_edges()
			if nev == "":
				nev = GEP_NEVEK[helyek.size()]
			helyek.append({"tipus": "ember" if s[0].selected == 0 else "gep", "nev": nev.left(14), "azon": ""})
		if helyek[0]["tipus"] == "ember" and str(helyek[0]["nev"]) != Adat.nev():
			Adat.beall["nev"] = helyek[0]["nev"]
			Adat.ment_beall()
		mod = "helyi"
		_indit_uj())
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	indit.custom_minimum_size.x = 220
	h.add_child(indit)
	_gomb(h, Nyelv.t("vissza"), _fomenu).custom_minimum_size.x = 220


func _beall_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 560)
	_cimke(v, Nyelv.t("beall"), 32, true, true)
	var nev := LineEdit.new()
	nev.max_length = 14
	nev.text = Adat.nev() if str(Adat.beall["nev"]).strip_edges() != "" or Fiok.nev != "" else ""
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ny := _valaszto(Nyelv.NYELVEK.map(func(x): return Nyelv.NEVEK[x]), maxi(Nyelv.NYELVEK.find(Adat.beall["nyelv"]), 0))
	_sor(v, Nyelv.t("nyelv"), ny)
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero())
	var h := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), h)
	h.value_changed.connect(func(x): Adat.beall["hang"] = x; Hang.szol("kattint"))
	var tempok := [0.7, 1.0, 1.5]
	var te := _valaszto([Nyelv.t("lassu"), Nyelv.t("normal"), Nyelv.t("gyors")], maxi(tempok.find(float(Adat.beall["tempo"])), 1))
	_sor(v, Nyelv.t("tempo"), te)
	var tk := CheckBox.new()
	tk.button_pressed = bool(Adat.beall["teljes"])
	tk.text = Nyelv.t("teljes")
	if not OS.has_feature("web"):
		v.add_child(tk)
	_gomb(v, Nyelv.t("ment"), func():
		Adat.beall["nev"] = nev.text.strip_edges().left(14)
		Adat.beall["nyelv"] = Nyelv.NYELVEK[ny.selected]
		Nyelv.aktualis = Adat.beall["nyelv"]
		Adat.beall["tempo"] = tempok[te.selected]
		if not OS.has_feature("web") and tk.button_pressed != bool(Adat.beall["teljes"]):
			Adat.beall["teljes"] = tk.button_pressed
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tk.button_pressed else DisplayServer.WINDOW_MODE_WINDOWED)
		Adat.ment_beall()
		if vissza.is_valid():
			vissza.call()
		else:
			_fomenu())


func _stat_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 520)
	_cimke(v, Nyelv.t("stat"), 32, true, true)
	var s := Adat.stat
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	var sorok := [["s_jatszott", int(s["jatszott"])],
		["s_nyert", "%d (%d%%)" % [int(s["nyert"]), int(100.0 * s["nyert"] / maxf(s["jatszott"], 1))]],
		["s_pont", int(s["pont"])],
		["s_legjobb", int(s["legjobb"])],
		["s_gyoztes", int(s["gyoztes"])],
		["s_telitalalat", int(s["telitalalat"])],
		["s_jelolo", int(s["jelolo"])],
		["s_ido", _ido_szoveg(float(s["ido"]))]]
	for sor in sorok:
		_cimke(g, Nyelv.t(sor[0]), 19, false)
		var l := _cimke(g, str(sor[1]), 19, false)
		l.add_theme_color_override("font_color", Rajz.ARANY)
	var torol: Button
	torol = _gomb(v, Nyelv.t("stat_torol"), func():
		if torol.text != Nyelv.t("biztos"):
			torol.text = Nyelv.t("biztos")
		else:
			Adat.stat_torol()
			_stat_menu())
	_gomb(v, Nyelv.t("vissza"), _fomenu)


# ── Online szoba ───────────────────────────────────────────

func _online_menu() -> void:
	var v := _panel(_uj_kepernyo(), 500)
	_cimke(v, Nyelv.t("online"), 32, true, true)
	Fiok.beolvas()
	if not Fiok.belepve():
		_cimke(v, Nyelv.t("belepes_kell_web" if OS.has_feature("web") else "belepes_kell"), 17).custom_minimum_size.x = 460
		if OS.has_feature("web"):
			_gomb(v, Nyelv.t("belepes"), func(): JavaScriptBridge.eval("window.open('../../fiok.html', '_blank')", true))
		else:
			var fn := LineEdit.new()
			fn.placeholder_text = Nyelv.t("fioknev_email")
			v.add_child(fn)
			var jsz := LineEdit.new()
			jsz.placeholder_text = Nyelv.t("jelszo")
			jsz.secret = true
			v.add_child(jsz)
			var uz := _cimke(v, "", 15)
			var bg: Button
			bg = _gomb(v, Nyelv.t("belep_itt"), func():
				if fn.text.strip_edges() == "" or jsz.text == "":
					return
				bg.disabled = true
				uz.text = "…"
				Fiok.belep(fn.text.strip_edges(), jsz.text, func(hiba: String):
					if hiba == "":
						_online_menu()
					else:
						bg.disabled = false
						uz.text = Nyelv.t("belep_rossz" if hiba == "rossz" else "h_szerver")))
		_gomb(v, Nyelv.t("ujra_nez"), _online_menu)
		_gomb(v, Nyelv.t("vissza"), _fomenu)
		return
	if str(Adat.beall["nev"]).strip_edges() == "" and Fiok.nev != "":
		Adat.beall["nev"] = Fiok.nev.left(14)
		Adat.ment_beall()
	var nev := LineEdit.new()
	nev.max_length = 14
	nev.text = str(Adat.beall["nev"])
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ment := func():
		Adat.beall["nev"] = nev.text.strip_edges()
		Adat.ment_beall()
	_gomb(v, Nyelv.t("szoba_uj"), func():
		ment.call()
		_szoba_nyit(Halo.uj_kod()))
	var kod := LineEdit.new()
	kod.max_length = 7
	kod.placeholder_text = "ABC234"
	_sor(v, Nyelv.t("kod"), kod)
	_gomb(v, Nyelv.t("szoba_be"), func():
		ment.call()
		if kod.text.strip_edges().replace("-", "").length() >= 6:
			_csatlakozas(kod.text))
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _szoba_nyit(kod: String) -> void:
	mod = "gazda"
	en = 0
	jatek_fut = false
	helyek = [{"tipus": "ember", "nev": Adat.nev(), "azon": Adat.beall["azon"], "kulcs": true}]
	_latott_gazda = {}
	_varakozo()
	await get_tree().process_frame
	Halo.gazda_kulcs()
	Halo.csatlakozik(kod)


func _csatlakozas(kod: String) -> void:
	mod = "vendeg"
	helyek = []
	a = {}
	en = -1
	jatek_fut = false
	_gazda_csend = 0.0
	Halo.csatlakozik(kod)
	_varakozo()


func _varakozo() -> void:
	var v := _panel(_uj_kepernyo(), 420)
	_cimke(v, Nyelv.t("kapcsol"), 24)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _lobbi() -> void:
	var v := _panel(_uj_kepernyo(), 700)
	_cimke(v, Nyelv.t("kod_kuld" if mod == "gazda" else "varunk"), 18)
	var kl := _cimke(v, Halo.kod.substr(0, 3) + "-" + Halo.kod.substr(3), 46, true, true)
	kl.add_theme_color_override("font_color", Rajz.ARANY)
	if mod == "gazda":
		_gomb(v, Nyelv.t("masol"), func(): DisplayServer.clipboard_set(Halo.kod))
	var racs := GridContainer.new()
	racs.columns = 2
	racs.add_theme_constant_override("h_separation", 40)
	v.add_child(racs)
	for i in Szabaly.MAX_JATEKOS:
		var s: String = Nyelv.t("ures")
		if i < helyek.size():
			s = str(helyek[i]["nev"])
			if helyek[i]["tipus"] == "gep":
				s += "  (%s)" % Nyelv.t("gep")
			elif not bool(helyek[i].get("kulcs", true)):
				s += "  …"
		_cimke(racs, "%d.  %s" % [i + 1, s], 18, false)
	if mod == "gazda":
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		_gomb(h, Nyelv.t("gep_be"), func():
			if helyek.size() < Szabaly.MAX_JATEKOS:
				helyek.append({"tipus": "gep", "nev": GEP_NEVEK[helyek.size()], "azon": "", "kulcs": true})
				_lobbi_kuld()
				_lobbi())
		_gomb(h, Nyelv.t("gep_ki"), func():
			for i in range(helyek.size() - 1, 0, -1):
				if helyek[i]["tipus"] == "gep":
					helyek.remove_at(i)
					break
			_lobbi_kuld()
			_lobbi())
		var kesz := true
		for x in helyek:
			if not bool(x.get("kulcs", true)):
				kesz = false
		var indit := _gomb(v, Nyelv.t("indit"), func():
			_indit_uj())
		indit.disabled = helyek.size() < Szabaly.MIN_JATEKOS or not kesz
		if helyek.size() < Szabaly.MIN_JATEKOS:
			_cimke(v, Nyelv.t("keves"), 15)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _helyek_lista() -> Array:
	return helyek.map(func(h): return {"nev": h["nev"], "tipus": h["tipus"], "azon": h["azon"], "kulcs": bool(h.get("kulcs", true))})


func _lobbi_kuld() -> void:
	Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})


func _halo_allapot(s: String) -> void:
	if s == "kesz":
		if mod == "gazda":
			if jatek_fut:
				_allapot_kuld()
			else:
				_lobbi_kuld()
				_lobbi()
		elif mod == "vendeg":
			Halo.kuld({"t": "be", "azon": Adat.beall["azon"], "nev": Adat.nev(), "v": Halo.PROTOKOLL})
	else:
		_fomenu(Nyelv.t("h_bontva" if s == "bontva" else "h_szerver"))


func _hely_azon(azon: String) -> int:
	for i in helyek.size():
		if azon != "" and str(helyek[i]["azon"]) == azon:
			return i
	return -1


const TITKOK := ["tipp", "jelolo"]


func _halo_uzenet(m: Dictionary) -> void:
	var t := str(m.get("t", ""))
	var azon := str(m.get("azon", ""))
	if t == "cset":
		if jatek_fut:
			_cset_mutat(int(m.get("i", -1)), int(m.get("k", 0)), int(m.get("cel", -1)))
		return
	if mod == "gazda":
		var i := _hely_azon(azon)
		if i >= 0:
			_latott_gazda[azon] = 0.0
			if helyek[i]["tipus"] == "kiesett":
				helyek[i]["tipus"] = "tavoli"
				_naplo_ir(Nyelv.t("n_visszajott") % helyek[i]["nev"], Rajz.ZOLD)
		match t:
			"be":
				if int(m.get("v", 0)) != Halo.PROTOKOLL:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_verzio"})
				elif i >= 0:
					if jatek_fut:
						Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})
						_allapot_kuld()
					else:
						_lobbi_kuld()
				elif not jatek_fut and helyek.size() < Szabaly.MAX_JATEKOS and azon != "":
					var n := str(m.get("nev", "")).strip_edges().left(14)
					helyek.append({"tipus": "tavoli", "nev": n if n != "" else Nyelv.t("jatekos"), "azon": azon, "kulcs": false})
					_latott_gazda[azon] = 0.0
					Hang.szol("csengo")
					_lobbi_kuld()
					_lobbi()
				else:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_tele"})
			"kulcs":
				if i >= 0 and Halo.vendeg_kulcs_fogad(azon, str(m.get("k", ""))):
					helyek[i]["kulcs"] = true
					if jatek_fut:
						_allapot_kuld()
					else:
						_lobbi_kuld()
						_lobbi()
			"lep":
				if jatek_fut and i >= 0 and Halo.vendeg_aes.has(azon):
					var lm := Halo.nyit(Halo.vendeg_aes[azon], str(m.get("z", "")))
					if not lm.is_empty():
						_lep(i, lm)
	elif mod == "vendeg":
		if t in ["lobbi", "all", "el"]:
			_gazda_csend = 0.0
		match t:
			"nem":
				if azon == Adat.beall["azon"]:
					_fomenu(Nyelv.t(str(m.get("ok", "h_tele"))))
			"lobbi":
				var pem := str(m.get("pem", ""))
				helyek = m.get("helyek", [])
				en = _hely_azon(Adat.beall["azon"])
				if en >= 0 and pem != "":
					var sajat: Dictionary = helyek[en]
					if not bool(sajat.get("kulcs", false)) or Halo.sajat_aes.is_empty():
						Halo.kuld({"t": "kulcs", "azon": Adat.beall["azon"], "k": Halo.vendeg_kulcs(pem)})
				if not jatek_fut and en >= 0:
					_lobbi()
			"all":
				helyek = m.get("helyek", [])
				var i := _hely_azon(Adat.beall["azon"])
				if i < 0 or not m.get("a") is Dictionary:
					return
				en = i
				var uj: Dictionary = m["a"]
				var titok := Halo.nyit(Halo.sajat_aes, str(m.get("titkok", {}).get(Adat.beall["azon"], "")))
				if not titok.is_empty():
					var j: Dictionary = uj["jatekosok"][en]
					for kk in TITKOK:
						if titok.has(kk):
							j[kk] = titok[kk]
				uj = Szabaly.normalizal(uj)
				var uj_jatek := not jatek_fut or int(uj.get("lepes", 0)) < int(a.get("lepes", 0))
				a = uj
				nezo = en
				if uj_jatek:
					_latott = maxi(a["naplo"].size() - 1, 0)
					_asztal()
				_ujra_frissit = true


## a gazda mindenkinek elküldi az állapotot; a titkokat vendégenként a saját kulcsával zárja le
func _allapot_kuld() -> void:
	var nyilt := _nyilvanos_allapot()
	var titkok := {}
	for h in helyek:
		var az := str(h["azon"])
		if h["tipus"] in ["tavoli", "kiesett"] and Halo.vendeg_aes.has(az):
			var i := _hely_azon(az)
			var j: Dictionary = a["jatekosok"][i]
			var t := {}
			for kk in TITKOK:
				if j.has(kk):
					t[kk] = j[kk]
			titkok[az] = Halo.zar(Halo.vendeg_aes[az], t)
	Halo.kuld({"t": "all", "a": nyilt, "helyek": _helyek_lista(), "titkok": titkok})


func _nyilvanos_allapot() -> Dictionary:
	var m: Dictionary = a.duplicate(true)
	m["rng"] = 0
	m["pakli"] = []
	for j in m["jatekosok"]:
		if m["fazis"] == "tipp":
			j["tipp"] = -1.0      # amíg mindenki nem tippelt, a táblák le vannak fordítva
		if m["fazis"] == "jelol":
			j["jelolo"] = -1
	return m


func _kuld_lepes(lm: Dictionary) -> void:
	Halo.kuld({"t": "lep", "azon": Adat.beall["azon"], "z": Halo.zar(Halo.sajat_aes, lm)})


# ── Játék indítása ─────────────────────────────────────────

func _indit_uj() -> void:
	var jk: Array = []
	for h in helyek:
		jk.append({"nev": h["nev"], "gep": h["tipus"] == "gep"})
	a = Szabaly.uj(jk, randi(), Adat.latott)
	if Szabaly.adat_hiba():
		_fomenu(Nyelv.t("adat_hiba"))
		return
	_vege_mutatva = false
	if mod == "gazda":
		en = 0
		nezo = 0
		_allapot_kuld()
	else:
		nezo = _egyetlen_ember()
	_latott = a["naplo"].size()
	_asztal()
	_mentes()


func _folytat() -> void:
	var m := Adat.mentett_jatek()
	if m.is_empty():
		_fomenu()
		return
	a = Szabaly.normalizal(m["a"])
	helyek = m["helyek"]
	mod = "helyi"
	_vege_mutatva = false
	nezo = _egyetlen_ember()
	_latott = a["naplo"].size()
	_asztal()


func _mentes() -> void:
	if mod == "helyi" and jatek_fut and a["nyertes"] == "":
		Adat.ment_jatek({"a": a, "helyek": helyek})


func _emberek() -> Array:
	var r: Array = []
	for i in helyek.size():
		if helyek[i]["tipus"] == "ember":
			r.append(i)
	return r


func _egyetlen_ember() -> int:
	var e := _emberek()
	return e[0] if e.size() == 1 else -1


func _helyi_ember(i: int) -> bool:
	if i < 0 or i >= helyek.size():
		return false
	if mod == "helyi":
		return helyek[i]["tipus"] == "ember"
	return i == en


## kinek a nevében lép a gép: gépi játékos, vagy kiesett online játékos (a gazdánál)
func _gepi(i: int) -> bool:
	var t: String = helyek[i]["tipus"]
	return t == "gep" or (mod == "gazda" and t == "kiesett") or (_auto and _helyi_ember(i))


# ── A stúdió ───────────────────────────────────────────────

func _asztal() -> void:
	jatek_fut = true
	_anim = false
	_mutat = {}
	_lat_pont = []
	for j in a["jatekosok"]:
		_lat_pont.append(int(j["pont"]))
	_tipp_szoveg = ""
	var k := _uj_kepernyo()
	var hatter := k.get_child(0) as TextureRect
	if hatter:
		hatter.modulate = Color(0.55, 0.55, 0.7)
	# versenyzői pultok
	_pultok = []
	var n: int = a["jatekosok"].size()
	var lep := 156.0
	var x0 := 640.0 - (n * lep - 6.0) / 2.0
	for i in n:
		var p := Pult.new()
		p.index = i
		p.position = Vector2(x0 + i * lep, 8)
		k.add_child(p)
		_pultok.append(p)
	# a nagy kijelző: kérdés
	_kijelzo = Control.new()
	_kijelzo.position = Vector2(40, 128)
	_kijelzo.size = Vector2(1200, 118)
	_kijelzo.draw.connect(_kijelzo_rajz)
	k.add_child(_kijelzo)
	# középen: lehetőségek vagy táblák
	_kozep = Control.new()
	_kozep.position = Vector2(12, 252)
	_kozep.size = Vector2(1256, 272)
	k.add_child(_kozep)
	# lent balra: teendő (billentyűzet, magyarázat)
	var ap := PanelContainer.new()
	ap.position = Vector2(12, 532)
	ap.size = Vector2(760, 180)
	k.add_child(ap)
	_akcio = VBoxContainer.new()
	_akcio.add_theme_constant_override("separation", 6)
	_akcio.alignment = BoxContainer.ALIGNMENT_CENTER
	ap.add_child(_akcio)
	# lent jobbra: menü, idő, napló, üzenetek
	var np := PanelContainer.new()
	np.position = Vector2(782, 532)
	np.size = Vector2(486, 180)
	k.add_child(np)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 3)
	np.add_child(nv)
	var fej := HBoxContainer.new()
	fej.add_theme_constant_override("separation", 8)
	nv.add_child(fej)
	var szunet := Button.new()
	szunet.custom_minimum_size = Vector2(40, 30)
	szunet.tooltip_text = Nyelv.t("szunet")
	var ikon := Control.new()
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ikon.set_anchors_preset(Control.PRESET_FULL_RECT)
	ikon.draw.connect(func():
		for i in 3:
			ikon.draw_line(Vector2(11, 9 + i * 6), Vector2(29, 9 + i * 6), Color.WHITE, 3.0, true))
	szunet.add_child(ikon)
	szunet.pressed.connect(_szunet_menu)
	fej.add_child(szunet)
	_ido = Label.new()
	_ido.add_theme_font_size_override("font_size", 15)
	_ido.add_theme_font_override("font", Rajz.vastag_betu)
	_ido.add_theme_color_override("font_color", Rajz.ARANY)
	_ido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ido.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fej.add_child(_ido)
	_naplo = RichTextLabel.new()
	_naplo.bbcode_enabled = true
	_naplo.scroll_following = true
	_naplo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_naplo.add_theme_font_size_override("normal_font_size", 14)
	_naplo.add_theme_font_size_override("bold_font_size", 14)
	nv.add_child(_naplo)
	var cs := HBoxContainer.new()
	cs.add_theme_constant_override("separation", 4)
	nv.add_child(cs)
	_cset_kinek = OptionButton.new()
	_cset_kinek.add_theme_font_size_override("font_size", 13)
	_cset_kinek.custom_minimum_size.x = 120
	_cset_kinek.add_item(Nyelv.t("mindenki"))
	for i in n:
		_cset_kinek.add_item(str(a["jatekosok"][i]["nev"]))
	cs.add_child(_cset_kinek)
	var cm := MenuButton.new()
	cm.text = Nyelv.t("mondd")
	cm.flat = false
	cm.add_theme_font_size_override("font_size", 14)
	for c in CSET_DB:
		cm.get_popup().add_item(Nyelv.t("cs%d" % c), c)
	cm.get_popup().id_pressed.connect(_cset_kuld)
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cs.add_child(cm)
	_naplo_ir(Nyelv.t("n_kezdet") % [n, int(a["korok"]) * Szabaly.KERDES_FORDULONKENT], Rajz.ARANY)
	_naplo_ir(Nyelv.t("n_kor") % _jnev(int(a["felolvaso"])), Rajz.NEON_K)
	_frissit()


func _naplo_ir(s: String, szin := Rajz.SZOVEG) -> void:
	if _naplo:
		_naplo.append_text("[color=#%s]%s[/color]\n" % [szin.to_html(false), s])


func _jnev(i: int) -> String:
	if i < 0 or i >= a["jatekosok"].size():
		return "?"
	return str(a["jatekosok"][i]["nev"])


func _tj() -> String:
	return "," if Nyelv.aktualis == "hu" else "."


## a kérdés, ami éppen a kijelzőn van: a felfedés animációja alatt még a régi
func _kijelzo_kerdes() -> Array:
	if _mutat.has("kartya"):
		return [int(_mutat["kartya"]), int(_mutat.get("opcio", -1))]
	return [int(a["kartya"]), int(a["opcio"])]


func _kijelzo_rajz() -> void:
	var r := Rect2(Vector2.ZERO, _kijelzo.size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.08, 0.92)
	sb.set_corner_radius_all(16)
	_kijelzo.draw_style_box(sb, r)
	# LED-pontrács
	for y in range(8, int(r.size.y) - 4, 8):
		_kijelzo.draw_line(Vector2(12, y), Vector2(r.size.x - 12, y), Color(1, 1, 1, 0.025), 1.0)
	Rajz.neon(_kijelzo, r, Rajz.NEON_K, 3, 16)
	if not jatek_fut or a.is_empty():
		return
	var kq := _kijelzo_kerdes()
	var ny := Nyelv.aktualis
	var fej := Szabaly.kartya_fej(kq[0], ny)
	if kq[1] < 0:
		Rajz.korvonalas(_kijelzo, Vector2(0, 52), fej, 38, Rajz.NEON_K, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		Rajz.szoveg(_kijelzo, Vector2(0, 92), Nyelv.t("k_valaszt") % _jnev(int(a["felolvaso"])), 20, Rajz.HALVANY,
			r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.vastag_betu)
		return
	var s := Szabaly.kerdes_szoveg(kq[0], kq[1], ny)
	var m := 38
	while m > 20 and Rajz.fekete_betu.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x > r.size.x - 40:
		m -= 2
	Rajz.korvonalas(_kijelzo, Vector2(0, 50), s, m, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if _mutat.has("valasz"):
		var v := Szabaly.szam(float(_mutat["valasz"]), _tj())
		Rajz.korvonalas(_kijelzo, Vector2(0, 100), "%s: %s" % [Nyelv.t("valasz_cim"), v], 30, Rajz.ARANY, r.size.x,
			HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu, 5, Color(0.3, 0.15, 0, 0.9))
	else:
		Rajz.szoveg(_kijelzo, Vector2(0, 96), Nyelv.t("kor_n") % [_kerdes_sorszam(), int(a["korok"]) * Szabaly.KERDES_FORDULONKENT],
			18, Rajz.HALVANY, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.vastag_betu)


func _kerdes_sorszam() -> int:
	return int(a["kor"]) * Szabaly.KERDES_FORDULONKENT + int(a["kerdes_n"]) + 1


## minden kijelzés az állapotból (és abból, hogy kinek a szemével nézünk)
func _frissit() -> void:
	if not jatek_fut or _kozep == null:
		return
	var fazis := str(a["fazis"])
	var var_ra := Szabaly.varunk(a)
	var vege: bool = a["nyertes"] != ""
	_ido.text = "%s   ·   %s" % [Nyelv.t("kor_n") % [mini(_kerdes_sorszam(), int(a["korok"]) * 2), int(a["korok"]) * Szabaly.KERDES_FORDULONKENT],
		_ido_szoveg(float(a["ido"]))]
	for p: Pult in _pultok:
		var i := p.index
		var j: Dictionary = a["jatekosok"][i]
		p.nev = str(j["nev"])
		p.pont = int(_lat_pont[i]) if i < _lat_pont.size() else int(j["pont"])
		p.felolvaso = int(a["felolvaso"]) == i and not vege
		p.kesz = bool(j["kesz"]) and fazis in ["tipp", "jelol"] and not _anim
		p.soron = i in var_ra and not vege and not _anim
		p.en = i == nezo
		p.gep = helyek[i]["tipus"] == "gep" if i < helyek.size() else false
		p.kint = helyek[i]["tipus"] == "kiesett" if i < helyek.size() else false
		p.queue_redraw()
	_kijelzo.queue_redraw()
	_kozep_frissit()
	_akcio_frissit()


func _en_lepek() -> bool:
	return jatek_fut and nezo >= 0 and _helyi_ember(nezo) and nezo in Szabaly.varunk(a) and a["nyertes"] == "" \
		and _fedo == null and not _gepi(nezo) and not _anim


## középen: a felolvasó választ (8 kérdés), vagy a táblák (tipp, jelölés, felfedés)
func _kozep_frissit() -> void:
	for c in _kozep.get_children():
		c.queue_free()
	_tabla_nodek = {}
	var fazis := str(a["fazis"])
	_kijelzo.visible = not (_mutat.is_empty() and fazis == "valaszt" and a["nyertes"] == "")
	if _mutat.is_empty() and fazis == "valaszt" and a["nyertes"] == "":
		_lehetosegek()
		return
	if _mutat.is_empty() and a["nyertes"] != "":
		return
	var tl: Array = Szabaly.tippelok(a) if not _mutat.has("tippelok") else _mutat["tippelok"]
	var db: int = tl.size()
	var lep := minf(176.0, 1240.0 / maxf(db, 1))
	var x0 := 628.0 - (db * lep - (lep - Tabla.MERET.x)) / 2.0
	var jelolhet := _en_lepek() and fazis == "jelol" and not _mutat.has("valasz")
	for k in db:
		var i: int = tl[k]
		var t := Tabla.new()
		t.index = i
		t.nev = _jnev(i)
		t.tizedes = _tj()
		t.position = Vector2(x0 + k * lep, 70)
		if _mutat.has("tippek"):
			t.tipp = float(_mutat["tippek"].get(str(i), -1.0))
		elif nezo >= 0 and i == nezo and _helyi_ember(nezo) and bool(a["jatekosok"][i]["kesz"]):
			t.tipp = -1.0
			t.kesz = true
		else:
			t.kesz = bool(a["jatekosok"][i]["kesz"]) and fazis == "tipp"
		if _mutat.has("jelolok"):
			for x in tl:
				if int(_mutat["jelolok"].get(str(x), -1)) == i:
					t.jelolok.append(x)
		elif fazis == "jelol" and nezo >= 0 and _helyi_ember(nezo) and int(a["jatekosok"][nezo]["jelolo"]) == i:
			t.jelolok.append(nezo)
		t.nyert = i in _mutat.get("gyoztes", [])
		t.kijelolheto = jelolhet
		t.valasztva.connect(_tabla_kattint)
		t.frissit()
		_kozep.add_child(t)
		_tabla_nodek[i] = t
	# a felfedés után: indoklás a táblák alatt
	if _mutat.has("valasz"):
		var l := Label.new()
		l.text = Szabaly.indoklas(int(_mutat["kartya"]), int(_mutat["opcio"]), Nyelv.aktualis)
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", Rajz.HALVANY)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(20, 226)
		l.size = Vector2(1216, 44)
		_kozep.add_child(l)
	else:
		var l := Label.new()
		l.text = Nyelv.t("k_tipp") if fazis == "tipp" else (Nyelv.t("k_jelol") if fazis == "jelol" else "")
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_font_override("font", Rajz.vastag_betu)
		l.add_theme_color_override("font_color", Rajz.NEON_K)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(20, 18)
		l.size = Vector2(1216, 30)
		_kozep.add_child(l)


## a felolvasó kártyája: a nyomtatott kártyák mintájára
func _lehetosegek() -> void:
	var k := Kartya.new()
	k.kartya = int(a["kartya"])
	k.volt = a["volt"].map(func(x): return int(x))
	k.kattinthato = _en_lepek()
	k.size = Vector2(320, 404)
	k.position = Vector2(468, -128)
	k.valasztva.connect(func(x):
		Hang.szol("kattint")
		_lepes_kuld({"t": "valaszt", "k": x}))
	_kozep.add_child(k)
	k.scale = Vector2(0.96, 0.96)
	k.pivot_offset = k.size / 2
	create_tween().tween_property(k, "scale", Vector2.ONE, 0.15)


func _akcio_frissit() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	var fazis := str(a["fazis"])
	if a["nyertes"] != "" or _anim:
		if _mutat.has("valasz"):
			var gy: Array = _mutat.get("gyoztes", [])
			_cimke(_akcio, Nyelv.t("legkozelebb") % ", ".join(gy.map(func(x): return _jnev(int(x)))), 22, true, true)
		return
	if not _en_lepek():
		var nevek: Array = Szabaly.varunk(a).map(func(x): return _jnev(x))
		if nezo >= 0 and nezo == int(a["felolvaso"]) and fazis in ["tipp", "jelol"]:
			_cimke(_akcio, Nyelv.t("felolvaso_var"), 19)
		elif nezo >= 0 and fazis == "tipp" and bool(a["jatekosok"][nezo]["kesz"]):
			_cimke(_akcio, Nyelv.t("tipp_kesz") % Szabaly.szam(float(a["jatekosok"][nezo]["tipp"]), _tj()), 20, true, true)
		elif nezo >= 0 and fazis == "jelol" and bool(a["jatekosok"][nezo]["kesz"]):
			_cimke(_akcio, Nyelv.t("jelol_kesz"), 20)
		_cimke(_akcio, Nyelv.t("varunk_ra") % ", ".join(nevek) if not nevek.is_empty() else "…", 17)
		return
	match fazis:
		"valaszt":
			_cimke(_akcio, Nyelv.t("a_valaszt"), 22, true, true)
		"tipp":
			_billentyuzet()
		"jelol":
			_cimke(_akcio, Nyelv.t("a_jelol"), 19)


## a tipp beírása: kijelző + számbillentyűk (telefonon is kényelmes), és a gép billentyűzete is megy
func _billentyuzet() -> void:
	_cimke(_akcio, Nyelv.t("a_tipp"), 18, true, true)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	_akcio.add_child(h)
	_tipp_mezo = _tipp_mezo_uj(func(t): _tipp_szoveg = t)
	_tipp_mezo.text = _tipp_szoveg
	_tipp_mezo.text_submitted.connect(func(_s): _tipp_kuld())
	h.add_child(_tipp_mezo)
	var ok := _gomb(h, Nyelv.t("tipp_ok"), _tipp_kuld)
	ok.custom_minimum_size = Vector2(220, 52)
	ok.add_theme_stylebox_override("normal", _stilus(Color("1f8a52"), Rajz.ZOLD, 12))
	ok.add_theme_stylebox_override("hover", _stilus(Color("27a864"), Color.WHITE, 12))
	_szambillentyuk(_akcio)
	_tipp_elonezet = _cimke(_akcio, "", 16)
	_tipp_elonezet.add_theme_color_override("font_color", Rajz.ARANY)
	_tipp_elonezet_frissit()
	_cimke(_akcio, Nyelv.t("kerekit"), 13).modulate = Color(1, 1, 1, 0.6)
	if not OS.has_feature("mobile") and not OS.has_feature("web_android") and not OS.has_feature("web_ios"):
		_tipp_mezo.call_deferred("grab_focus")


## a tippmező: ezres tagolót és tizedesjelet is elfogad; a többi karaktert kiszűri
func _tipp_mezo_uj(valtozott: Callable) -> LineEdit:
	var m := LineEdit.new()
	m.custom_minimum_size = Vector2(300, 52)
	m.max_length = 18
	m.alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.add_theme_font_size_override("font_size", 30)
	m.add_theme_font_override("font", Rajz.fekete_betu)
	m.placeholder_text = "?"
	m.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	m.text_changed.connect(func(s):
		var tiszta := ""
		for ch in s:
			if ch in "0123456789., \u00a0\u2009\u202f":
				tiszta += ch
		if tiszta != s:
			var c: int = m.caret_column - (s.length() - tiszta.length())
			m.text = tiszta
			m.caret_column = clampi(c, 0, tiszta.length())
		valtozott.call(tiszta)
		_tipp_elonezet_frissit())
	return m


## a képernyős számbillentyűk (telefonon kényelmes)
func _szambillentyuk(szulo: Control) -> void:
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 5)
	szulo.add_child(g)
	for ch in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", _tj(), "⌫"]:
		var b := Button.new()
		b.text = ch
		b.custom_minimum_size = Vector2(54, 44)
		b.add_theme_font_size_override("font_size", 22)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			Hang.szol("kattint", 1.2)
			_szamgomb(ch))
		g.add_child(b)


func _szamgomb(ch: String) -> void:
	var t := _tipp_mezo.text
	if ch == "⌫":
		t = t.left(-1)
	elif ch == _tj():
		if not _tj() in t:
			t += ch
	elif t.length() < _tipp_mezo.max_length:
		t += ch
	_tipp_mezo.text = t
	_tipp_mezo.caret_column = t.length()
	_tipp_mezo.text_changed.emit(t)


func _tipp_ertek(t: String) -> float:
	return Szabaly.szam_beolvas(t, _tj())


## a beírt szám értelmezése élőben a mező alatt: „= 1 000” (kerekítve, ahogy a táblára kerül)
func _tipp_elonezet_frissit() -> void:
	if not is_instance_valid(_tipp_elonezet) or not is_instance_valid(_tipp_mezo):
		return
	var t := _tipp_mezo.text.strip_edges()
	var v := _tipp_ertek(t)
	if t == "":
		_tipp_elonezet.text = " "
	elif is_nan(v) or v <= 0.0:
		_tipp_elonezet.text = Nyelv.t("tipp_rossz")
	else:
		_tipp_elonezet.text = "= " + Szabaly.szam(Szabaly.kerekit(v), _tj())


func _tipp_kuld() -> void:
	if not _en_lepek() or str(a["fazis"]) != "tipp":
		return
	var v := _tipp_ertek(_tipp_szoveg)
	if is_nan(v) or v <= 0.0 or v > 1e12:
		Hang.szol("kattint", 0.6)
		return
	_tipp_szoveg = ""
	Hang.szol("tipp")
	_lepes_kuld({"t": "tipp", "v": v})


func _tabla_kattint(i: int) -> void:
	if not _en_lepek() or str(a["fazis"]) != "jelol":
		return
	Hang.szol("jelolo")
	_lepes_kuld({"t": "jelol", "cel": i})


## egy saját (emberi) lépés: helyben/gazdaként azonnal, vendégként a gazdának küldve
func _lepes_kuld(lm: Dictionary) -> void:
	if nezo < 0:
		return
	if mod == "vendeg":
		_kuld_lepes(lm)
		_vendeg_var = int(a["lepes"])
		_akcio_frissit_var()
		return
	var ki := nezo
	_lep(nezo, lm)
	# több ember egy gépen: ha nem ugyanő lép tovább, eltakarjuk a titkokat
	if mod == "helyi" and _emberek().size() > 1 and not ki in Szabaly.varunk(a):
		nezo = -1
	_frissit()


func _akcio_frissit_var() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	_cimke(_akcio, "…", 22)


func _lep(i: int, lm: Dictionary) -> void:
	var h := Szabaly.lep(a, i, lm)
	if h != "":
		return
	if mod == "gazda":
		_allapot_kuld()
	_mentes()
	_ujra_frissit = true


# ── Események animálása ────────────────────────────────────

func _esemeny(e: Dictionary) -> void:
	var tempo := float(Adat.beall["tempo"])
	match str(e.get("t", "")):
		"kor":
			_mutat = {}
			Hang.szol("csengo", 0.9)
			_naplo_ir(Nyelv.t("n_kor") % _jnev(int(e["felolvaso"])), Rajz.NEON_K)
			if int(e["felolvaso"]) < _pultok.size():
				_ugrik(_pultok[int(e["felolvaso"])])
			await _var(0.4 / tempo)
		"kerdes":
			_mutat = {}
			Hang.szol("kerdes")
			var s := Szabaly.kerdes_szoveg(int(e["kartya"]), int(e["k"]), Nyelv.aktualis)
			Adat.kartya_latott(int(e["kartya"]))
			_naplo_ir(Nyelv.t("n_kerdes") % [_jnev(int(e["ki"])), s], Color.WHITE)
			_kijelzo.queue_redraw()
			var tw := create_tween()
			_kijelzo.pivot_offset = _kijelzo.size / 2
			tw.tween_property(_kijelzo, "scale", Vector2(1.03, 1.03), 0.12)
			tw.tween_property(_kijelzo, "scale", Vector2.ONE, 0.18)
			await _var(0.5 / tempo)
		"tippelt":
			Hang.szol("tipp", randf_range(0.95, 1.1))
			if int(e["ki"]) < _pultok.size():
				_ugrik(_pultok[int(e["ki"])])
		"tippek":
			# a táblák egyszerre fordulnak
			var tl: Array = e["tippek"].keys().map(func(x): return int(x))
			tl.sort()
			_mutat = {"kartya": int(e["kartya"]), "opcio": int(e["opcio"]), "tippelok": tl}
			_frissit()
			Hang.szol("fordit")
			for i in _tabla_nodek:
				_tabla_nodek[i].felfordit(0.35 / tempo)
			await _var(0.18 / tempo)
			_mutat["tippek"] = e["tippek"]
			for i in _tabla_nodek:
				_tabla_nodek[i].tipp = float(e["tippek"].get(str(i), -1.0))
			await _var(0.4 / tempo)
			_naplo_ir(Nyelv.t("n_tippek"), Rajz.NEON_R)
			if randf() < 0.5:
				_gep_reagal(e["tippek"])
		"jelolt":
			Hang.szol("jelolo", randf_range(0.9, 1.1))
			if int(e["ki"]) < _pultok.size():
				_ugrik(_pultok[int(e["ki"])])
		"eredmeny":
			await _felfedes(e, tempo)
		"vege":
			pass
	if _kozep:
		_frissit()


## a nagy pillanat: jelölők a táblákra, dobpergés, a helyes válasz, pontok
func _felfedes(e: Dictionary, tempo: float) -> void:
	var tl: Array = e["tippek"].keys().map(func(x): return int(x))
	tl.sort()
	_mutat = {"kartya": int(e["kartya"]), "opcio": int(e["opcio"]), "tippelok": tl, "tippek": e["tippek"], "jelolok": {}}
	_frissit()
	# a jelölők egyenként rákerülnek
	for x in tl:
		_mutat["jelolok"][str(x)] = int(e["jelolok"][str(x)])
		var cel := int(e["jelolok"][str(x)])
		if _tabla_nodek.has(cel):
			_tabla_nodek[cel].jelolok.append(x)
			_tabla_nodek[cel].queue_redraw()
		Hang.szol("jelolo", 1.0 + randf() * 0.2)
		await _var(0.22 / tempo)
	# dobpergés és a válasz számlálva
	Hang.szol("dob")
	await _var(0.9 / tempo)
	var val := float(e["valasz"])
	var tw := create_tween()
	tw.tween_method(func(x):
		_mutat["valasz"] = Szabaly.kerekit(maxf(x, 0.1))
		_kijelzo.queue_redraw(), 0.0, val, 0.7 / tempo).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	await tw.finished
	_mutat["valasz"] = val
	_mutat["gyoztes"] = e["gyoztes"].map(func(x): return int(x))
	_frissit()
	var telitalalat := false
	for g in _mutat["gyoztes"]:
		if absf(float(e["tippek"][str(g)]) - val) < 1e-6:
			telitalalat = true
	Hang.szol("helyes")
	_naplo_ir(Nyelv.t("n_valasz") % Szabaly.szam(val, _tj()), Rajz.ARANY)
	_naplo_ir(Nyelv.t("n_nyert") % ", ".join(_mutat["gyoztes"].map(func(x): return _jnev(x))), Rajz.ZOLD)
	if telitalalat:
		_felirat(Nyelv.t("telitalalat"), Rajz.ARANY, 1.6 / tempo)
	await _var(0.5 / tempo)
	# pontok a pultokra
	var pt: Array = []
	for x in e["pont"]:
		var p := int(e["pont"][x])
		var i := int(x)
		if p > 0 and i < _pultok.size():
			_lat_pont[i] = int(_lat_pont[i]) + p
			_pont_szall(_pultok[i], p)
			pt.append("%s +%d" % [_jnev(i), p])
	if not pt.is_empty():
		Hang.szol("pont")
		_naplo_ir(Nyelv.t("n_pontok") % ", ".join(pt), Rajz.ZOLD)
	_frissit()
	if randf() < 0.4:
		_gep_gratulal(_mutat["gyoztes"])
	await _var(2.6 / tempo)
	if a["nyertes"] == "":
		_mutat = {}


func _pont_szall(p: Pult, db: int) -> void:
	var l := Label.new()
	l.text = "+%d" % db
	l.add_theme_font_override("font", Rajz.fekete_betu)
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Rajz.ZOLD)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0.15, 0.05, 0.9))
	l.position = p.position + Vector2(90, 70)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50, 1.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.tween_callback(l.queue_free)
	_ugrik(p)


func _ugrik(c: Control) -> void:
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2(1.07, 1.07), 0.1)
	tw.tween_property(c, "scale", Vector2.ONE, 0.16)


func _var(mp: float) -> void:
	await get_tree().create_timer(maxf(mp, 0.01)).timeout
	while _szunetel() and is_inside_tree():
		await get_tree().process_frame


## helyi játékban a szünetmenü tényleg megállítja a játékot (gépek, animáció, óra);
## online csak menü, a többiek nem várnak ránk
func _szunetel() -> bool:
	return is_instance_valid(_szunet_fedo) and mod == "helyi"


func _felirat(s: String, szin: Color, ido: float) -> void:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Rajz.fekete_betu)
	l.add_theme_font_size_override("font_size", 56)
	l.add_theme_color_override("font_color", szin)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0, 0.2, 0.9))
	l.size = Vector2(1280, 200)
	l.position = Vector2(0, 280)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.5, 0.5)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.chain().tween_interval(maxf(ido - 0.6, 0.2))
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	await tw.finished
	l.queue_free()


# ── Üzenetek (gyors mondatok) ─────────────────────────────

func _cset_kuld(k: int) -> void:
	var ki := nezo
	if ki < 0 and mod != "helyi":
		ki = en
	if ki < 0 and not _emberek().is_empty():
		ki = _emberek()[0]
	if ki < 0:
		return
	var cel := _cset_kinek.selected - 1
	_cset_mutat(ki, k, cel)
	if mod != "helyi":
		Halo.kuld({"t": "cset", "i": ki, "k": k, "cel": cel})


func _cset_mutat(i: int, k: int, cel: int) -> void:
	if i < 0 or not jatek_fut or i >= a["jatekosok"].size():
		return
	var s := Nyelv.t("cs%d" % k)
	if cel >= 0:
		s = _jnev(cel) + ", " + s.left(1).to_lower() + s.substr(1)
	_naplo_ir("[b]%s:[/b] „%s”" % [_jnev(i), s], Rajz.szin(i).lightened(0.3))
	Hang.szol("kattint", 1.3)
	if i < _pultok.size():
		var b := Label.new()
		b.text = s
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", Rajz.TINTA)
		b.add_theme_stylebox_override("normal", _stilus(Color.WHITE, Rajz.szin(i), 12))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 150
		var p: Pult = _pultok[i]
		b.position = p.global_position + Vector2(0, 104)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		var tw := create_tween()
		tw.tween_property(b, "position:y", b.position.y + 14, 2.4)
		tw.parallel().tween_property(b, "modulate:a", 0.0, 0.6).set_delay(1.8)
		tw.tween_callback(b.queue_free)


func _gep_beszelhet(i: int) -> bool:
	return mod != "vendeg" and i >= 0 and i < helyek.size() and helyek[i]["tipus"] == "gep"


func _cset_gep(i: int, k: int, cel: int) -> void:
	_cset_mutat(i, k, cel)
	if mod == "gazda":
		Halo.kuld({"t": "cset", "i": i, "k": k, "cel": cel})


## a felfordult táblák láttán egy gép megszólal: a legnagyobb vagy legkisebb tippre
func _gep_reagal(tippek: Dictionary) -> void:
	var gepek: Array = []
	for i in helyek.size():
		if _gep_beszelhet(i) and i != int(a["felolvaso"]):
			gepek.append(i)
	if gepek.is_empty() or tippek.size() < 2:
		return
	var ki: int = gepek[randi() % gepek.size()]
	var kulso := -1
	var nagy := randf() < 0.5
	for x in tippek:
		var i := int(x)
		if i == ki:
			continue
		if kulso < 0 or (float(tippek[x]) > float(tippek[str(kulso)])) == nagy:
			kulso = i
	if kulso >= 0:
		_cset_gep(ki, 1 if nagy else 0, kulso)


func _gep_gratulal(gyoztes: Array) -> void:
	for i in helyek.size():
		if _gep_beszelhet(i) and not i in gyoztes and not gyoztes.is_empty():
			_cset_gep(i, [4, 6][randi() % 2], int(gyoztes[0]))
			return

# ── Fő ciklus ──────────────────────────────────────────────

func _process(delta: float) -> void:
	if mod == "vendeg" and Halo.aktiv:
		_gazda_csend += delta
		if _gazda_csend > 30.0:
			_fomenu(Nyelv.t("h_gazda"))
			return
	if mod == "gazda" and Halo.aktiv:
		_el_t += delta
		if _el_t > 4.0:
			_el_t = 0.0
			Halo.kuld({"t": "el"})
			for h in helyek:
				if h["tipus"] in ["tavoli", "kiesett"]:
					var az := str(h["azon"])
					_latott_gazda[az] = float(_latott_gazda.get(az, 0.0)) + 4.0
					if h["tipus"] == "tavoli" and jatek_fut and float(_latott_gazda[az]) > 30.0:
						h["tipus"] = "kiesett"
						_naplo_ir(Nyelv.t("n_kiesett") % h["nev"], Color("ff8a6a"))
	if not jatek_fut or _kozep == null:
		return
	if _szunetel():
		return
	if a["nyertes"] == "":
		a["ido"] = float(a["ido"]) + delta
	if _anim:
		return
	if _latott < a["naplo"].size():
		_anim = true
		_frissit()
		var e: Dictionary = a["naplo"][_latott]
		_latott += 1
		await _esemeny(e)
		_anim = false
		_frissit()
		return
	if _ujra_frissit:
		_ujra_frissit = false
		_frissit()
	if a["nyertes"] != "":
		if not _vege_mutatva:
			_vege_mutatva = true
			_vege_kepernyo()
		return
	if mod == "vendeg":
		_auto_lepes(delta)
		return
	# gépi játékosok (egyenként, emberi tempóban)
	var var_ra := Szabaly.varunk(a)
	for i in var_ra:
		if _gepi(i):
			_gep_ido += delta
			var kell := (0.5 + randf() * 0.9 if str(a["fazis"]) in ["tipp", "jelol"] else 1.2) / float(Adat.beall["tempo"])
			if _gep_ido >= kell:
				_gep_ido = 0.0
				var lm := Szabaly.gep_lepes(a, i)
				_lep(i, lm)
			return
	_gep_ido = 0.0
	# több ember egy gépen: a következő embernek át kell adni a gépet
	if mod == "helyi" and _emberek().size() > 1 and _fedo == null:
		for i in var_ra:
			if _helyi_ember(i):
				if nezo != i:
					_atadas(i)
				return


func _auto_lepes(delta: float) -> void:
	if not _auto or en < 0 or not en in Szabaly.varunk(a):
		return
	_gep_ido += delta
	if _gep_ido < 0.3 or _kuldott_lepes == int(a["lepes"]):
		return
	_gep_ido = 0.0
	_kuldott_lepes = int(a["lepes"])
	_kuld_lepes(Szabaly.gep_lepes(a, en))


## eltakarja a képernyőt, amíg a következő játékos át nem veszi a gépet
func _atadas(i: int) -> void:
	nezo = -1
	_frissit()
	_fedo = ColorRect.new()
	(_fedo as ColorRect).color = Color("0d0a24")
	_fedo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fedo)
	var v := _panel(_fedo, 520)
	_cimke(v, Nyelv.t("atadas") % _jnev(i), 30, true, true)
	_cimke(v, Nyelv.t("atadas_magyaraz"), 17)
	_fedo_gomb = _gomb(v, Nyelv.t("en_vagyok") % _jnev(i), func():
		_fedo.queue_free()
		_fedo = null
		nezo = i
		Hang.szol("csengo")
		_frissit())


func _vege_kepernyo() -> void:
	var ny: Array = a.get("nyertesek", []).map(func(x): return int(x))
	var sajat: int = en if mod != "helyi" else (_emberek()[0] if _emberek().size() == 1 else -1)
	Hang.szol("gyozelem" if sajat < 0 or sajat in ny else "vereseg")
	if mod == "helyi":
		Adat.torol_mentes()
		if _emberek().size() == 1:
			Adat.meccs_vege(a, _emberek()[0])
	else:
		Adat.meccs_vege(a, en)
	await _var(1.2)
	if not jatek_fut or _kepernyo == null:
		return
	var f := ColorRect.new()
	f.color = Color(0.03, 0.02, 0.1, 0.88)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kepernyo.add_child(f)
	var v := _panel(f, 640)
	_cimke(v, Nyelv.t("vege_cim"), 40, true, true)
	var nevek: Array = ny.map(func(x): return _jnev(x))
	var gy := _cimke(v, (Nyelv.t("gyoz") % nevek[0]) if nevek.size() == 1 else (Nyelv.t("gyoz_tobb") % ", ".join(nevek)), 30, true, true)
	gy.add_theme_color_override("font_color", Rajz.ARANY)
	_cimke(v, Nyelv.t("eredmeny"), 18).add_theme_color_override("font_color", Rajz.HALVANY)
	var sorrend: Array = range(a["jatekosok"].size())
	sorrend.sort_custom(func(x, y): return int(a["jatekosok"][x]["pont"]) > int(a["jatekosok"][y]["pont"]))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 28)
	v.add_child(g)
	var hely := 0
	var elozo := -1
	for k in sorrend.size():
		var i: int = sorrend[k]
		var p := int(a["jatekosok"][i]["pont"])
		if p != elozo:
			hely = k + 1
			elozo = p
		_cimke(g, "%d." % hely, 22, false)
		var n := _cimke(g, _jnev(i), 22, false)
		n.add_theme_color_override("font_color", Rajz.szin(i).lightened(0.3))
		var pl := _cimke(g, "%d %s" % [p, Nyelv.t("pont")], 22, false)
		pl.add_theme_color_override("font_color", Rajz.ARANY)
	_cimke(v, Nyelv.t("jatekido") % _ido_szoveg(float(a["ido"])), 16)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if mod != "vendeg":
		_gomb(h, Nyelv.t("ujra"), func():
			f.queue_free()
			_indit_uj())
	_gomb(h, Nyelv.t("fomenu"), _fomenu)


func _szunet_menu() -> void:
	if is_instance_valid(_szunet_fedo):
		_szunet_zar()
		return
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.7)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	_szunet_fedo = f
	var v := _panel(f, 420)
	_cimke(v, Nyelv.t("szunet"), 30, true, true)
	_gomb(v, Nyelv.t("folytat"), _szunet_zar)
	_gomb(v, Nyelv.t("szabaly"), func():
		var r := ColorRect.new()
		r.color = Color(0, 0, 0, 0.85)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.add_child(r)
		var v2 := _panel(r, 900)
		v2.add_child(_szabaly_doboz(560))
		_gomb(v2, Nyelv.t("vissza"), func(): r.queue_free()))
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero(); Adat.ment_beall())
	var hs := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), hs)
	hs.value_changed.connect(func(x): Adat.beall["hang"] = x; Adat.ment_beall())
	_gomb(v, Nyelv.t("ment_kilep") if mod == "helyi" else Nyelv.t("kilep_jatek"), func():
		_mentes()
		_szunet_zar()
		_fomenu())


func _szunet_zar() -> void:
	if is_instance_valid(_szunet_fedo):
		_szunet_fedo.queue_free()
	_szunet_fedo = null


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and e is InputEventKey and (e as InputEventKey).keycode == KEY_ESCAPE:
		_vissza()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_vissza()


## Esc / Android vissza gomb: játékban a szünetmenü ki-be; menüben vissza a főmenübe; a főmenüben kilépés (Android)
func _vissza() -> void:
	if jatek_fut:
		_szunet_menu()
	elif not _fomenuben:
		_fomenu()
	elif OS.has_feature("mobile"):
		get_tree().quit()


# ── Napi becslés ───────────────────────────────────────────

var _napi_k: Array = []      # a mai kérdések: [[kártya, lehetőség], …]
var _napi_datum := ""


func _napi_menu() -> void:
	_napi_datum = Napi.ma()
	_napi_k = Napi.kerdesek(_napi_datum)
	if _napi_k.is_empty():
		_fomenu(Nyelv.t("adat_hiba"))
		return
	var n := Adat.napi_tippek(_napi_datum).size()
	if n >= _napi_k.size():
		_napi_eredmeny()
	else:
		_napi_kerdes(n)


func _napi_fej(v: Control, i: int) -> void:
	_cimke(v, Nyelv.t("napi"), 32, true, true)
	var al := _cimke(v, (Nyelv.t("napi_n") % [i + 1, _napi_k.size()]) + "  ·  " + _napi_datum, 16)
	al.add_theme_color_override("font_color", Rajz.HALVANY)
	_cimke(v, Szabaly.kerdes_szoveg(int(_napi_k[i][0]), int(_napi_k[i][1]), Nyelv.aktualis), 28, true, true)


func _napi_kerdes(i: int) -> void:
	var v := _panel(_uj_kepernyo(), 860)
	_napi_fej(v, i)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	_tipp_mezo = _tipp_mezo_uj(func(_t): pass)
	h.add_child(_tipp_mezo)
	var kuld := func():
		if Adat.napi_tippek(_napi_datum).size() != i:
			return   # már elküldte (dupla kattintás)
		var x := _tipp_ertek(_tipp_mezo.text)
		if is_nan(x) or x <= 0.0 or x > 1e12:
			Hang.szol("kattint", 0.6)
			return
		Hang.szol("tipp")
		Adat.napi_tipp(_napi_datum, Szabaly.kerekit(x))
		_napi_felfed(i)
	_tipp_mezo.text_submitted.connect(func(_s): kuld.call())
	var ok := _gomb(h, Nyelv.t("tipp_ok"), kuld)
	ok.custom_minimum_size = Vector2(220, 52)
	ok.add_theme_stylebox_override("normal", _stilus(Color("1f8a52"), Rajz.ZOLD, 12))
	_szambillentyuk(v)
	_tipp_elonezet = _cimke(v, " ", 16)
	_tipp_elonezet.add_theme_color_override("font_color", Rajz.ARANY)
	_cimke(v, Nyelv.t("kerekit"), 13).modulate = Color(1, 1, 1, 0.6)
	_gomb(v, Nyelv.t("fomenu"), _fomenu)
	if not OS.has_feature("mobile") and not OS.has_feature("web_android") and not OS.has_feature("web_ios"):
		_tipp_mezo.call_deferred("grab_focus")


func _napi_felfed(i: int) -> void:
	var v := _panel(_uj_kepernyo(), 860)
	_napi_fej(v, i)
	var kar := int(_napi_k[i][0])
	var op := int(_napi_k[i][1])
	var val := Szabaly.valasz(kar, op)
	var tipp := float(Adat.napi_tippek(_napi_datum)[i])
	var jel := Napi.jel(tipp, val)
	_cimke(v, Nyelv.t("valasz_cim") + ": " + Szabaly.szam(val, _tj()), 30, true, true).add_theme_color_override("font_color", Rajz.ARANY)
	_cimke(v, Nyelv.t("napi_tipped") % Szabaly.szam(tipp, _tj()), 22)
	var p := _cimke(v, (Nyelv.t("telitalalat") + "  ") if jel == "🎯" else "", 26, true, true)
	p.text += Nyelv.t("napi_pont") % Napi.pont(tipp, val)
	p.add_theme_color_override("font_color", Napi.jel_szin(jel))
	_cimke(v, Szabaly.indoklas(kar, op, Nyelv.aktualis), 15).add_theme_color_override("font_color", Rajz.HALVANY)
	Hang.szol("gyozelem" if Napi.pont(tipp, val) >= 80 else "kerdes")
	var utolso := i + 1 >= _napi_k.size()
	_gomb(v, Nyelv.t("napi_eredmeny") if utolso else Nyelv.t("kovetkezo"), func():
		if utolso:
			_napi_eredmeny()
		else:
			_napi_kerdes(i + 1))


func _napi_eredmeny() -> void:
	var tippek := Adat.napi_tippek(_napi_datum)
	var valaszok: Array = _napi_k.map(func(q): return Szabaly.valasz(int(q[0]), int(q[1])))
	var ossz := 0
	for i in _napi_k.size():
		ossz += Napi.pont(float(tippek[i]), float(valaszok[i]))
	Adat.napi_lezar(_napi_datum, ossz)
	var v := _panel(_uj_kepernyo(), 860)
	_cimke(v, Nyelv.t("napi") + "  ·  " + _napi_datum, 30, true, true)
	_cimke(v, Nyelv.t("napi_ossz") % [ossz, Napi.KERDES_DB * Napi.MAX_PONT], 34, true, true).add_theme_color_override("font_color", Rajz.ARANY)
	var sor := HBoxContainer.new()
	sor.alignment = BoxContainer.ALIGNMENT_CENTER
	sor.add_theme_constant_override("separation", 8)
	v.add_child(sor)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 18)
	for i in _napi_k.size():
		var jel := Napi.jel(float(tippek[i]), float(valaszok[i]))
		var kocka := ColorRect.new()
		kocka.custom_minimum_size = Vector2(40, 40)
		kocka.color = Napi.jel_szin(jel)
		sor.add_child(kocka)
		var kerdes := _cimke(g, Szabaly.alany_nev(int(_napi_k[i][0]), int(_napi_k[i][1]), Nyelv.aktualis), 16, false)
		kerdes.tooltip_text = Szabaly.kerdes_szoveg(int(_napi_k[i][0]), int(_napi_k[i][1]), Nyelv.aktualis)
		kerdes.mouse_filter = Control.MOUSE_FILTER_PASS
		_cimke(g, Nyelv.t("napi_tipped") % Szabaly.szam(float(tippek[i]), _tj()), 16, false)
		_cimke(g, Nyelv.t("valasz_cim") + ": " + Szabaly.szam(float(valaszok[i]), _tj()), 16, false)
		_cimke(g, Nyelv.t("napi_pont") % Napi.pont(float(tippek[i]), float(valaszok[i])), 16, false).add_theme_color_override("font_color", jel_szin_vilagos(jel))
	var gk := CenterContainer.new()
	gk.add_child(g)
	v.add_child(gk)
	var napi := Adat.napi
	_cimke(v, (Nyelv.t("napi_sorozat") % int(napi["sorozat"])) + "   ·   " + (Nyelv.t("napi_legjobb") % int(napi["legjobb"])), 20)
	_cimke(v, Nyelv.t("napi_holnap"), 15).add_theme_color_override("font_color", Rajz.HALVANY)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var masol: Button
	masol = _gomb(h, Nyelv.t("napi_masol"), func():
		DisplayServer.clipboard_set(Napi.megosztas(_napi_datum, tippek, valaszok, int(napi["sorozat"]), Nyelv.aktualis))
		masol.text = Nyelv.t("napi_masolva"))
	masol.custom_minimum_size.x = 260
	_gomb(h, Nyelv.t("fomenu"), _fomenu).custom_minimum_size.x = 200


static func jel_szin_vilagos(jel: String) -> Color:
	return Napi.jel_szin(jel).lightened(0.25)


# ── Fejlesztői segédek ─────────────────────────────────────

## 960×720-as borító a launcherbe és a honlapra
func _borito() -> void:
	get_window().size = Vector2i(960, 720)
	get_window().content_scale_size = Vector2i(960, 720)
	var k := _uj_kepernyo()
	var h := k.get_child(0) as TextureRect
	if h:
		h.modulate = Color(0.85, 0.85, 0.95)
	var cim := Label.new()
	cim.text = Nyelv.t("cim").to_upper()
	cim.add_theme_font_override("font", Rajz.fekete_betu)
	cim.add_theme_font_size_override("font_size", 104)
	cim.add_theme_color_override("font_color", Color.WHITE)
	cim.add_theme_constant_override("outline_size", 26)
	cim.add_theme_color_override("font_outline_color", Rajz.NEON_R.darkened(0.15))
	cim.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	cim.add_theme_constant_override("shadow_offset_y", 8)
	cim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cim.position = Vector2(0, 24)
	cim.size = Vector2(960, 140)
	k.add_child(cim)
	var al := Label.new()
	al.text = "Hány pizza hosszú egy kék bálna?"
	al.add_theme_font_override("font", Rajz.vastag_betu)
	al.add_theme_font_size_override("font_size", 34)
	al.add_theme_color_override("font_color", Rajz.NEON_K)
	al.add_theme_constant_override("outline_size", 10)
	al.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.2))
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.position = Vector2(0, 160)
	al.size = Vector2(960, 50)
	k.add_child(al)
	var tippek := [["38", 0], ["112", 2], ["74", 4], ["9,5", 6]]
	for n in tippek.size():
		var t := Tabla.new()
		t.index = int(tippek[n][1])
		t.nev = ""
		t.tizedes = ","
		t.tipp = float(str(tippek[n][0]).replace(",", "."))
		t.nyert = n == 2
		t.position = Vector2(120 + n * 190, 300 + (n % 2) * 26)
		t.rotation = deg_to_rad([-6, 4, -3, 7][n])
		t.scale = Vector2(1.15, 1.15)
		k.add_child(t)
	for n in 5:
		var j := Control.new()
		j.position = Vector2(150 + n * 165, 600)
		var i := n
		j.draw.connect(func(): Rajz.jelolo(j, Vector2.ZERO, 34, i))
		k.add_child(j)


## --kep=fajl.png [--asztal] [--lepes=N] [--n=fő] [--szabaly|--uj]: képernyőkép
func _kepernyokep(fajl: String, args: PackedStringArray) -> void:
	Adat.mappa = "user://proba_"
	if "--asztal" in args:
		var lepes := 40
		var db := 7
		for p in args:
			if p.begins_with("--lepes="):
				lepes = int(p.trim_prefix("--lepes="))
			if p.begins_with("--n="):
				db = int(p.trim_prefix("--n="))
		mod = "helyi"
		helyek = [{"tipus": "ember", "nev": "Anna", "azon": ""}]
		for n in db - 1:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 1], "azon": ""})
		seed(7)
		_indit_uj()
		var x := 0
		while x < lepes and a["nyertes"] == "":
			var v := Szabaly.varunk(a)
			if v.is_empty():
				break
			Szabaly.lep(a, v[0], Szabaly.gep_lepes(a, v[0]))
			x += 1
		_latott = a["naplo"].size()
		_lat_pont = a["jatekosok"].map(func(j): return int(j["pont"]))
		if "--felfed" in args:
			for k in range(a["naplo"].size() - 1, -1, -1):
				if str(a["naplo"][k]["t"]) == "eredmeny":
					var e: Dictionary = a["naplo"][k]
					var tl: Array = e["tippek"].keys().map(func(x): return int(x))
					tl.sort()
					_mutat = {"kartya": e["kartya"], "opcio": e["opcio"], "tippelok": tl, "tippek": e["tippek"],
						"jelolok": e["jelolok"], "valasz": e["valasz"], "gyoztes": e["gyoztes"].map(func(x): return int(x))}
					break
		_frissit()
	elif "--borito" in args:
		_borito()
	elif "--szabaly" in args:
		_szabaly_menu()
	elif "--uj" in args:
		_uj_jatek_menu()
	else:
		_fomenu()
	await get_tree().create_timer(3.5).timeout
	get_viewport().get_texture().get_image().save_png(fajl)
	get_tree().quit()


## --proba-helyi: két ember egy gépen + négy gép; az emberek lépéseit a felület útján teszi meg a próba
func _helyi_proba() -> void:
	Adat.mappa = "user://proba_h_"
	Adat.beall["tempo"] = 4.0
	mod = "helyi"
	helyek = [{"tipus": "ember", "nev": "Anna", "azon": ""}, {"tipus": "ember", "nev": "Bence", "azon": ""}]
	for n in 4:
		helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": ""})
	_indit_uj()
	var fedok := 0
	var t := 0.0
	var fazisok := {}
	while t < 400.0 and not _vege_mutatva:
		await get_tree().create_timer(0.12).timeout
		t += 0.12
		if _mutat.has("gyoztes") and not fazisok.has("felfed"):
			fazisok["felfed"] = true
			get_viewport().get_texture().get_image().save_png("user://proba_felfed.png")
		if _fedo != null and _fedo_gomb != null:
			fedok += 1
			_fedo_gomb.pressed.emit()
			continue
		if not _en_lepek() or _anim:
			continue
		var lm := Szabaly.gep_lepes(a, nezo)
		var fazis := str(a["fazis"])
		if not fazisok.has(fazis):
			fazisok[fazis] = true
			get_viewport().get_texture().get_image().save_png("user://proba_%s.png" % fazis)
		match str(lm.get("t", "")):
			"jelol":
				_tabla_kattint(int(lm["cel"]))
			"tipp":
				_tipp_szoveg = str(lm["v"]).replace(".", ",")
				_tipp_kuld()
			_:
				_lepes_kuld(lm)
	await get_tree().create_timer(2.5).timeout
	get_viewport().get_texture().get_image().save_png("user://proba_vege.png")
	print("[proba-helyi] vege: ", a.get("nyertes", "?"), " pontok=", a.get("jatekosok", []).map(func(j): return int(j["pont"])), " lepes=", a.get("lepes", -1),
		" atadasok=", fedok, " ido=", int(t), " fazisok=", fazisok.keys())
	get_tree().quit()


## --proba-gazda=KOD / --proba-vendeg=KOD (--jelzo=ws://127.0.0.1:27031): két példány önjáró online meccse
func _halo_proba(kod: String, gazda: bool) -> void:
	Adat.mappa = "user://proba_%s_" % ("g" if gazda else "v")
	Adat.beall["azon"] = "proba_" + ("g" if gazda else "v")
	Adat.beall["nev"] = "Gazda" if gazda else "Vendeg"
	Adat.beall["tempo"] = 3.0
	_auto = true
	if gazda:
		await _szoba_nyit(kod)
		while helyek.size() < 2 or not bool(helyek[1].get("kulcs", false)):
			await get_tree().create_timer(0.5).timeout
		for n in 4:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": "", "kulcs": true})
		_indit_uj()
	else:
		await get_tree().create_timer(2.0).timeout
		_csatlakozas(kod)
	var t := 0.0
	while t < 300.0:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		if jatek_fut and a.get("nyertes", "") != "" and not _anim and _latott >= a["naplo"].size():
			break
	print("[proba] ", "gazda" if gazda else "vendeg", " vege: ", a.get("nyertes", "?"), " lepes=", a.get("lepes", -1),
		" pontok=", a.get("jatekosok", []).map(func(j): return int(j["pont"])), " en=", en)
	get_tree().quit()

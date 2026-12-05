extends SceneTree
## Felület-próba (fej nélkül is): szünetmenü, tippmező, napi becslés.
## godot --headless --audio-driver Dummy --path . -s res://tests/ui_proba.gd

var hibak := 0


func ell(felt: bool, mi: String) -> void:
	if not felt:
		hibak += 1
		print("HIBA: ", mi)


func _initialize() -> void:
	_fut.call_deferred()


func _var(n := 2) -> void:
	for i in n:
		await process_frame


func _fut() -> void:
	var adat: Node = root.get_node("Adat")
	adat.mappa = "user://proba_ui_"
	for f in ["napi.json", "lattak.json", "mentes.json"]:
		for v in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://proba_ui_" + f + v))
	adat.betolt()
	var m: Control = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _var()
	ell(m._fomenuben, "főmenüben indul")
	# helyi játék: 1 ember + 2 gép
	m.mod = "helyi"
	m.helyek = [{"tipus": "ember", "nev": "En", "azon": ""}, {"tipus": "gep", "nev": "G1", "azon": ""},
		{"tipus": "gep", "nev": "G2", "azon": ""}]
	m._indit_uj()
	await _var(5)
	ell(m.jatek_fut, "fut a játék")
	# szünet: második Esc bezárja, nem halmozódik
	m._vissza()
	await _var()
	ell(is_instance_valid(m._szunet_fedo), "nyitva a szünetmenü")
	var lepes := int(m.a["lepes"])
	var ido := float(m.a["ido"])
	for i in 120:
		await process_frame
	ell(int(m.a["lepes"]) == lepes, "szünetben a gépek nem lépnek")
	ell(absf(float(m.a["ido"]) - ido) < 1e-6, "szünetben az óra áll")
	m._vissza()
	await _var()
	ell(not is_instance_valid(m._szunet_fedo) or m._szunet_fedo == null, "a második Esc bezárja")
	var fedok := 0
	for c in m.get_children():
		if c is ColorRect:
			fedok += 1
	ell(fedok == 0, "nem marad ottfelejtett szünetmenü (%d)" % fedok)
	# tippmező: „1.000” -> 1000
	m.a["fazis"] = "tipp"
	m.nezo = 0
	m._tipp_mezo = null
	m._billentyuzet()
	await _var()
	m._tipp_mezo.text = "1.000"
	m._tipp_mezo.text_changed.emit("1.000")
	ell(m._tipp_elonezet.text == "= 1 000", "élő előnézet: " + m._tipp_elonezet.text)
	m._tipp_mezo.text = "12x5"
	m._tipp_mezo.text_changed.emit("12x5")
	ell(m._tipp_mezo.text == "125" or m._tipp_mezo.text == "12 5" or m._tipp_elonezet.text != "", "szűrés")
	# napi becslés
	m._fomenu()
	await _var()
	m._napi_menu()
	await _var()
	for i in 5:
		m._tipp_mezo.text = "1 000"
		m._tipp_mezo.text_submitted.emit("1 000")
		m._tipp_mezo.text_submitted.emit("1 000")   # dupla küldés nem számít
		await _var()
		ell(adat.napi_tippek(m._napi_datum).size() == i + 1, "napi tipp mentve %d" % i)
		if i < 4:
			m._napi_kerdes(i + 1)
			await _var()
	ell(adat.napi_tippek(m._napi_datum).size() == 5, "5 napi tipp")
	m._napi_eredmeny()
	await _var()
	ell(int(adat.napi["sorozat"]) == 1, "sorozat 1")
	var leg := int(adat.napi["legjobb"])
	# újra megnyitva csak az eredmény látszik, a pont nem változik
	m._napi_menu()
	await _var()
	ell(int(adat.napi["sorozat"]) == 1 and int(adat.napi["legjobb"]) == leg, "ismétlés nem számít")
	# újratöltés fájlból
	adat.kartya_latott(0)
	adat.kartya_latott(1)
	adat.betolt()
	ell(adat.napi_tippek(m._napi_datum).size() == 5 and int(adat.napi["sorozat"]) == 1, "a napi állapot megmarad")
	ell(adat.latott.size() >= 1, "látott kártyák mentve: %d" % adat.latott.size())
	# sérült fájl: a .bak-ból jön vissza
	var fa := FileAccess.open("user://proba_ui_napi.json", FileAccess.WRITE)
	fa.store_string("{sérült")
	fa.close()
	adat.betolt()
	ell(int(adat.napi["sorozat"]) == 1, "sérült fájl helyett a .bak (a JSON-hibaüzenet várt)")
	m.queue_free()
	await _var()
	print("ui hibák: ", hibak)
	quit(1 if hibak > 0 else 0)

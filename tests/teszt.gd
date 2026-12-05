extends SceneTree
## Szabályteszt: godot --headless --path . -s res://tests/teszt.gd

var hibak := 0


func ell(felt: bool, mi: String) -> void:
	if not felt:
		hibak += 1
		print("HIBA: ", mi)


func _uj(n: int, mag := 1) -> Dictionary:
	var jk: Array = []
	for i in n:
		jk.append({"nev": "J%d" % i, "gep": true})
	return Szabaly.uj(jk, mag)


func _initialize() -> void:
	# kérdésadatok
	var d := Szabaly.adat()
	ell(Szabaly.kartya_db() >= 75, "legalább 75 kártya")
	var kerdes := 0
	for c in d["kartyak"]:
		ell(c["a"].size() == 8, "8 kérdés kártyánként")
		ell(d["egysegek"].has(c["e"]), "van egység")
		for k in c["a"].size():
			kerdes += 1
			ell(d["alanyok"].has(c["a"][k]), "van alany")
			var v := Szabaly.valasz(d["kartyak"].find(c), k)
			ell(v >= 1.5, "értelmes válasz (%s)" % Szabaly.kerdes_szoveg(d["kartyak"].find(c), k, "hu"))
	ell(kerdes >= 600, "legalább 600 kérdés")
	print("kérdések: ", kerdes)
	# kerekítés
	ell(Szabaly.kerekit(4.296) == 4.3, "4,296 -> 4,3")
	ell(Szabaly.kerekit(156.89) == 157.0, "156,89 -> 157")
	ell(Szabaly.szam(12345.0) == "12 345", "ezres tagolás")
	ell(Szabaly.szam(4.3) == "4,3", "tizedes vessző")
	# pontozás: a füzet példája – helyes 15; tippek 10 (felolvasó nem), 18, 28, 16
	var a := _uj(5, 3)
	a["felolvaso"] = 0
	a["fazis"] = "tipp"
	a["opcio"] = 0
	a["volt"] = [0]
	for j in a["jatekosok"]:
		j["kesz"] = false
	# a helyes választ felülírjuk egy ismert kártyával: keresünk egyet, aminek a válasza > 30
	var kartya := -1
	for ci in Szabaly.kartya_db():
		if Szabaly.valasz(ci, 0) > 30.0:
			kartya = ci
			break
	a["kartya"] = kartya
	var val := Szabaly.valasz(kartya, 0)
	Szabaly.lep(a, 1, {"t": "tipp", "v": val * 0.5})
	Szabaly.lep(a, 2, {"t": "tipp", "v": val * 1.1})    # győztes
	Szabaly.lep(a, 3, {"t": "tipp", "v": val * 2.0})
	ell(str(a["fazis"]) == "tipp", "még várunk egy tippre")
	ell(Szabaly.lep(a, 0, {"t": "tipp", "v": 5}) != "", "a felolvasó nem tippel")
	Szabaly.lep(a, 4, {"t": "tipp", "v": val * 0.2})
	ell(str(a["fazis"]) == "jelol", "jelölés jön")
	Szabaly.lep(a, 1, {"t": "jelol", "cel": 2})   # jó helyre: 1
	Szabaly.lep(a, 2, {"t": "jelol", "cel": 2})   # győztes + saját: 3
	Szabaly.lep(a, 3, {"t": "jelol", "cel": 4})   # 0
	ell(Szabaly.lep(a, 4, {"t": "jelol", "cel": 0}) != "", "a felolvasóra nem lehet jelölni")
	Szabaly.lep(a, 4, {"t": "jelol", "cel": 1})   # 0
	var p: Dictionary = a["eredmeny"]["pont"]
	ell(int(p["1"]) == 1 and int(p["2"]) == 3 and int(p["3"]) == 0 and int(p["4"]) == 0, "pontozás: %s" % str(p))
	ell(str(a["fazis"]) == "valaszt" and int(a["felolvaso"]) == 0 and int(a["kerdes_n"]) == 1, "második kérdés ugyanattól")
	ell(Szabaly.lep(a, 0, {"t": "valaszt", "k": 0}) != "", "ugyanaz a kérdés nem jöhet kétszer")
	# döntetlen tipp: mindkettő nyer
	a = _uj(4, 5)
	var f := int(a["felolvaso"])
	Szabaly.lep(a, f, {"t": "valaszt", "k": 2})
	val = Szabaly.valasz(int(a["kartya"]), 2)
	var tl := Szabaly.tippelok(a)
	Szabaly.lep(a, tl[0], {"t": "tipp", "v": val * 1.3})
	Szabaly.lep(a, tl[1], {"t": "tipp", "v": val * 1.3})
	Szabaly.lep(a, tl[2], {"t": "tipp", "v": val * 3})
	for x in tl:
		Szabaly.lep(a, x, {"t": "jelol", "cel": tl[2]})
	ell(a["eredmeny"]["gyoztes"].size() == 2, "holtverseny: ketten nyernek")
	# teljes gépi játszmák minden létszámmal
	for n in range(Szabaly.MIN_JATEKOS, Szabaly.MAX_JATEKOS + 1):
		for mag in 15:
			a = _uj(n, mag * 7 + n)
			var lep := 0
			while a["nyertes"] == "" and lep < 2000:
				var v := Szabaly.varunk(a)
				ell(not v.is_empty(), "van, aki lép")
				if v.is_empty():
					break
				var i: int = v[0]
				var h := Szabaly.lep(a, i, Szabaly.gep_lepes(a, i))
				ell(h == "", "gépi lépés hiba: " + h)
				lep += 1
			ell(a["nyertes"] != "", "a játszma véget ér (%d fő)" % n)
			var kerdesek := 0
			for e in a["naplo"]:
				if str(e["t"]) == "eredmeny":
					kerdesek += 1
					var ossz := 0
					for k in e["pont"]:
						ell(int(e["pont"][k]) <= 3, "legfeljebb 3 pont kérdésenként")
			ell(kerdesek == n * (2 if n <= 5 else 1) * 2, "kérdések száma %d fő: %d" % [n, kerdesek])
			# JSON-on át is ugyanaz marad
			var b: Dictionary = Szabaly.normalizal(JSON.parse_string(JSON.stringify(a)))
			ell(b["nyertes"] == a["nyertes"], "JSON-kör")
	_szam_teszt()
	_pakli_teszt()
	_napi_teszt()
	print("hibák: ", hibak)
	quit(1 if hibak > 0 else 0)


func _beolvas(s: String, vart: float, tiz := ",") -> void:
	var v := Szabaly.szam_beolvas(s, tiz)
	if is_nan(vart):
		ell(is_nan(v), "„%s” érvénytelen kell legyen, de %s lett" % [s, v])
	else:
		ell(not is_nan(v) and absf(v - vart) < 1e-9, "„%s” -> %s (vártuk: %s)" % [s, v, vart])


func _szam_teszt() -> void:
	# magyar (tizedesvessző)
	_beolvas("1.000", 1000.0)
	_beolvas("1 000", 1000.0)
	_beolvas("1 000", 1000.0)
	_beolvas("1 000", 1000.0)
	_beolvas("12,5", 12.5)
	_beolvas("1.234.567", 1234567.0)
	_beolvas("1 234 567", 1234567.0)
	_beolvas("0,001", 0.001)
	_beolvas("1.5", 1.5)
	_beolvas("4,3", 4.3)
	_beolvas("1.234,5", 1234.5)
	_beolvas("1 000,25", 1000.25)
	_beolvas("12345", 12345.0)
	_beolvas("  42  ", 42.0)
	_beolvas(",5", 0.5)
	_beolvas("12,", 12.0)
	_beolvas("0.001", 0.001)       # „0.” nem lehet ezres csoport eleje
	_beolvas("1000.5", 1000.5)     # négyjegyű eleje: tizedespont
	_beolvas("1,234,567", 1234567.0)
	_beolvas("1,000", 1.0)         # magyarul a vessző tizedesjel
	_beolvas("1 000.5", 1000.5)
	_beolvas("", NAN)
	_beolvas("abc", NAN)
	_beolvas("-5", NAN)
	_beolvas("1.234.56", NAN)
	_beolvas("12 5", NAN)
	_beolvas("1,2,3", NAN)
	_beolvas("1,5,000", NAN)
	_beolvas("1.000,5.5", NAN)
	_beolvas("1,5.000", NAN)
	# angol (tizedespont)
	_beolvas("1,000", 1000.0, ".")
	_beolvas("1.5", 1.5, ".")
	_beolvas("12,5", 12.5, ".")
	_beolvas("1,234,567.25", 1234567.25, ".")
	_beolvas("1 000", 1000.0, ".")
	# a kijelzés oda-vissza
	for x in [1.5, 4.3, 12.0, 999.0, 1000.0, 12345.0, 1234567.0]:
		_beolvas(Szabaly.szam(x), x)


func _pakli_teszt() -> void:
	var db := Szabaly.kartya_db()
	# az azonosítók egyediek és állandók
	var azon := {}
	for k in db:
		azon[Szabaly.kartya_azon(k)] = true
	ell(azon.size() == db, "egyedi kártya-azonosítók")
	ell(Szabaly.kartya_azon(3) == Szabaly.kartya_azon(3), "állandó azonosító")
	# a látott kártyák a pakli aljára kerülnek, a többi sorrendje megmarad
	var latott: Array = []
	for k in range(0, db, 2):
		latott.append(Szabaly.kartya_azon(k))
	var p: Array = range(db)
	var r := Szabaly.pakli_rendez(p, latott)
	ell(r.size() == db, "a pakli mérete nem változik")
	var fele := db - latott.size()
	var jo := true
	for x in range(r.size() - fele, r.size()):
		if int(r[x]) % 2 == 0:
			jo = false
	ell(jo, "a pakli tetején csak nem látott kártyák")
	# egy új játék az első kártyákat a nem látottak közül osztja
	for mag in 10:
		var a := Szabaly.uj([{"nev": "A", "gep": true}, {"nev": "B", "gep": true}, {"nev": "C", "gep": true}], mag, latott)
		ell(not Szabaly.kartya_azon(int(a["kartya"])) in latott, "nem látott kártya jön (mag %d)" % mag)
		var maradt: Array = a["pakli"].slice(a["pakli"].size() - 5)
		for k in maradt:
			ell(not Szabaly.kartya_azon(int(k)) in latott, "a következő kártyák sem látottak")
		# ugyanazzal a maggal ugyanaz a játék
		var b := Szabaly.uj([{"nev": "A", "gep": true}, {"nev": "B", "gep": true}, {"nev": "C", "gep": true}], mag, latott)
		ell(a["pakli"] == b["pakli"] and a["kartya"] == b["kartya"], "determinisztikus osztás")
	# ha minden kártya látott, a pakli egyszerűen megkeverve marad
	var mind: Array = []
	for k in db:
		mind.append(Szabaly.kartya_azon(k))
	ell(Szabaly.pakli_rendez(p, mind) == p, "mind látott: változatlan sorrend")
	# mentés-ellenőrzés
	var a2 := _uj(4, 9)
	ell(Szabaly.ervenyes(JSON.parse_string(JSON.stringify(a2))), "ép mentés érvényes")
	var rossz: Dictionary = JSON.parse_string(JSON.stringify(a2))
	rossz["jatekosok"] = "x"
	ell(not Szabaly.ervenyes(rossz), "sérült mentés érvénytelen")
	rossz = JSON.parse_string(JSON.stringify(a2))
	rossz["kartya"] = 99999
	ell(not Szabaly.ervenyes(rossz), "nem létező kártya érvénytelen")


func _napi_teszt() -> void:
	var k1 := Napi.kerdesek("2026-12-05")
	var k2 := Napi.kerdesek("2026-12-05")
	var k3 := Napi.kerdesek("2026-12-06")
	ell(k1.size() == Napi.KERDES_DB, "5 napi kérdés")
	ell(k1 == k2, "ugyanazon a napon ugyanazok a kérdések")
	ell(k1 != k3, "másnap mások a kérdések")
	ell(Napi.mag("2026-12-05") == Napi.mag("2026-12-05") and Napi.mag("2026-12-05") != Napi.mag("2026-12-06"), "a mag a dátumból")
	# rögzített érték: platformtól független-e a mag (ha ez megváltozik, mindenkinek mások a napi kérdései)
	ell(Napi.mag("2026-12-05") == 667279001, "a mag értéke állandó: %d" % Napi.mag("2026-12-05"))
	var kartyak := {}
	for q in k1:
		kartyak[q[0]] = true
		ell(int(q[1]) >= 0 and int(q[1]) < 8, "érvényes lehetőség")
	ell(kartyak.size() == Napi.KERDES_DB, "különböző kártyák")
	# egy év alatt sem esik ki semmi
	var nap0 := Napi.nap_sorszam("2026-01-01")
	ell(Napi.nap_sorszam("2026-01-02") == nap0 + 1, "napsorszám")
	ell(Napi.nap_sorszam("2026-03-01") - Napi.nap_sorszam("2026-02-28") == 1, "hónapváltás")
	# pontozás
	ell(Napi.pont(10.0, 10.0) == 100, "telitalálat 100")
	ell(Napi.pont(100.0, 10.0) == 0 and Napi.pont(1.0, 10.0) == 0, "tízszeres tévedés 0")
	ell(Napi.pont(20.0, 10.0) == Napi.pont(5.0, 10.0), "alá és fölé ugyanannyi")
	ell(Napi.pont(11.0, 10.0) > Napi.pont(15.0, 10.0), "közelebb több pont")
	ell(Napi.pont(10.6, 10.0) < 100 and Napi.pont(10.4, 10.0) == 100, "a kerekített tipp számít")
	ell(Napi.jel(10.0, 10.0) == "🎯" and Napi.jel(10.5, 10.0) == "🟩" and Napi.jel(14.0, 10.0) == "🟨"
		and Napi.jel(5.0, 10.0) == "🟧" and Napi.jel(31.0, 10.0) == "🟥", "jelek")
	# megosztás: nincs benne a válasz
	var m := Napi.megosztas("2026-12-05", [12.0, 3.4, 100.0, 7.0, 55.0], [12.0, 4.1, 250.0, 7.5, 9999.0], 3, "hu")
	ell(m.contains("2026-12-05") and m.contains("🎯") and m.contains("🔥 3"), "megosztás: " + m)
	ell(not m.contains("9999") and not m.contains("250"), "a megosztás nem árulja el a választ")
	# sorozat és legjobb
	var all := {"utolso_nap": -10, "sorozat": 0, "legjobb": 0}
	all = Napi.lezar(all, 100, 300)
	ell(int(all["sorozat"]) == 1 and int(all["legjobb"]) == 300, "első nap")
	all = Napi.lezar(all, 100, 450)
	ell(int(all["sorozat"]) == 1 and int(all["legjobb"]) == 300, "ugyanaz a nap kétszer nem számít")
	all = Napi.lezar(all, 101, 200)
	ell(int(all["sorozat"]) == 2 and int(all["legjobb"]) == 300, "egymást követő napok")
	all = Napi.lezar(all, 105, 400)
	ell(int(all["sorozat"]) == 1 and int(all["legjobb"]) == 400, "kihagyott nap: újrakezdődik")

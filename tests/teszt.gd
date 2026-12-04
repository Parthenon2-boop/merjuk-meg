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
	print("hibák: ", hibak)
	quit(1 if hibak > 0 else 0)

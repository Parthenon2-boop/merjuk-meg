class_name Szabaly
extends RefCounted
## A Mérjük Meg! szabályai és a gépi játékos. Az állapot egy JSON-ba írható szótár (mentés, online).
##
## Menet: a soros felolvasó egy kártya 8 kérdéséből választ egyet; a többiek titokban tippelnek,
## a tippek egyszerre fordulnak fel; mindenki (a felolvasón kívül) a jelölőjét arra a tippre teszi,
## amelyik szerinte a legközelebb van – a sajátjára is tehet; végül kiderül a helyes válasz.
## Pontok kérdésenként (legfeljebb 3): 1 a legközelebbi tippnek, 1 annak, aki a jelölőjét a győztes
## tippre tette, +1 bónusz, ha a győztes a saját tippjére tette. Felolvasónként 2 kérdés (ugyanaz a kártya).
## 3–5 játékosnál mindenki kétszer felolvasó, 6–8-nál egyszer.

const MIN_JATEKOS := 3
const MAX_JATEKOS := 8
const KERDES_FORDULONKENT := 2

static var _adat: Dictionary = {}


static func adat() -> Dictionary:
	if _adat.is_empty():
		var s := FileAccess.get_file_as_string("res://adat/kerdesek.json")
		var d: Variant = JSON.parse_string(s)
		_adat = d if d is Dictionary else {"egysegek": {}, "alanyok": {}, "kartyak": []}
	return _adat


static func kartya_db() -> int:
	return adat()["kartyak"].size()


## igaz, ha a kérdésfájl hiányzik vagy hibás (ilyenkor nem indulhat játék)
static func adat_hiba() -> bool:
	return kartya_db() == 0


## a kártya állandó azonosítója: a tartalmából (egység, dimenzió, alanyok) képzett ellenőrzőösszeg,
## így a kérdésfájl újragenerálása után is ugyanaz marad, ha a kártya nem változott
static func kartya_azon(k: int) -> String:
	var c: Dictionary = adat()["kartyak"][k]
	var a: Array = c["a"]
	return ("%s|%s|%s" % [c["e"], c["d"], ",".join(a.map(func(x): return str(x)))]).md5_text().left(12)


## a megkevert pakli átrendezése: a még nem látott kártyák kerülnek a pakli tetejére (a végére,
## mert onnan húzunk), a már látottak alulra; a keverés sorrendje mindkét csoporton belül megmarad
static func pakli_rendez(pakli: Array, latott: Array) -> Array:
	var regi: Array = []
	var uj_k: Array = []
	for k in pakli:
		if kartya_azon(int(k)) in latott:
			regi.append(k)
		else:
			uj_k.append(k)
	return regi + uj_k


# ── Véletlen (saját, hogy online és mentésből is ugyanúgy menjen) ────

static func _rnd(a: Dictionary) -> float:
	var x := int(a["rng"])
	x = (x * 1103515245 + 12345) % 2147483648
	a["rng"] = x
	return float(x) / 2147483648.0


static func _rnd_int(a: Dictionary, n: int) -> int:
	return mini(int(_rnd(a) * n), n - 1)


## normális eloszlású véletlen (Box–Muller)
static func _gauss(a: Dictionary) -> float:
	var u := maxf(_rnd(a), 1e-9)
	var v := _rnd(a)
	return sqrt(-2.0 * log(u)) * cos(TAU * v)


# ── Számok ─────────────────────────────────────────────────

## a szabály szerinti kerekítés: 10 alatt egy tizedesre, fölötte egész számra
static func kerekit(x: float) -> float:
	if x < 10.0:
		return maxf(snappedf(x, 0.1), 0.1)
	return roundf(x)


## a helyes válasz egy kártya egy lehetőségére
static func valasz(kartya: int, opcio: int) -> float:
	var c: Dictionary = adat()["kartyak"][kartya]
	var e: Dictionary = adat()["egysegek"][c["e"]]
	var al: Dictionary = adat()["alanyok"][c["a"][opcio]]
	return kerekit(float(al["dim"][c["d"]]) / float(e["dim"][c["d"]]))


## kijelzéshez: 12 345 / 4,3
static func szam(x: float, tizedes_jel := ",") -> String:
	if x < 10.0:
		var s := "%.1f" % x
		return s.replace(".", tizedes_jel)
	var n := int(roundf(x))
	var t := str(n)
	var ki := ""
	while t.length() > 3:
		ki = " " + t.right(3) + ki
		t = t.left(t.length() - 3)
	return t + ki


## a beírt tipp értelmezése (tizedes: "," magyarul, "." angolul). NAN, ha nem értelmezhető.
## Szóköz (és keskeny/nem törő szóköz) mindig ezres tagoló; a másik írásjel („.” magyarul) is az,
## ha pontosan három számjegy követi – így „1.000” = 1000, „1.234.567” = 1234567, de „1.5” = 1,5.
## Ha a tizedesjel többször szerepel (pl. „1,234,567”) és minden csoport háromjegyű, ezres tagolás.
## Negatív szám nincs (minden válasz pozitív), ezért a mínuszjel érvénytelen.
static func szam_beolvas(s: String, tizedes := ",") -> float:
	var ezres := "." if tizedes == "," else ","
	var csop: Array = [""]
	var jel: Array = []
	for ch in s.strip_edges():
		if ch >= "0" and ch <= "9":
			csop[-1] += ch
		elif ch in [" ", " ", " ", " "]:
			if not jel.is_empty() and jel[-1] == " " and csop[-1] == "":
				continue   # több szóköz egymás után = egy
			jel.append(" ")
			csop.append("")
		elif ch == "." or ch == ",":
			jel.append(ch)
			csop.append("")
		else:
			return NAN
	# gépelés közben: a végén álló írásjelet nem vesszük figyelembe („12,” = 12)
	if not jel.is_empty() and csop[-1] == "":
		jel.pop_back()
		csop.pop_back()
	# az elején álló tizedesjel: „,5” = 0,5
	if not jel.is_empty() and csop[0] == "" and jel.size() == 1 and jel[0] != " ":
		csop[0] = "0"
	for c in csop:
		if c == "":
			return NAN
	var n_tiz := jel.count(tizedes)
	var n_ez := jel.count(ezres)
	var tiz := -1   # a tizedesjel helye a jel tömbben
	if n_tiz == 1:
		tiz = jel.find(tizedes)
	elif n_tiz > 1:
		if n_ez > 0:
			return NAN
	elif n_ez == 1:
		var k := jel.find(ezres)
		if not _ezres_csoport(csop, k):
			tiz = k   # pl. „1.5”, „0.001”, „1000.25”: ez inkább tizedesjel
	# a tizedesjel csak az utolsó lehet; előtte minden jel ezres tagoló
	if tiz >= 0 and tiz != jel.size() - 1:
		return NAN
	var vege := jel.size() if tiz < 0 else tiz
	for k in vege:
		if not _ezres_csoport(csop, k):
			return NAN
	var egesz := "".join(csop.slice(0, vege + 1))
	var tort: String = csop[tiz + 1] if tiz >= 0 else ""
	return (egesz + "." + tort).to_float() if tort != "" else egesz.to_float()


## igaz, ha a k-adik jel után pontosan három számjegy jön, és az első csoport 1–3 jegyű, nem „0”
static func _ezres_csoport(csop: Array, k: int) -> bool:
	var elso: String = csop[0]
	return str(csop[k + 1]).length() == 3 and elso.length() <= 3 and not elso.begins_with("0")


# ── Új játék ───────────────────────────────────────────────

## jatekosok: [{nev, gep}]; latott: a már lejátszott kártyák azonosítói (ezek kerülnek a pakli aljára)
static func uj(jatekosok: Array, mag: int, latott: Array = []) -> Dictionary:
	var n := jatekosok.size()
	var a := {
		"jatekosok": [], "fazis": "valaszt", "felolvaso": 0, "kor": 0, "korok": n * (2 if n <= 5 else 1),
		"kerdes_n": 0, "kartya": -1, "opcio": -1, "volt": [], "pakli": [], "rng": absi(mag) % 2147483647 + 1,
		"naplo": [], "lepes": 0, "ido": 0.0, "nyertes": "", "nyertesek": [], "eredmeny": {},
	}
	for j in jatekosok:
		a["jatekosok"].append({"nev": str(j["nev"]), "gep": bool(j.get("gep", false)), "pont": 0,
			"tipp": -1.0, "jelolo": -1, "kesz": false, "ugyes": 0.0})
	for j in a["jatekosok"]:
		# gépi játékosok: ki jobban, ki rosszabbul becsül (a hiba szórása, természetes logaritmusban)
		j["ugyes"] = 0.45 + _rnd(a) * 0.55
	var p: Array = range(kartya_db())
	for i in range(p.size() - 1, 0, -1):
		var k := _rnd_int(a, i + 1)
		var t: int = p[i]
		p[i] = p[k]
		p[k] = t
	a["pakli"] = pakli_rendez(p, latott) if not latott.is_empty() else p
	a["felolvaso"] = _rnd_int(a, n)
	_uj_kartya(a)
	a["naplo"].append({"t": "kor", "felolvaso": a["felolvaso"], "kor": 1})
	return a


## ha mentésből vagy hálózatról jön: a JSON a számokat lebegőpontosra alakítja
static func normalizal(a: Dictionary) -> Dictionary:
	for k in ["felolvaso", "kor", "korok", "kerdes_n", "kartya", "opcio", "rng", "lepes"]:
		a[k] = int(a[k])
	a["volt"] = a["volt"].map(func(x): return int(x))
	a["pakli"] = a["pakli"].map(func(x): return int(x))
	for j in a["jatekosok"]:
		j["pont"] = int(j["pont"])
		j["jelolo"] = int(j["jelolo"])
		j["tipp"] = float(j["tipp"])
	return a


## egy (mentésből betöltött) állapot épnek látszik-e: megvannak a kulcsok, jó típusokkal
static func ervenyes(a: Dictionary) -> bool:
	for k in ["felolvaso", "kor", "korok", "kerdes_n", "kartya", "opcio", "rng", "lepes", "ido"]:
		if not typeof(a.get(k)) in [TYPE_FLOAT, TYPE_INT]:
			return false
	for k in ["volt", "pakli", "naplo", "jatekosok"]:
		if not a.get(k) is Array:
			return false
	if not (a.get("fazis") is String and a.get("nyertes") is String):
		return false
	var n: int = a["jatekosok"].size()
	if n < MIN_JATEKOS or n > MAX_JATEKOS or int(a["felolvaso"]) < 0 or int(a["felolvaso"]) >= n:
		return false
	if int(a["kartya"]) < 0 or int(a["kartya"]) >= kartya_db():
		return false
	for k in a["pakli"]:
		if not typeof(k) in [TYPE_FLOAT, TYPE_INT] or int(k) < 0 or int(k) >= kartya_db():
			return false
	for j in a["jatekosok"]:
		if not j is Dictionary:
			return false
		for k in ["pont", "jelolo", "tipp", "ugyes"]:
			if not typeof(j.get(k)) in [TYPE_FLOAT, TYPE_INT]:
				return false
		if not (j.get("nev") is String and j.get("gep") is bool and j.get("kesz") is bool):
			return false
	return true


static func _uj_kartya(a: Dictionary) -> void:
	if a["pakli"].is_empty():
		var p: Array = range(kartya_db())
		a["pakli"] = p
	if a["pakli"].is_empty():
		a["kartya"] = -1   # nincs kérdés (hibás kérdésfájl): a hívó az adat_hiba()-val ellenőrizze
		return
	a["kartya"] = a["pakli"].pop_back()
	a["volt"] = []
	a["opcio"] = -1


# ── Kérdezés ───────────────────────────────────────────────

## kik lépnek most (egyszerre többen is: tippelés, jelölés)
static func varunk(a: Dictionary) -> Array:
	if a["nyertes"] != "":
		return []
	match str(a["fazis"]):
		"valaszt":
			return [int(a["felolvaso"])]
		"tipp", "jelol":
			var r: Array = []
			for i in a["jatekosok"].size():
				if i != int(a["felolvaso"]) and not a["jatekosok"][i]["kesz"]:
					r.append(i)
			return r
	return []


static func tippelok(a: Dictionary) -> Array:
	var r: Array = []
	for i in a["jatekosok"].size():
		if i != int(a["felolvaso"]):
			r.append(i)
	return r


## egy lépés; "" ha rendben, különben a hiba oka
static func lep(a: Dictionary, i: int, m: Dictionary) -> String:
	if a["nyertes"] != "":
		return "vege"
	if not i in varunk(a):
		return "nem_te"
	var t := str(m.get("t", ""))
	match str(a["fazis"]):
		"valaszt":
			if t != "valaszt":
				return "rossz"
			var k := int(m.get("k", -1))
			var c: Dictionary = adat()["kartyak"][int(a["kartya"])]
			if k < 0 or k >= c["a"].size() or k in a["volt"]:
				return "rossz"
			a["opcio"] = k
			a["volt"].append(k)
			a["fazis"] = "tipp"
			for j in a["jatekosok"]:
				j["tipp"] = -1.0
				j["jelolo"] = -1
				j["kesz"] = false
			a["naplo"].append({"t": "kerdes", "ki": i, "kartya": a["kartya"], "k": k, "n": int(a["kerdes_n"]) + 1})
		"tipp":
			if t != "tipp":
				return "rossz"
			var v := float(m.get("v", -1.0))
			if is_nan(v) or v <= 0.0 or v > 1e12:
				return "rossz"
			var j: Dictionary = a["jatekosok"][i]
			j["tipp"] = kerekit(v)
			j["kesz"] = true
			a["naplo"].append({"t": "tippelt", "ki": i})
			if varunk(a).is_empty():
				var tippek := {}
				for x in tippelok(a):
					tippek[str(x)] = a["jatekosok"][x]["tipp"]
					a["jatekosok"][x]["kesz"] = false
				a["fazis"] = "jelol"
				a["naplo"].append({"t": "tippek", "tippek": tippek, "kartya": a["kartya"], "opcio": a["opcio"]})
		"jelol":
			if t != "jelol":
				return "rossz"
			var cel := int(m.get("cel", -1))
			if not cel in tippelok(a):
				return "rossz"
			a["jatekosok"][i]["jelolo"] = cel
			a["jatekosok"][i]["kesz"] = true
			a["naplo"].append({"t": "jelolt", "ki": i})
			if varunk(a).is_empty():
				_kiertekel(a)
		_:
			return "rossz"
	a["lepes"] = int(a["lepes"]) + 1
	return ""


static func _kiertekel(a: Dictionary) -> void:
	var val := valasz(int(a["kartya"]), int(a["opcio"]))
	var tl := tippelok(a)
	var legjobb := INF
	for x in tl:
		legjobb = minf(legjobb, absf(float(a["jatekosok"][x]["tipp"]) - val))
	var gyoztes: Array = []
	for x in tl:
		if absf(float(a["jatekosok"][x]["tipp"]) - val) <= legjobb + 1e-6:
			gyoztes.append(x)
	var pont := {}
	var tippek := {}
	var jelolok := {}
	for x in tl:
		var j: Dictionary = a["jatekosok"][x]
		tippek[str(x)] = j["tipp"]
		jelolok[str(x)] = j["jelolo"]
		var p := 0
		if x in gyoztes:
			p += 1
		if int(j["jelolo"]) in gyoztes:
			p += 1
			if x in gyoztes and int(j["jelolo"]) == x:
				p += 1   # bónusz: a saját (győztes) tippjére tette
		pont[str(x)] = p
		j["pont"] = int(j["pont"]) + p
	a["eredmeny"] = {"valasz": val, "tippek": tippek, "jelolok": jelolok, "pont": pont, "gyoztes": gyoztes,
		"kartya": a["kartya"], "opcio": a["opcio"]}
	a["naplo"].append({"t": "eredmeny", "valasz": val, "tippek": tippek, "jelolok": jelolok, "pont": pont,
		"gyoztes": gyoztes, "kartya": a["kartya"], "opcio": a["opcio"]})
	for j in a["jatekosok"]:
		j["kesz"] = false
	# következő kérdés: ugyanaz a felolvasó a kártya egy másik kérdésével, vagy jön a következő
	a["kerdes_n"] = int(a["kerdes_n"]) + 1
	if int(a["kerdes_n"]) < KERDES_FORDULONKENT:
		a["fazis"] = "valaszt"
		a["opcio"] = -1
		return
	a["kerdes_n"] = 0
	a["kor"] = int(a["kor"]) + 1
	if int(a["kor"]) >= int(a["korok"]):
		var max_p := -1
		for j in a["jatekosok"]:
			max_p = maxi(max_p, int(j["pont"]))
		var ny: Array = []
		for x in a["jatekosok"].size():
			if int(a["jatekosok"][x]["pont"]) == max_p:
				ny.append(x)
		a["nyertesek"] = ny
		a["nyertes"] = ",".join(ny.map(func(x): return str(x)))
		a["fazis"] = "vege"
		a["naplo"].append({"t": "vege", "nyertesek": ny})
		return
	a["felolvaso"] = (int(a["felolvaso"]) + 1) % a["jatekosok"].size()
	a["fazis"] = "valaszt"
	_uj_kartya(a)
	a["naplo"].append({"t": "kor", "felolvaso": a["felolvaso"], "kor": int(a["kor"]) + 1})


# ── Szövegek ───────────────────────────────────────────────

const DIM_HU := {"m": "magas", "h": "hosszú", "s": "nehéz"}
const DIM_EN := {"m": "tall", "h": "long", "s": "heavy"}


## a kártya fejléce: „Hány tégla nehéz…”
static func kartya_fej(kartya: int, nyelv: String) -> String:
	var c: Dictionary = adat()["kartyak"][kartya]
	var e: Dictionary = adat()["egysegek"][c["e"]]
	if nyelv == "hu":
		return "Hány %s %s…" % [e["hu"], DIM_HU[c["d"]]]
	return "How many %s %s is…" % [e["en"], DIM_EN[c["d"]]]


static func alany_nev(kartya: int, opcio: int, nyelv: String) -> String:
	var c: Dictionary = adat()["kartyak"][kartya]
	return str(adat()["alanyok"][c["a"][opcio]]["hu" if nyelv == "hu" else "en"])


static func kerdes_szoveg(kartya: int, opcio: int, nyelv: String) -> String:
	var c: Dictionary = adat()["kartyak"][kartya]
	var e: Dictionary = adat()["egysegek"][c["e"]]
	var al: Dictionary = adat()["alanyok"][c["a"][opcio]]
	if nyelv == "hu":
		return "Hány %s %s %s?" % [e["hu"], DIM_HU[c["d"]], al["hu"]]
	return "How many %s %s is %s?" % [e["en"], DIM_EN[c["d"]], al["en"]]


## mértékegységgel: 5 m, 19 cm, 6 t, 58 g
static func mennyiseg(x: float, d: String, tj := ",") -> String:
	if d == "s":
		if x >= 1000.0:
			return _szep(x / 1000.0, tj) + " t"
		if x >= 1.0:
			return _szep(x, tj) + " kg"
		if x >= 0.001:
			return _szep(x * 1000.0, tj) + " g"
		return _szep(x * 1e6, tj) + " mg"
	if x >= 1000.0:
		return _szep(x / 1000.0, tj) + " km"
	if x >= 1.0:
		return _szep(x, tj) + " m"
	if x >= 0.01:
		return _szep(x * 100.0, tj) + " cm"
	return _szep(x * 1000.0, tj) + " mm"


static func _szep(x: float, tj: String) -> String:
	if x >= 100.0:
		return szam(roundf(x), tj)
	if absf(x - roundf(x)) < 0.05:
		return str(int(roundf(x)))
	var s := ("%.2f" % x) if x < 1.0 else ("%.1f" % x)
	s = s.rstrip("0").rstrip(".")
	return s.replace(".", tj)


## a felfedéskor: „egy zsiráf ≈ 5 m (kifejlett hím) · egy tégla ≈ 6,5 cm”
static func indoklas(kartya: int, opcio: int, nyelv: String) -> String:
	var c: Dictionary = adat()["kartyak"][kartya]
	var e: Dictionary = adat()["egysegek"][c["e"]]
	var al: Dictionary = adat()["alanyok"][c["a"][opcio]]
	var d: String = c["d"]
	var tj := "," if nyelv == "hu" else "."
	var mk := "mhu" if nyelv == "hu" else "men"
	var s1 := "%s ≈ %s" % [al["hu" if nyelv == "hu" else "en"], mennyiseg(float(al["dim"][d]), d, tj)]
	if str(al[mk]) != "":
		s1 += " (%s)" % al[mk]
	var en_nev: String = e["hu"] if nyelv == "hu" else e["en"]
	var s2 := "%s ≈ %s" % [("egy " + en_nev) if nyelv == "hu" else ("1 × " + en_nev), mennyiseg(float(e["dim"][d]), d, tj)]
	if str(e[mk]) != "":
		s2 += " (%s)" % e[mk]
	return s1 + "  ·  " + s2


# ── Gépi játékos ───────────────────────────────────────────

static func gep_lepes(a: Dictionary, i: int) -> Dictionary:
	var j: Dictionary = a["jatekosok"][i]
	match str(a["fazis"]):
		"valaszt":
			var c: Dictionary = adat()["kartyak"][int(a["kartya"])]
			var sz: Array = []
			for k in c["a"].size():
				if not k in a["volt"]:
					sz.append(k)
			return {"t": "valaszt", "k": sz[_rnd_int(a, sz.size())]}
		"tipp":
			var val := valasz(int(a["kartya"]), int(a["opcio"]))
			var v := val * exp(_gauss(a) * float(j["ugyes"]))
			return {"t": "tipp", "v": kerekit(maxf(v, 0.1))}
		"jelol":
			# a saját (újragondolt) becsléséhez legközelebbi tipp – logaritmikusan mérve
			var val := valasz(int(a["kartya"]), int(a["opcio"]))
			var hit := val * exp(_gauss(a) * float(j["ugyes"]) * 0.8)
			var legjobb := -1
			var legk := INF
			for x in tippelok(a):
				var t := float(a["jatekosok"][x]["tipp"])
				var dd := absf(log(maxf(t, 0.01)) - log(maxf(hit, 0.01)))
				if x == i:
					dd *= 0.9   # a sajátjában kicsit jobban bízik
				if dd < legk:
					legk = dd
					legjobb = x
			return {"t": "jelol", "cel": legjobb}
	return {}

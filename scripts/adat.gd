extends Node
## Beállítások, statisztika és mentés (user://).

var mappa := "user://"
var beall := {"nev": "", "nyelv": "", "zene": 0.45, "hang": 0.8, "teljes": false,
	"azon": "", "tempo": 1.0}
var stat := {}
var latott: Array = []         # a már lejátszott kártyák azonosítói (Szabaly.kartya_azon)
var napi := {}
const NAPI_ALAP := {"nap": "", "tippek": [], "utolso_nap": -10, "sorozat": 0, "legjobb": 0}
const STAT_ALAP := {"jatszott": 0, "nyert": 0, "pont": 0, "legjobb": 0, "gyoztes": 0, "telitalalat": 0,
	"jelolo": 0, "ido": 0.0}


func _ready() -> void:
	betolt()


func betolt() -> void:
	var b := _olvas("beallitas.json")
	for k in beall:
		if b.has(k) and (typeof(b[k]) == typeof(beall[k]) or (typeof(beall[k]) != TYPE_STRING and typeof(b[k]) == TYPE_FLOAT)):
			beall[k] = type_convert(b[k], typeof(beall[k]))
	beall["tempo"] = clampf(float(beall["tempo"]), 0.25, 4.0)
	beall["zene"] = clampf(float(beall["zene"]), 0.0, 1.0)
	beall["hang"] = clampf(float(beall["hang"]), 0.0, 1.0)
	if not beall["nyelv"] in Nyelv.NYELVEK:
		beall["nyelv"] = ""
	if beall["nyelv"] == "":
		var n := OS.get_locale_language()
		beall["nyelv"] = n if n in Nyelv.NYELVEK else "en"
	if beall["azon"] == "":
		beall["azon"] = "%08x%08x" % [randi(), randi()]
		ment_beall()
	Nyelv.aktualis = beall["nyelv"]
	stat = STAT_ALAP.duplicate()
	var s := _olvas("statisztika.json")
	for k in stat:
		if s.has(k) and typeof(s[k]) in [TYPE_FLOAT, TYPE_INT] and float(s[k]) >= 0.0:
			stat[k] = float(s[k])
	var l := _olvas("lattak.json")
	latott = []
	if l.get("kartyak") is Array:
		for x in l["kartyak"]:
			if x is String:
				latott.append(x)
	napi = NAPI_ALAP.duplicate(true)
	var n := _olvas("napi.json")
	for k in ["utolso_nap", "sorozat", "legjobb"]:
		if typeof(n.get(k)) in [TYPE_FLOAT, TYPE_INT]:
			napi[k] = int(n[k])
	if n.get("nap") is String and n.get("tippek") is Array:
		napi["nap"] = n["nap"]
		napi["tippek"] = n["tippek"].filter(func(x): return typeof(x) in [TYPE_FLOAT, TYPE_INT]).map(func(x): return float(x))


## a játékos neve: amit beírt (átírható a Beállításokban és az Új játék menüben); ha nem írt semmit,
## a fiókja neve (a launcher vagy a honlap belépése adja); végső esetben „Játékos”
func nev() -> String:
	var n: String = str(beall["nev"]).strip_edges()
	if n != "":
		return n
	if Fiok.nev.strip_edges() != "":
		return Fiok.nev.strip_edges().left(16)
	return Nyelv.t("jatekos")


## beolvasás; ha a fájl sérült (pl. írás közben ment el az áram), a .bak másolatból
func _olvas(f: String) -> Dictionary:
	for p in [mappa + f, mappa + f + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary:
			return d
	return {}


## biztonságos írás: előbb egy .tmp fájlba, és csak ha az sikerült, kerül a helyére
## (a régi változat .bak néven megmarad)
func _ir(f: String, d: Dictionary) -> void:
	var cel := mappa + f
	var tmp := cel + ".tmp"
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	if fa == null:
		push_warning("Nem sikerült menteni: " + cel)
		return
	fa.store_string(JSON.stringify(d))
	fa.close()
	if FileAccess.get_file_as_string(tmp).length() == 0:
		DirAccess.remove_absolute(tmp)
		return
	if FileAccess.file_exists(cel):
		if FileAccess.file_exists(cel + ".bak"):
			DirAccess.remove_absolute(cel + ".bak")
		DirAccess.rename_absolute(cel, cel + ".bak")
	if DirAccess.rename_absolute(tmp, cel) != OK:
		# végső esetben közvetlenül
		var fb := FileAccess.open(cel, FileAccess.WRITE)
		if fb:
			fb.store_string(JSON.stringify(d))
		DirAccess.remove_absolute(tmp)


func _torol(f: String) -> void:
	for p in [mappa + f, mappa + f + ".bak", mappa + f + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func ment_beall() -> void:
	_ir("beallitas.json", beall)


## a meccs végén, az „én” szemszögéből
func meccs_vege(a: Dictionary, en: int) -> void:
	if en < 0 or en >= a["jatekosok"].size():
		return
	var p := int(a["jatekosok"][en]["pont"])
	stat["jatszott"] += 1
	if en in a.get("nyertesek", []).map(func(x): return int(x)):
		stat["nyert"] += 1
	stat["pont"] += p
	stat["legjobb"] = maxf(float(stat["legjobb"]), p)
	for e in a["naplo"]:
		if str(e.get("t", "")) != "eredmeny":
			continue
		var gy: Array = e["gyoztes"].map(func(x): return int(x))
		if en in gy:
			stat["gyoztes"] += 1
			if absf(float(e["tippek"].get(str(en), -1.0)) - float(e["valasz"])) < 1e-6:
				stat["telitalalat"] += 1
		if int(e["jelolok"].get(str(en), -1)) in gy:
			stat["jelolo"] += 1
	stat["ido"] += float(a.get("ido", 0.0))
	_ir("statisztika.json", stat)


func stat_torol() -> void:
	stat = STAT_ALAP.duplicate()
	_ir("statisztika.json", stat)


func ment_jatek(mentes: Dictionary) -> void:
	_ir("mentes.json", mentes)


func mentett_jatek() -> Dictionary:
	var d := _olvas("mentes.json")
	if not (d.get("a") is Dictionary and d.get("helyek") is Array) or not Szabaly.ervenyes(d["a"]):
		return {}
	if str(d["a"].get("nyertes", "x")) != "" or d["helyek"].size() != d["a"]["jatekosok"].size():
		return {}
	for h in d["helyek"]:
		if not (h is Dictionary and h.get("tipus") is String and h.get("nev") is String):
			return {}
	return d


func torol_mentes() -> void:
	_torol("mentes.json")


# ── Már látott kártyák (hogy ne ismétlődjenek a kérdések) ────

func kartya_latott(k: int) -> void:
	var az := Szabaly.kartya_azon(k)
	if az in latott:
		return
	latott.append(az)
	# ha már minden kártya sorra került, elölről kezdjük (csak a mostani számít látottnak)
	var db := Szabaly.kartya_db()
	var mind := true
	for i in db:
		if not Szabaly.kartya_azon(i) in latott:
			mind = false
			break
	if mind:
		latott = [az]
	_ir("lattak.json", {"kartyak": latott})


# ── Napi becslés ───────────────────────────────────────────

## a mai nap tippjei (ha ma már elkezdte); máskülönben üres
func napi_tippek(datum: String) -> Array:
	return napi["tippek"] if napi["nap"] == datum else []


func napi_tipp(datum: String, v: float) -> void:
	if napi["nap"] != datum:
		napi["nap"] = datum
		napi["tippek"] = []
	napi["tippek"].append(v)
	_ir("napi.json", napi)


func napi_lezar(datum: String, ossz: int) -> void:
	var r := Napi.lezar(napi, Napi.nap_sorszam(datum), ossz)
	for k in ["utolso_nap", "sorozat", "legjobb"]:
		napi[k] = r[k]
	_ir("napi.json", napi)
